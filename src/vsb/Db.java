package vsb;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Tiny JDBC helper. Every query uses a PreparedStatement, so values are never
 * concatenated into SQL. Connection settings come from environment variables
 * (VSB_DB_URL, VSB_DB_USER, VSB_DB_PASSWORD) with local-development defaults.
 */
public final class Db {

    private static final String URL = env("VSB_DB_URL",
            "jdbc:mysql://localhost:3306/vaccine_safety?useSSL=false&allowPublicKeyRetrieval=true"
                    + "&serverTimezone=UTC&characterEncoding=UTF-8");
    private static final String USER = env("VSB_DB_USER", "vaccine");
    private static final String PASSWORD = env("VSB_DB_PASSWORD", "vaccine");

    static {
        try {
            Class.forName("com.mysql.cj.jdbc.Driver");
        } catch (ClassNotFoundException e) {
            throw new IllegalStateException("MySQL Connector/J is missing from WEB-INF/lib", e);
        }
    }

    private Db() {}

    private static String env(String name, String fallback) {
        String v = System.getenv(name);
        return (v == null || v.isBlank()) ? fallback : v;
    }

    public static Connection connect() throws SQLException {
        return DriverManager.getConnection(URL, USER, PASSWORD);
    }

    /** A unit of work that runs inside one database transaction. */
    @FunctionalInterface
    public interface Work<T> {
        T run(Connection c) throws Exception;
    }

    public static <T> T tx(Work<T> work) throws Exception {
        try (Connection c = connect()) {
            c.setAutoCommit(false);
            try {
                T result = work.run(c);
                c.commit();
                return result;
            } catch (Exception e) {
                c.rollback();
                throw e;
            }
        }
    }

    // ---- queries -----------------------------------------------------------

    public static List<Map<String, Object>> query(String sql, Object... params) throws SQLException {
        try (Connection c = connect()) {
            return query(c, sql, params);
        }
    }

    public static List<Map<String, Object>> query(Connection c, String sql, Object... params) throws SQLException {
        try (PreparedStatement ps = prepare(c, sql, Statement.NO_GENERATED_KEYS, params);
             ResultSet rs = ps.executeQuery()) {
            ResultSetMetaData md = rs.getMetaData();
            List<Map<String, Object>> rows = new ArrayList<>();
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                for (int i = 1; i <= md.getColumnCount(); i++) {
                    row.put(md.getColumnLabel(i), rs.getObject(i));
                }
                rows.add(row);
            }
            return rows;
        }
    }

    /** First row of the result, or null. */
    public static Map<String, Object> one(String sql, Object... params) throws SQLException {
        List<Map<String, Object>> rows = query(sql, params);
        return rows.isEmpty() ? null : rows.get(0);
    }

    public static Map<String, Object> one(Connection c, String sql, Object... params) throws SQLException {
        List<Map<String, Object>> rows = query(c, sql, params);
        return rows.isEmpty() ? null : rows.get(0);
    }

    /** Single numeric value, e.g. SELECT COUNT(*). */
    public static long count(String sql, Object... params) throws SQLException {
        Map<String, Object> row = one(sql, params);
        if (row == null) return 0;
        Object v = row.values().iterator().next();
        return v == null ? 0 : ((Number) v).longValue();
    }

    public static int update(String sql, Object... params) throws SQLException {
        try (Connection c = connect()) {
            return update(c, sql, params);
        }
    }

    public static int update(Connection c, String sql, Object... params) throws SQLException {
        try (PreparedStatement ps = prepare(c, sql, Statement.NO_GENERATED_KEYS, params)) {
            return ps.executeUpdate();
        }
    }

    /** Runs an INSERT and returns the new row's AUTO_INCREMENT id. */
    public static int insert(Connection c, String sql, Object... params) throws SQLException {
        try (PreparedStatement ps = prepare(c, sql, Statement.RETURN_GENERATED_KEYS, params)) {
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (!keys.next()) throw new SQLException("No id was generated");
                return keys.getInt(1);
            }
        }
    }

    private static PreparedStatement prepare(Connection c, String sql, int keys, Object... params) throws SQLException {
        PreparedStatement ps = c.prepareStatement(sql, keys);
        for (int i = 0; i < params.length; i++) {
            ps.setObject(i + 1, params[i]);
        }
        return ps;
    }
}
