<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    String pageTitle = "My Vaccines";
    List<Map<String, Object>> rows = Db.query(
        "SELECT v.id, v.vaccine_name, v.disease, v.manufactured_on, v.price, v.doc_name, v.purchases, v.created_at, "
      + "c.name AS category, b.height FROM vaccines v JOIN categories c ON c.id = v.category_id "
      + "LEFT JOIN blocks b ON b.vaccine_id = v.id WHERE v.manufacturer_id = ? ORDER BY v.id DESC", myId);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (rows.isEmpty()) { %>
  <p class="card">You have not added any vaccines yet. <a href="<%= ctx %>/manufacturer/add-vaccine.jsp">Add one</a>.</p>
<% } else { %>
<div class="table-wrap">
<table>
  <thead><tr><th>Image</th><th>Vaccine</th><th>For</th><th>Category</th><th>Manufactured</th><th>Price</th><th>Document</th><th>Posted</th><th>Rank</th><th>Block chain</th></tr></thead>
  <tbody>
  <% for (Map<String, Object> v : rows) { boolean ok = Chain.checkVaccine(((Number) v.get("id")).intValue()).isEmpty(); %>
    <tr>
      <td><img class="thumb" src="<%= ctx %>/photo?kind=vaccine&amp;id=<%= v.get("id") %>" alt="" width="44" height="44"></td>
      <td><%= Html.h(v.get("vaccine_name")) %></td>
      <td><%= Html.h(v.get("disease")) %></td>
      <td><%= Html.h(v.get("category")) %></td>
      <td class="nowrap"><%= Html.h(v.get("manufactured_on")) %></td>
      <td class="nowrap"><%= Html.money(v.get("price")) %></td>
      <td><%= Html.h(v.get("doc_name")) %></td>
      <td class="nowrap"><%= Html.when(v.get("created_at")) %></td>
      <td><%= v.get("purchases") %></td>
      <td class="nowrap"><span class="badge <%= ok ? "ok" : "bad" %>"><%= ok ? "Block #" + v.get("height") + " verified" : "Failed check" %></span></td>
    </tr>
  <% } %>
  </tbody>
</table>
</div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
