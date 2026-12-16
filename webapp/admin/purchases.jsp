<%
    String pageTitle = "All Purchases";
    List<Map<String, Object>> rows = Db.query(
        "SELECT p.tid, p.account_number, p.amount, p.purchased_at, cdc.id AS cdc_id, cdc.username AS cdc, "
      + "m.username AS manufacturer, v.vaccine_name, v.manufactured_on FROM purchases p "
      + "JOIN users cdc ON cdc.id = p.cdc_id JOIN vaccines v ON v.id = p.vaccine_id "
      + "JOIN users m ON m.id = v.manufacturer_id ORDER BY p.purchased_at DESC, p.id DESC");
    java.math.BigDecimal total = java.math.BigDecimal.ZERO;
    for (Map<String, Object> r : rows) total = total.add((java.math.BigDecimal) r.get("amount"));
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (rows.isEmpty()) { %>
  <p class="card">No purchases yet.</p>
<% } else { %>
<div class="table-wrap">
<table>
  <thead><tr><th>CDC</th><th></th><th>Account</th><th>Transaction ID</th><th>Manufacturer</th><th>Vaccine</th><th>Manufactured</th><th>Cost</th><th>Date</th></tr></thead>
  <tbody>
  <% for (Map<String, Object> r : rows) { %>
    <tr>
      <td><img class="avatar" src="<%= ctx %>/photo?kind=user&amp;id=<%= r.get("cdc_id") %>" alt="" width="36" height="36"></td>
      <td><%= Html.h(r.get("cdc")) %></td>
      <td class="mono"><%= Html.h(r.get("account_number")) %></td>
      <td class="mono"><%= Html.h(r.get("tid")) %></td>
      <td><%= Html.h(r.get("manufacturer")) %></td>
      <td><%= Html.h(r.get("vaccine_name")) %></td>
      <td class="nowrap"><%= Html.h(r.get("manufactured_on")) %></td>
      <td class="nowrap"><%= Html.money(r.get("amount")) %></td>
      <td class="nowrap"><%= Html.when(r.get("purchased_at")) %></td>
    </tr>
  <% } %>
  </tbody>
  <tfoot><tr><td colspan="7">Total</td><td class="nowrap"><strong><%= Html.money(total) %></strong></td><td></td></tr></tfoot>
</table>
</div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
