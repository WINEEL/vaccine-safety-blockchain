package vsb;

import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;
import java.util.Map;

/**
 * Serves stored images to signed-in users:
 *   /photo?kind=user&id=N     a manufacturer's or CDC's profile photo
 *   /photo?kind=vaccine&id=N  a vaccine's image
 * Falls back to a built-in picture when none was uploaded.
 */
public class PhotoServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse res) throws IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("role") == null) {
            res.sendError(HttpServletResponse.SC_FORBIDDEN, "Log in to see images.");
            return;
        }
        String kind = req.getParameter("kind");
        boolean vaccine = "vaccine".equals(kind);
        if (!vaccine && !"user".equals(kind)) {
            res.sendError(HttpServletResponse.SC_BAD_REQUEST);
            return;
        }
        try {
            int id = Integer.parseInt(req.getParameter("id"));
            Map<String, Object> row = vaccine
                    ? Db.one("SELECT image AS data, image_type AS type FROM vaccines WHERE id = ?", id)
                    : Db.one("SELECT photo AS data, photo_type AS type FROM users WHERE id = ?", id);
            if (row == null || row.get("data") == null) {
                res.sendRedirect(req.getContextPath() + (vaccine ? "/images/vaccine.svg" : "/images/avatar.svg"));
                return;
            }
            byte[] data = (byte[]) row.get("data");
            res.setContentType(String.valueOf(row.get("type")));
            res.setHeader("X-Content-Type-Options", "nosniff");
            res.setHeader("Cache-Control", "private, max-age=300");
            res.setContentLength(data.length);
            res.getOutputStream().write(data);
        } catch (NumberFormatException e) {
            res.sendError(HttpServletResponse.SC_BAD_REQUEST);
        } catch (Exception e) {
            throw new IOException(e);
        }
    }
}
