<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    String pageTitle = "Search Vaccines";
    String q = Html.param(request, "q");
    String like = "%" + q.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%";
    List<Map<String, Object>> rows = Db.query(
        "SELECT v.id, v.vaccine_name, v.disease, v.price, v.purchases, c.name AS category, u.username AS manufacturer "
      + "FROM vaccines v JOIN categories c ON c.id = v.category_id JOIN users u ON u.id = v.manufacturer_id "
      + "WHERE v.vaccine_name LIKE ? OR v.disease LIKE ? OR v.description LIKE ? OR c.name LIKE ? "
      + "ORDER BY v.purchases DESC, v.vaccine_name", like, like, like, like);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<div class="card">
  <form method="get" class="form inline">
    <label>Keyword <input name="q" value="<%= Html.h(q) %>" placeholder="e.g. hepatitis, toxoid, liver" autofocus></label>
    <button type="submit">Search</button>
  </form>
  <p class="muted">Searches vaccine names, diseases, categories and description documents. Leave empty to see all vaccines.</p>
</div>

<% if (rows.isEmpty()) { %>
  <p class="card">No vaccines match "<%= Html.h(q) %>".</p>
<% } else { %>
  <div class="vaccine-grid">
  <% for (Map<String, Object> v : rows) { %>
    <a class="vaccine-card" href="<%= ctx %>/cdc/vaccine.jsp?id=<%= v.get("id") %>">
      <img src="<%= ctx %>/photo?kind=vaccine&amp;id=<%= v.get("id") %>" alt="" width="64" height="64">
      <span><strong><%= Html.h(v.get("vaccine_name")) %></strong>
        <%= Html.h(v.get("disease")) %> &middot; <%= Html.h(v.get("category")) %><br>
        by <%= Html.h(v.get("manufacturer")) %> &middot; <%= Html.money(v.get("price")) %> &middot; rank <%= v.get("purchases") %></span>
    </a>
  <% } %>
  </div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
