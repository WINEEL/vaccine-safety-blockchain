<%
    String pageTitle = "CDC Bank Accounts";
    List<Map<String, Object>> rows = Db.query(
        "SELECT a.holder_name, a.account_number, a.email, a.mobile, a.balance, a.created_at, u.id AS cdc_id, "
      + "u.username AS cdc FROM bank_accounts a JOIN users u ON u.id = a.cdc_id ORDER BY a.id");
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (rows.isEmpty()) { %>
  <p class="card">No CDC has created a bank account yet.</p>
<% } else { %>
<div class="table-wrap">
<table>
  <thead><tr><th></th><th>CDC</th><th>Account holder</th><th>Account number</th><th>Email</th><th>Mobile</th><th>Balance</th><th>Created</th></tr></thead>
  <tbody>
  <% for (Map<String, Object> r : rows) { %>
    <tr>
      <td><img class="avatar" src="<%= ctx %>/photo?kind=user&amp;id=<%= r.get("cdc_id") %>" alt="" width="36" height="36"></td>
      <td><%= Html.h(r.get("cdc")) %></td>
      <td><%= Html.h(r.get("holder_name")) %></td>
      <td class="mono"><%= Html.h(r.get("account_number")) %></td>
      <td><%= Html.h(r.get("email")) %></td>
      <td><%= Html.h(r.get("mobile")) %></td>
      <td class="nowrap"><%= Html.money(r.get("balance")) %></td>
      <td class="nowrap"><%= Html.when(r.get("created_at")) %></td>
    </tr>
  <% } %>
  </tbody>
</table>
</div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
