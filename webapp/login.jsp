<%
    Map<String, String> roles = new LinkedHashMap<>();
    roles.put("cdc", "CDC");
    roles.put("manufacturer", "Manufacturer");
    roles.put("admin", "Supervision");

    String role = Html.param(request, "role");
    if (!roles.containsKey(role)) role = "cdc";
    request.setAttribute("nav", role);

    String error = null;
    String username = Html.param(request, "username");

    if (Html.isPost(request)) {
        String password = request.getParameter("password");
        Map<String, Object> row;
        if (role.equals("admin")) {
            row = Db.one("SELECT id, username, password_hash FROM admins WHERE username = ?", username);
        } else {
            row = Db.one("SELECT id, username, password_hash, status FROM users WHERE role = ? AND username = ?", role, username);
        }
        boolean ok = Crypto.checkPassword(password, row == null ? Crypto.DUMMY_HASH : (String) row.get("password_hash")) && row != null;

        if (!ok) {
            error = "Invalid username or password.";
        } else if (!role.equals("admin") && !"Authorized".equals(row.get("status"))) {
            error = "Your account is waiting for authorization by the supervision server.";
        } else {
            session.invalidate();                       // new session id on login
            jakarta.servlet.http.HttpSession s = request.getSession(true);
            s.setAttribute("role", role);
            s.setAttribute("username", row.get("username"));
            s.setAttribute("userId", row.get("id"));
            s.setAttribute("csrf", Crypto.token(16));
            response.sendRedirect(request.getContextPath() + "/" + role + "/home.jsp");
            return;
        }
    }
    String pageTitle = roles.get(role) + " Login";
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<div class="card narrow">
  <% if (error != null) { %><p class="alert error"><%= Html.h(error) %></p><% } %>
  <form method="post" action="<%= ctx %>/login.jsp" class="form">
    <input type="hidden" name="role" value="<%= Html.h(role) %>">
    <label>Username <input name="username" value="<%= Html.h(username) %>" required autofocus autocomplete="username"></label>
    <label>Password <input name="password" type="password" required autocomplete="current-password"></label>
    <div class="actions"><button type="submit">Log in</button></div>
  </form>
  <% if (!role.equals("admin")) { %>
    <p class="muted">New <%= roles.get(role) %>? <a href="<%= ctx %>/register.jsp?role=<%= role %>">Register here</a>.
      Your account must be authorized by the supervision server before you can log in.</p>
  <% } %>
</div>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
