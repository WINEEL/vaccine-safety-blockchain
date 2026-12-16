package vsb;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.Locale;

/** Output helpers used by the JSP pages. */
public final class Html {

    private static final DateTimeFormatter WHEN = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

    private Html() {}

    /** HTML-escapes any value; null becomes an empty string. */
    public static String h(Object value) {
        if (value == null) return "";
        String s = String.valueOf(value);
        StringBuilder sb = new StringBuilder(s.length() + 16);
        for (int i = 0; i < s.length(); i++) {
            char ch = s.charAt(i);
            switch (ch) {
                case '&' -> sb.append("&amp;");
                case '<' -> sb.append("&lt;");
                case '>' -> sb.append("&gt;");
                case '"' -> sb.append("&quot;");
                case '\'' -> sb.append("&#39;");
                default -> sb.append(ch);
            }
        }
        return sb.toString();
    }

    /** Escapes and shortens long values such as hashes and keys. */
    public static String shortH(Object value, int max) {
        if (value == null) return "";
        String s = String.valueOf(value);
        return s.length() <= max ? h(s) : h(s.substring(0, max)) + "&hellip;";
    }

    /** Escapes a value for use inside a URL query string. */
    public static String url(Object value) {
        return value == null ? "" : java.net.URLEncoder.encode(String.valueOf(value), java.nio.charset.StandardCharsets.UTF_8);
    }

    /** Formats an amount of money in rupees, e.g. ₹1,250.00 */
    public static String money(Object value) {
        if (value == null) return "";
        BigDecimal v = value instanceof BigDecimal b ? b : new BigDecimal(String.valueOf(value));
        return "&#8377;" + String.format(Locale.ENGLISH, "%,.2f", v);
    }

    /** Formats a DATETIME column as yyyy-MM-dd HH:mm. */
    public static String when(Object value) {
        if (value == null) return "";
        if (value instanceof LocalDateTime t) return t.format(WHEN);
        if (value instanceof java.sql.Timestamp t) return t.toLocalDateTime().format(WHEN);
        return h(value);
    }

    /** Hidden form field carrying the session's CSRF token. */
    public static String csrf(HttpSession session) {
        Object t = session == null ? null : session.getAttribute("csrf");
        return "<input type=\"hidden\" name=\"_csrf\" value=\"" + h(t) + "\">";
    }

    public static String param(HttpServletRequest req, String name) {
        String v = req.getParameter(name);
        return v == null ? "" : v.strip();
    }

    /** Parses an integer request parameter; returns -1 if it is missing or not a number. */
    public static int intParam(HttpServletRequest req, String name) {
        try {
            return Integer.parseInt(param(req, name));
        } catch (NumberFormatException e) {
            return -1;
        }
    }

    public static boolean isPost(HttpServletRequest req) {
        return "POST".equalsIgnoreCase(req.getMethod());
    }
}
