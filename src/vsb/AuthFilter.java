package vsb;

import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

/**
 * Guards the role areas (/admin, /manufacturer, /cdc).
 * A page in /cdc/... is only served to a session whose role is "cdc", and so on.
 * Every POST inside these areas must also carry the session's CSRF token.
 */
public class AuthFilter implements Filter {

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse res = (HttpServletResponse) response;

        String path = req.getServletPath();            // e.g. /cdc/search.jsp
        int slash = path.indexOf('/', 1);
        String area = slash > 0 ? path.substring(1, slash) : "";

        HttpSession session = req.getSession(false);
        Object role = session == null ? null : session.getAttribute("role");

        if (!area.equals(role)) {
            res.sendRedirect(req.getContextPath() + "/login.jsp?role=" + area);
            return;
        }

        if ("POST".equalsIgnoreCase(req.getMethod())) {
            String expected = (String) session.getAttribute("csrf");
            String actual = req.getParameter("_csrf");
            if (expected == null || actual == null || !MessageDigest.isEqual(
                    expected.getBytes(StandardCharsets.UTF_8), actual.getBytes(StandardCharsets.UTF_8))) {
                res.sendError(HttpServletResponse.SC_FORBIDDEN, "Invalid or missing form token. Reload the page and try again.");
                return;
            }
        }

        res.setHeader("Cache-Control", "no-store");
        chain.doFilter(request, response);
    }
}
