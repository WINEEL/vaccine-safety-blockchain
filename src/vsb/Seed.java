package vsb;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.time.LocalDate;
import java.util.Map;

/**
 * Adds the demo vaccines, their blocks and a few transactions. Run by scripts/setup-db.sh
 * after database/seed.sql, because blocks and signatures can only be made by the app's code.
 *
 *   java -cp "webapp/WEB-INF/classes:webapp/WEB-INF/lib/*" vsb.Seed samples
 */
public final class Seed {

    private Seed() {}

    public static void main(String[] args) throws Exception {
        Path samples = Path.of(args.length > 0 ? args[0] : "samples");
        Db.tx(c -> {
            int alpha = userId(c, "manufacturer", "alpha_labs");
            int delta = userId(c, "manufacturer", "delta_pharma");
            int north = userId(c, "cdc", "cdc_north");

            int hepA = vaccine(c, alpha, "Inactivated vaccines", "Hepatitis A", "HepaGuard-A",
                    "2026-03-10", "1450.00", samples, "hepatitis-a.txt");
            int varicella = vaccine(c, alpha, "Live attenuated vaccines", "Chickenpox", "VariShield",
                    "2026-05-22", "2190.00", samples, "chickenpox.txt");
            int tetanus = vaccine(c, delta, "Toxoid vaccines", "Tetanus", "TetaSafe",
                    "2026-06-02", "320.00", samples, "tetanus.txt");
            vaccine(c, delta, "Recombinant vaccines", "Hepatitis B", "HepaGuard-B",
                    "2026-07-15", "980.00", samples, "hepatitis-b.txt");
            // A second "Inactivated vaccines" block, so that chain has two linked blocks.
            vaccine(c, delta, "Inactivated vaccines", "Polio", "PolioSafe-IPV",
                    "2026-08-04", "640.00", samples, "polio.txt");

            // cdc_north has already bought HepaGuard-A ...
            int used = Db.insert(c, "INSERT INTO tid_requests (cdc_id, vaccine_id, tid, status, issued_at) "
                    + "VALUES (?, ?, ?, 'Used', NOW())", north, hepA, Crypto.digits(6));
            Map<String, Object> req = Db.one(c, "SELECT tid FROM tid_requests WHERE id = ?", used);
            Map<String, Object> acc = Db.one(c, "SELECT account_number FROM bank_accounts WHERE cdc_id = ?", north);
            BigDecimal price = new BigDecimal("1450.00");
            Db.update(c, "INSERT INTO purchases (cdc_id, vaccine_id, request_id, tid, account_number, amount) "
                    + "VALUES (?, ?, ?, ?, ?, ?)", north, hepA, used, req.get("tid"), acc.get("account_number"), price);
            Db.update(c, "UPDATE bank_accounts SET balance = balance - ? WHERE cdc_id = ?", price, north);
            Db.update(c, "UPDATE vaccines SET purchases = purchases + 1 WHERE id = ?", hepA);

            // ... has a transaction id ready for TetaSafe, and is waiting for one for VariShield.
            Db.update(c, "INSERT INTO tid_requests (cdc_id, vaccine_id, tid, status, issued_at) "
                    + "VALUES (?, ?, ?, 'Issued', NOW())", north, tetanus, Crypto.digits(6));
            Db.update(c, "INSERT INTO tid_requests (cdc_id, vaccine_id) VALUES (?, ?)", north, varicella);
            return null;
        });
        System.out.println("Demo vaccines, blocks and transactions added.");
    }

    private static int userId(Connection c, String role, String username) throws Exception {
        Map<String, Object> u = Db.one(c, "SELECT id FROM users WHERE role = ? AND username = ?", role, username);
        if (u == null) throw new IllegalStateException("Run database/seed.sql first: " + username + " is missing");
        return ((Number) u.get("id")).intValue();
    }

    private static int vaccine(Connection c, int manufacturer, String category, String disease, String name,
                               String date, String price, Path samples, String file) throws Exception {
        Map<String, Object> cat = Db.one(c, "SELECT id FROM categories WHERE name = ?", category);
        String description = Files.readString(samples.resolve(file), StandardCharsets.UTF_8).strip();
        return Chain.addVaccine(c, manufacturer, ((Number) cat.get("id")).intValue(), disease, name,
                LocalDate.parse(date), new BigDecimal(price), file, description, null, null);
    }
}
