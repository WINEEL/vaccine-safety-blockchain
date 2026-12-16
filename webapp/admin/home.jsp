<%
    String pageTitle = "Supervision Dashboard";
    long cdcs = Db.count("SELECT COUNT(*) FROM users WHERE role = 'cdc'");
    long manufacturers = Db.count("SELECT COUNT(*) FROM users WHERE role = 'manufacturer'");
    long waiting = Db.count("SELECT COUNT(*) FROM users WHERE status = 'Waiting'");
    long vaccines = Db.count("SELECT COUNT(*) FROM vaccines");
    long purchases = Db.count("SELECT COUNT(*) FROM purchases");
    List<Chain.CategoryChain> chains = Chain.verifyAll();
    long blocks = 0, bad = 0;
    for (Chain.CategoryChain ch : chains) {
        blocks += ch.blocks().size();
        if (!ch.ok()) bad++;
    }
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<div class="stats">
  <div class="stat"><span><%= cdcs %></span>CDCs</div>
  <div class="stat"><span><%= manufacturers %></span>Manufacturers</div>
  <div class="stat"><span><%= waiting %></span>Waiting for authorization</div>
  <div class="stat"><span><%= vaccines %></span>Vaccines</div>
  <div class="stat"><span><%= blocks %></span>Blocks</div>
  <div class="stat"><span><%= purchases %></span>Purchases</div>
</div>

<% if (bad == 0) { %>
  <p class="alert ok">All <%= chains.size() %> category chains verified: every block links correctly and every vaccine record matches its signed hash.</p>
<% } else { %>
  <p class="alert error"><strong><%= bad %></strong> of <%= chains.size() %> category chains failed verification.
    <a href="<%= ctx %>/admin/blockchain.jsp">Open the block chain audit</a> to see which records were changed.</p>
<% } %>

<div class="card">
  <h2>Supervision server</h2>
  <p>The supervision server represents the national authority. It authorizes manufacturers and CDCs before they can
  log in, defines the vaccine categories (each category starts its own chain), and audits the block chain to trace
  any vaccine record back to the manufacturer that signed it.</p>
  <% if (waiting > 0) { %>
    <p><a href="<%= ctx %>/admin/users.jsp?role=<%= Db.count("SELECT COUNT(*) FROM users WHERE status = 'Waiting' AND role = 'cdc'") > 0 ? "cdc" : "manufacturer" %>">Review accounts waiting for authorization</a></p>
  <% } %>
</div>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
