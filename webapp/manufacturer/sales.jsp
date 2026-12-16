<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    String pageTitle = "Purchased Vaccines & Total Bill";
    List<Map<String, Object>> rows = Db.query(
        "SELECT p.tid, p.account_number, p.amount, p.purchased_at, u.id AS cdc_id, u.username AS cdc, "
      + "v.vaccine_name, v.manufactured_on FROM purchases p JOIN vaccines v ON v.id = p.vaccine_id "
      + "JOIN users u ON u.id = p.cdc_id WHERE v.manufacturer_id = ? ORDER BY p.purchased_at DESC, p.id DESC", myId);
    java.math.BigDecimal total = java.math.BigDecimal.ZERO;
    for (Map<String, Object> r : rows) total = total.add((java.math.BigDecimal) r.get("amount"));
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (rows.isEmpty()) { %>
  <p class="card">No CDC has bought your vaccines yet.</p>
<% } else { %>
<div class="table-wrap">
<table>
  <thead><tr><th></th><th>CDC</th><th>Account</th><th>Transaction ID</th><th>Vaccine</th><th>Manufactured</th><th>Cost</th><th>Date</th></tr></thead>
  <tbody>
  <% for (Map<String, Object> r : rows) { %>
    <tr>
      <td><img class="avatar" src="<%= ctx %>/photo?kind=user&amp;id=<%= r.get("cdc_id") %>" alt="" width="36" height="36"></td>
      <td><%= Html.h(r.get("cdc")) %></td>
      <td class="mono"><%= Html.h(r.get("account_number")) %></td>
      <td class="mono"><%= Html.h(r.get("tid")) %></td>
      <td><%= Html.h(r.get("vaccine_name")) %></td>
      <td class="nowrap"><%= Html.h(r.get("manufactured_on")) %></td>
      <td class="nowrap"><%= Html.money(r.get("amount")) %></td>
      <td class="nowrap"><%= Html.when(r.get("purchased_at")) %></td>
    </tr>
  <% } %>
  </tbody>
  <tfoot><tr><td colspan="6">Total bill of purchased vaccines</td><td class="nowrap"><strong><%= Html.money(total) %></strong></td><td></td></tr></tfoot>
</table>
</div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
