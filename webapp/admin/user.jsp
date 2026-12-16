<%
    int id = Html.intParam(request, "id");
    Map<String, Object> u = Db.one("SELECT id, role, username, email, mobile, dob, gender, address, pincode, status, created_at, public_key FROM users WHERE id = ?", id);
    if (u == null) { response.sendError(404); return; }
    request.setAttribute("nav", "admin");
    String pageTitle = ("cdc".equals(u.get("role")) ? "CDC" : "Manufacturer") + " Details";
    Map<String, Object> account = Db.one("SELECT account_number, balance FROM bank_accounts WHERE cdc_id = ?", id);
    long vaccineCount = Db.count("SELECT COUNT(*) FROM vaccines WHERE manufacturer_id = ?", id);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<%@ include file="/WEB-INF/jspf/profile-facts.jspf" %>

<div class="card">
  <% if ("cdc".equals(u.get("role"))) { %>
    <% if (account == null) { %>
      <p class="muted">This CDC has not created a bank account yet.</p>
    <% } else { %>
      <p>Bank account <span class="mono"><%= Html.h(account.get("account_number")) %></span>, balance <strong><%= Html.money(account.get("balance")) %></strong>.</p>
    <% } %>
  <% } else { %>
    <p>This manufacturer has posted <strong><%= vaccineCount %></strong> vaccine<%= vaccineCount == 1 ? "" : "s" %>.</p>
  <% } %>
  <p><a href="<%= ctx %>/admin/users.jsp?role=<%= Html.h(u.get("role")) %>">Back to the list</a></p>
</div>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
