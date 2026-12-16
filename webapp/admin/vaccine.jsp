<%
    int id = Html.intParam(request, "id");
    Map<String, Object> v = Db.one(
        "SELECT v.id, v.vaccine_name, v.disease, v.manufactured_on, v.price, v.doc_name, v.description, v.purchases, "
      + "v.created_at, c.name AS category, u.username AS manufacturer FROM vaccines v "
      + "JOIN categories c ON c.id = v.category_id JOIN users u ON u.id = v.manufacturer_id WHERE v.id = ?", id);
    if (v == null) { response.sendError(404); return; }
    String pageTitle = "Vaccine Details";
    Map<String, Object> block = Db.one("SELECT b.height, b.prev_hash, b.data_hash, b.block_hash, b.created_at, c.name AS chain "
        + "FROM blocks b JOIN categories c ON c.id = b.category_id WHERE b.vaccine_id = ?", id);
    List<String> problems = Chain.checkVaccine(id);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (problems.isEmpty()) { %>
  <p class="alert ok">Verified against the block chain: the record matches its signed hash and the chain links are intact.</p>
<% } else { %>
  <div class="alert error"><strong>Verification failed.</strong>
    <ul><% for (String p : problems) { %><li><%= Html.h(p) %></li><% } %></ul></div>
<% } %>

<%@ include file="/WEB-INF/jspf/vaccine-facts.jspf" %>

<% if (block != null) { %>
<div class="card">
  <h2>Block</h2>
  <dl class="facts">
    <dt>Chain</dt><dd><%= Html.h(block.get("chain")) %>, block #<%= block.get("height") %></dd>
    <dt>Previous hash</dt><dd class="mono"><%= Html.h(block.get("prev_hash")) %></dd>
    <dt>Data hash</dt><dd class="mono"><%= Html.h(block.get("data_hash")) %></dd>
    <dt>Block hash</dt><dd class="mono"><%= Html.h(block.get("block_hash")) %></dd>
    <dt>Added</dt><dd><%= Html.when(block.get("created_at")) %></dd>
  </dl>
</div>
<% } %>
<p><a href="<%= ctx %>/admin/vaccines.jsp">Back to all vaccines</a> &middot; <a href="<%= ctx %>/admin/blockchain.jsp">Block chain audit</a></p>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
