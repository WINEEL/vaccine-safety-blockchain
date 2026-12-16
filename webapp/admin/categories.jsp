<%
    String pageTitle = "Vaccine Categories";
    String message = null, error = null;
    String name = Html.param(request, "name");
    if (Html.isPost(request)) {
        if (name.isEmpty() || name.length() > 100) {
            error = "Enter a category name of up to 100 characters.";
        } else if (Db.count("SELECT COUNT(*) FROM categories WHERE name = ?", name) > 0) {
            error = "That category already exists.";
        } else {
            Db.update("INSERT INTO categories (name, hash) VALUES (?, ?)", name, Chain.categoryHash(name));
            message = "Category added. Its hash starts a new block chain.";
            name = "";
        }
    }
    List<Map<String, Object>> cats = Db.query(
        "SELECT c.id, c.name, c.hash, c.created_at, COUNT(b.id) AS blocks FROM categories c "
      + "LEFT JOIN blocks b ON b.category_id = c.id GROUP BY c.id ORDER BY c.name");
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (message != null) { %><p class="alert ok"><%= Html.h(message) %></p><% } %>
<% if (error != null) { %><p class="alert error"><%= Html.h(error) %></p><% } %>

<div class="card">
  <h2>Add category</h2>
  <form method="post" class="form inline">
    <%= Html.csrf(session) %>
    <label>Category name <input name="name" value="<%= Html.h(name) %>" required maxlength="100" placeholder="e.g. Toxoid vaccines"></label>
    <button type="submit">Add Category</button>
  </form>
  <p class="muted">The category hash is SHA-256 of its name. It is the "previous hash" of the first block in the category's chain.</p>
</div>

<div class="table-wrap">
<table>
  <thead><tr><th>ID</th><th>Category</th><th>Hash code (SHA-256)</th><th>Blocks</th><th>Added</th></tr></thead>
  <tbody>
  <% for (Map<String, Object> c : cats) { %>
    <tr>
      <td><%= c.get("id") %></td>
      <td><%= Html.h(c.get("name")) %></td>
      <td class="mono"><%= Html.h(c.get("hash")) %></td>
      <td><%= c.get("blocks") %></td>
      <td class="nowrap"><%= Html.when(c.get("created_at")) %></td>
    </tr>
  <% } %>
  </tbody>
</table>
</div>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
