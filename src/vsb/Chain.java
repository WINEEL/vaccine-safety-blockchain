package vsb;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * The vaccine block chain.
 *
 * <p>Each vaccine category has its own chain. Block 0 of a chain points to the category's hash
 * (SHA-256 of its name); every later block points to the hash of the block before it.
 * A block stores only a digest of the vaccine record and the manufacturer's signature of that
 * digest, so the chain stays small while the full record lives in the {@code vaccines} table
 * (the storage-efficient idea of the base paper).
 *
 * <pre>
 *   data_hash  = SHA-256(canonical vaccine record)
 *   signature  = Ed25519_sign(manufacturer private key, data_hash)
 *   block_hash = SHA-256(category_id | height | prev_hash | data_hash | signature)
 * </pre>
 *
 * Verification recomputes all three for every block, so changing a vaccine record, a block,
 * or the order of blocks directly in the database is detected.
 */
public final class Chain {

    /** Columns needed to recompute a vaccine's data hash. */
    private static final String RECORD_COLUMNS =
            "v.id, v.category_id, u.username AS manufacturer, u.public_key, c.name AS category, v.disease, "
          + "v.vaccine_name, v.manufactured_on, v.price, v.doc_name, v.description, v.image";

    private static final String RECORD_JOINS =
            "JOIN users u ON u.id = v.manufacturer_id JOIN categories c ON c.id = v.category_id";

    /** One verified block. {@code linkOk} is false if the chain itself is broken at this block. */
    public record BlockCheck(Map<String, Object> row, List<String> problems, boolean linkOk) {
        public boolean ok() { return problems.isEmpty(); }
    }

    /** The result of verifying one category's chain. */
    public record CategoryChain(Map<String, Object> category, List<String> problems,
                                List<BlockCheck> blocks, List<Map<String, Object>> unchained) {
        public boolean ok() {
            return problems.isEmpty() && unchained.isEmpty() && blocks.stream().allMatch(BlockCheck::ok);
        }
    }

    private Chain() {}

    // ---- hashing ---------------------------------------------------------------

    /** SHA-256 of the canonical form of a vaccine record (a row selected with RECORD_COLUMNS). */
    static String dataHash(Map<String, Object> v) {
        byte[] image = (byte[]) v.get("image");
        BigDecimal price = (BigDecimal) v.get("price");
        String canonical = String.join("\n",
                "vaccine=" + v.get("id"),
                "manufacturer=" + v.get("manufacturer"),
                "category=" + v.get("category"),
                "disease=" + v.get("disease"),
                "name=" + v.get("vaccine_name"),
                "manufactured-on=" + v.get("manufactured_on"),
                "price=" + price.setScale(2, RoundingMode.UNNECESSARY).toPlainString(),
                "document=" + v.get("doc_name"),
                "description-sha256=" + Crypto.sha256Hex(String.valueOf(v.get("description"))),
                "image-sha256=" + (image == null ? "none" : Crypto.sha256Hex(image)));
        return Crypto.sha256Hex(canonical);
    }

    static String blockHash(int categoryId, int height, String prevHash, String dataHash, String signature) {
        return Crypto.sha256Hex(categoryId + "|" + height + "|" + prevHash + "|" + dataHash + "|" + signature);
    }

    /** The hash that identifies a category and starts its chain. */
    public static String categoryHash(String name) {
        return Crypto.sha256Hex(name);
    }

    // ---- adding ----------------------------------------------------------------

    /**
     * Stores a new vaccine and appends its block, inside the caller's transaction.
     * The category row is locked so two vaccines cannot claim the same block height.
     */
    public static int addVaccine(Connection c, int manufacturerId, int categoryId, String disease, String name,
                                 LocalDate manufacturedOn, BigDecimal price, String docName, String description,
                                 byte[] image, String imageType) throws Exception {
        Map<String, Object> cat = Db.one(c, "SELECT id, hash FROM categories WHERE id = ? FOR UPDATE", categoryId);
        if (cat == null) throw new IllegalArgumentException("Unknown category");

        String privateKey = signingKey(c, manufacturerId);
        int id = Db.insert(c, "INSERT INTO vaccines (manufacturer_id, category_id, disease, vaccine_name, manufactured_on, "
                        + "price, doc_name, description, image, image_type) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                manufacturerId, categoryId, disease, name, java.sql.Date.valueOf(manufacturedOn), price,
                docName, description, image, imageType);

        Map<String, Object> record = Db.one(c, "SELECT " + RECORD_COLUMNS + " FROM vaccines v " + RECORD_JOINS
                + " WHERE v.id = ?", id);
        String dataHash = dataHash(record);
        String signature = Crypto.sign(dataHash, privateKey);

        Map<String, Object> last = Db.one(c, "SELECT height, block_hash FROM blocks WHERE category_id = ? "
                + "ORDER BY height DESC LIMIT 1", categoryId);
        int height = last == null ? 0 : ((Number) last.get("height")).intValue() + 1;
        String prevHash = last == null ? (String) cat.get("hash") : (String) last.get("block_hash");

        Db.update(c, "INSERT INTO blocks (category_id, height, vaccine_id, prev_hash, data_hash, signature, block_hash) "
                        + "VALUES (?, ?, ?, ?, ?, ?, ?)",
                categoryId, height, id, prevHash, dataHash, signature,
                blockHash(categoryId, height, prevHash, dataHash, signature));
        return id;
    }

    /** Returns the manufacturer's private signing key, creating the key pair the first time. */
    public static String signingKey(Connection c, int manufacturerId) throws Exception {
        Map<String, Object> m = Db.one(c, "SELECT private_key FROM users WHERE id = ? AND role = 'manufacturer'", manufacturerId);
        if (m == null) throw new IllegalArgumentException("Unknown manufacturer");
        if (m.get("private_key") != null) return (String) m.get("private_key");
        String[] keys = Crypto.newSigningKeys();
        Db.update(c, "UPDATE users SET public_key = ?, private_key = ? WHERE id = ?", keys[0], keys[1], manufacturerId);
        return keys[1];
    }

    // ---- verifying -------------------------------------------------------------

    public static List<CategoryChain> verifyAll() throws SQLException {
        List<CategoryChain> chains = new ArrayList<>();
        for (Map<String, Object> cat : Db.query("SELECT id, name, hash FROM categories ORDER BY name")) {
            chains.add(verify(cat));
        }
        return chains;
    }

    public static CategoryChain verifyCategory(int categoryId) throws SQLException {
        Map<String, Object> cat = Db.one("SELECT id, name, hash FROM categories WHERE id = ?", categoryId);
        return cat == null ? null : verify(cat);
    }

    /**
     * Checks one vaccine before it moves to the next step (e.g. before a CDC buys it).
     * Returns the problems found; an empty list means the vaccine is verified.
     */
    public static List<String> checkVaccine(int vaccineId) throws SQLException {
        Map<String, Object> v = Db.one("SELECT category_id FROM vaccines WHERE id = ?", vaccineId);
        if (v == null) return List.of("The vaccine does not exist.");
        CategoryChain chain = verifyCategory(((Number) v.get("category_id")).intValue());
        List<String> problems = new ArrayList<>(chain.problems());
        boolean found = false;
        boolean brokenBefore = false;
        for (BlockCheck b : chain.blocks()) {
            if (vaccineId == ((Number) b.row().get("vaccine_id")).intValue()) {
                problems.addAll(b.problems());
                found = true;
                break;
            }
            if (!b.linkOk()) brokenBefore = true;
        }
        if (!found) problems.add("This vaccine is not on its category's block chain.");
        if (brokenBefore) problems.add("An earlier block in this category's chain is broken.");
        return problems;
    }

    private static CategoryChain verify(Map<String, Object> cat) throws SQLException {
        int catId = ((Number) cat.get("id")).intValue();
        String catHash = (String) cat.get("hash");
        List<String> catProblems = new ArrayList<>();
        if (!categoryHash((String) cat.get("name")).equals(catHash)) {
            catProblems.add("The category's hash does not match its name.");
        }

        List<Map<String, Object>> rows = Db.query(
                "SELECT b.vaccine_id, b.height, b.prev_hash, b.data_hash, b.signature, b.block_hash, "
              + "b.created_at AS block_created, " + RECORD_COLUMNS
              + " FROM blocks b LEFT JOIN vaccines v ON v.id = b.vaccine_id "
              + "LEFT JOIN users u ON u.id = v.manufacturer_id LEFT JOIN categories c ON c.id = v.category_id "
              + "WHERE b.category_id = ? ORDER BY b.height", catId);

        List<BlockCheck> blocks = new ArrayList<>();
        String expectedPrev = catHash;
        int expectedHeight = 0;
        for (Map<String, Object> r : rows) {
            List<String> problems = new ArrayList<>();
            boolean linkOk = true;
            int height = ((Number) r.get("height")).intValue();
            String prev = (String) r.get("prev_hash");
            String data = (String) r.get("data_hash");
            String sig = (String) r.get("signature");
            String hash = (String) r.get("block_hash");

            if (height != expectedHeight) {
                problems.add("Block height is " + height + ", expected " + expectedHeight + ": a block is missing or out of order.");
                linkOk = false;
            }
            if (!expectedPrev.equals(prev)) {
                problems.add("Link broken: the previous-hash does not match the block before it.");
                linkOk = false;
            }
            if (!blockHash(catId, height, prev, data, sig).equals(hash)) {
                problems.add("Block hash does not match the block's contents: the block was edited.");
                linkOk = false;
            }
            if (r.get("id") == null) {
                problems.add("The vaccine record for this block is missing.");
            } else {
                if (!dataHash(r).equals(data)) {
                    problems.add("The vaccine record was changed after it was added to the chain.");
                }
                if (!Crypto.verify(data, sig, (String) r.get("public_key"))) {
                    problems.add("The manufacturer's signature is not valid.");
                }
            }
            blocks.add(new BlockCheck(r, problems, linkOk));
            expectedPrev = hash;
            expectedHeight = height + 1;
        }

        List<Map<String, Object>> unchained = Db.query(
                "SELECT v.id, v.vaccine_name, v.disease, u.username AS manufacturer FROM vaccines v "
              + "JOIN users u ON u.id = v.manufacturer_id LEFT JOIN blocks b ON b.vaccine_id = v.id "
              + "WHERE v.category_id = ? AND (b.id IS NULL OR b.category_id <> ?) ORDER BY v.id", catId, catId);

        return new CategoryChain(cat, catProblems, blocks, unchained);
    }
}
