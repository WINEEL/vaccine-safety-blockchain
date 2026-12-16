<%
    String pageTitle = "All Vaccines";
    List<Map<String, Object>> rows = Db.query(
        "SELECT v.id, v.vaccine_name, v.disease, v.manufactured_on, v.price, v.purchases, c.name AS category, "
      + "u.username AS manufacturer FROM vaccines v JOIN categories c ON c.id = v.category_id "
      + "JOIN users u ON u.id = v.manufacturer_id ORDER BY v.id DESC");
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (rows.isEmpty()) { %>
  <p class="card">No vaccines have been posted yet.</p>
<% } else { %>
<div class="table-wrap">
<table>
  <thead><tr><th>Image</th><th>Vaccine</th><th>For</th><th>Category</th><th>Manufacturer</th><th>Manufactured</th><th>Price</th><th>Rank</th><th></th></tr></thead>
  <tbody>
  <% for (Map<String, Object> v : rows) { %>
    <tr>
      <td><img class="thumb" src="<%= ctx %>/photo?kind=vaccine&amp;id=<%= v.get("id") %>" alt="" width="44" height="44"></td>
      <td><%= Html.h(v.get("vaccine_name")) %></td>
      <td><%= Html.h(v.get("disease")) %></td>
      <td><%= Html.h(v.get("category")) %></td>
      <td><%= Html.h(v.get("manufacturer")) %></td>
      <td class="nowrap"><%= Html.h(v.get("manufactured_on")) %></td>
      <td class="nowrap"><%= Html.money(v.get("price")) %></td>
      <td><%= v.get("purchases") %></td>
      <td><a href="<%= ctx %>/admin/vaccine.jsp?id=<%= v.get("id") %>">Details</a></td>
    </tr>
  <% } %>
  </tbody>
</table>
</div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
