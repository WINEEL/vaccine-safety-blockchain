<%
    String role = Html.param(request, "role");
    if (!role.equals("manufacturer")) role = "cdc";
    String roleName = role.equals("cdc") ? "CDCs" : "Manufacturers";
    String pageTitle = "All " + roleName;
    String message = null;
    if (Html.isPost(request)) {
        String action = Html.param(request, "action");
        int id = Html.intParam(request, "id");
        Map<String, Object> u = Db.one("SELECT id, username, role FROM users WHERE id = ? AND role = ?", id, role);
        if (u != null && action.equals("authorize")) {
            Db.tx(c -> {
                // A manufacturer gets its Ed25519 signing key pair when it is authorized.
                if (u.get("role").equals("manufacturer")) Chain.signingKey(c, id);
                return Db.update(c, "UPDATE users SET status = 'Authorized' WHERE id = ?", id);
            });
            message = "Authorized " + u.get("username") + ".";
        } else if (u != null && action.equals("revoke")) {
            Db.update("UPDATE users SET status = 'Waiting' WHERE id = ?", id);
            message = "Revoked " + u.get("username") + ". They can no longer log in.";
        }
    }
    List<Map<String, Object>> users = Db.query(
        "SELECT id, username, email, mobile, status, created_at FROM users WHERE role = ? ORDER BY status DESC, id", role);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (message != null) { %><p class="alert ok"><%= Html.h(message) %></p><% } %>

<% if (users.isEmpty()) { %>
  <p class="card">No <%= roleName.toLowerCase() %> have registered yet.</p>
<% } else { %>
<div class="table-wrap">
<table>
  <thead><tr><th>Photo</th><th>Name</th><th>Email</th><th>Mobile</th><th>Registered</th><th>Status</th><th></th></tr></thead>
  <tbody>
  <% for (Map<String, Object> u : users) { boolean ok = "Authorized".equals(u.get("status")); %>
    <tr>
      <td><img class="avatar" src="<%= ctx %>/photo?kind=user&amp;id=<%= u.get("id") %>" alt="" width="44" height="44"></td>
      <td><a href="<%= ctx %>/admin/user.jsp?id=<%= u.get("id") %>"><%= Html.h(u.get("username")) %></a></td>
      <td><%= Html.h(u.get("email")) %></td>
      <td><%= Html.h(u.get("mobile")) %></td>
      <td class="nowrap"><%= Html.when(u.get("created_at")) %></td>
      <td><span class="badge <%= ok ? "ok" : "wait" %>"><%= Html.h(u.get("status")) %></span></td>
      <td>
        <form method="post" action="<%= ctx %>/admin/users.jsp?role=<%= role %>">
          <%= Html.csrf(session) %>
          <input type="hidden" name="id" value="<%= u.get("id") %>">
          <% if (ok) { %>
            <button name="action" value="revoke" class="secondary small" data-confirm="Revoke this account?">Revoke</button>
          <% } else { %>
            <button name="action" value="authorize" class="small">Authorize</button>
          <% } %>
        </form>
      </td>
    </tr>
  <% } %>
  </tbody>
</table>
</div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
