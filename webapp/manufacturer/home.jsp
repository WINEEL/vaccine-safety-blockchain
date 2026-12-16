<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    String pageTitle = "Manufacturer Dashboard";
    long vaccines = Db.count("SELECT COUNT(*) FROM vaccines WHERE manufacturer_id = ?", myId);
    long pending = Db.count("SELECT COUNT(*) FROM tid_requests r JOIN vaccines v ON v.id = r.vaccine_id "
        + "WHERE v.manufacturer_id = ? AND r.status = 'Requested'", myId);
    Map<String, Object> sales = Db.one("SELECT COUNT(*) AS n, COALESCE(SUM(p.amount), 0) AS total FROM purchases p "
        + "JOIN vaccines v ON v.id = p.vaccine_id WHERE v.manufacturer_id = ?", myId);
    Map<String, Object> key = Db.one("SELECT public_key FROM users WHERE id = ?", myId);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<div class="stats">
  <div class="stat"><span><%= vaccines %></span>Vaccines posted</div>
  <div class="stat"><span><%= pending %></span>Transaction ID requests waiting</div>
  <div class="stat"><span><%= sales.get("n") %></span>Vaccines sold</div>
  <div class="stat"><span><%= Html.money(sales.get("total")) %></span>Total bill</div>
</div>

<% if (pending > 0) { %>
  <p class="alert info">CDCs are waiting for <%= pending %> transaction id<%= pending == 1 ? "" : "s" %>.
    <a href="<%= ctx %>/manufacturer/requests.jsp">Generate them</a>.</p>
<% } %>

<div class="card">
  <h2>Welcome, <%= Html.h(myName) %></h2>
  <p>Every vaccine you add is hashed and signed with your Ed25519 signing key, and the signed hash is added to the
  block chain of the vaccine's category. CDCs check that signature and the chain before they buy.</p>
  <% if (key != null && key.get("public_key") != null) { %>
    <p>Your signing key fingerprint: <span class="mono"><%= Crypto.fingerprint((String) key.get("public_key")) %></span></p>
  <% } %>
  <p><a href="<%= ctx %>/manufacturer/add-vaccine.jsp">Add a vaccine</a></p>
</div>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
