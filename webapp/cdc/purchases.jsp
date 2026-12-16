<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    String pageTitle = "My Purchases";
    List<Map<String, Object>> rows = Db.query(
        "SELECT p.tid, p.account_number, p.amount, p.purchased_at, v.id AS vaccine_id, v.vaccine_name, v.manufactured_on, "
      + "u.username AS manufacturer FROM purchases p JOIN vaccines v ON v.id = p.vaccine_id "
      + "JOIN users u ON u.id = v.manufacturer_id WHERE p.cdc_id = ? ORDER BY p.purchased_at DESC, p.id DESC", myId);
    java.math.BigDecimal total = java.math.BigDecimal.ZERO;
    for (Map<String, Object> r : rows) total = total.add((java.math.BigDecimal) r.get("amount"));
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (rows.isEmpty()) { %>
  <p class="card">You have not bought any vaccines yet.</p>
<% } else { %>
<div class="table-wrap">
<table>
  <thead><tr><th></th><th>Vaccine</th><th>Manufacturer</th><th>Manufactured</th><th>Account</th><th>Transaction ID</th><th>Cost</th><th>Date</th></tr></thead>
  <tbody>
  <% for (Map<String, Object> r : rows) { %>
    <tr>
      <td><img class="thumb" src="<%= ctx %>/photo?kind=vaccine&amp;id=<%= r.get("vaccine_id") %>" alt="" width="36" height="36"></td>
      <td><a href="<%= ctx %>/cdc/vaccine.jsp?id=<%= r.get("vaccine_id") %>"><%= Html.h(r.get("vaccine_name")) %></a></td>
      <td><%= Html.h(r.get("manufacturer")) %></td>
      <td class="nowrap"><%= Html.h(r.get("manufactured_on")) %></td>
      <td class="mono"><%= Html.h(r.get("account_number")) %></td>
      <td class="mono"><%= Html.h(r.get("tid")) %></td>
      <td class="nowrap"><%= Html.money(r.get("amount")) %></td>
      <td class="nowrap"><%= Html.when(r.get("purchased_at")) %></td>
    </tr>
  <% } %>
  </tbody>
  <tfoot><tr><td colspan="6">Total spent</td><td class="nowrap"><strong><%= Html.money(total) %></strong></td><td></td></tr></tfoot>
</table>
</div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
