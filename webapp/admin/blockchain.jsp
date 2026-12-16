<%
    String pageTitle = "Vaccines by Blockchain";
    List<Chain.CategoryChain> chains = Chain.verifyAll();
    List<String> empty = new ArrayList<>();
    int bad = 0;
    for (Chain.CategoryChain ch : chains) {
        if (!ch.ok()) bad++;
        if (ch.blocks().isEmpty() && ch.unchained().isEmpty() && ch.problems().isEmpty()) empty.add((String) ch.category().get("name"));
    }
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (bad == 0) { %>
  <p class="alert ok">Every chain verified: block hashes, previous-hash links, manufacturer signatures and vaccine records all match.</p>
<% } else { %>
  <p class="alert error"><strong><%= bad %></strong> chain<%= bad == 1 ? "" : "s" %> failed verification. The blocks marked below show what was changed.</p>
<% } %>

<p class="muted">Each category has its own chain. Block #0 links to the category's hash; each later block links to the
hash of the block before it. A block holds only the vaccine record's SHA-256 hash and the manufacturer's Ed25519
signature, so the chain stays small while the full record stays in the database.</p>

<% for (Chain.CategoryChain ch : chains) {
     if (ch.blocks().isEmpty() && ch.unchained().isEmpty() && ch.problems().isEmpty()) continue; %>
  <section class="card chain-card">
    <div class="chain-head">
      <h2><%= Html.h(ch.category().get("name")) %></h2>
      <span class="badge <%= ch.ok() ? "ok" : "bad" %>"><%= ch.ok() ? "Verified" : "Tampering detected" %></span>
    </div>
    <p class="mono muted">Category hash <%= Html.h(ch.category().get("hash")) %></p>
    <% for (String p : ch.problems()) { %><p class="alert error"><%= Html.h(p) %></p><% } %>
    <div class="chain">
      <% for (Chain.BlockCheck b : ch.blocks()) { Map<String, Object> r = b.row(); %>
        <div class="block <%= b.ok() ? "" : "bad" %>">
          <div class="block-top">
            <strong>Block #<%= r.get("height") %></strong>
            <span class="badge <%= b.ok() ? "ok" : "bad" %>"><%= b.ok() ? "Valid" : "Invalid" %></span>
          </div>
          <p><a href="<%= ctx %>/admin/vaccine.jsp?id=<%= r.get("vaccine_id") %>"><%= Html.h(r.get("vaccine_name")) %></a>
            <span class="muted">by <%= Html.h(r.get("manufacturer")) %></span></p>
          <dl class="hashes">
            <dt>prev</dt><dd class="mono"><%= Html.shortH(r.get("prev_hash"), 16) %></dd>
            <dt>data</dt><dd class="mono"><%= Html.shortH(r.get("data_hash"), 16) %></dd>
            <dt>hash</dt><dd class="mono"><%= Html.shortH(r.get("block_hash"), 16) %></dd>
          </dl>
          <% if (!b.ok()) { %><ul class="problems"><% for (String p : b.problems()) { %><li><%= Html.h(p) %></li><% } %></ul><% } %>
          <p class="muted small"><%= Html.when(r.get("block_created")) %></p>
        </div>
      <% } %>
    </div>
    <% if (!ch.unchained().isEmpty()) { %>
      <div class="alert error">Vaccines in this category with no block on its chain:
        <ul><% for (Map<String, Object> u : ch.unchained()) { %>
          <li><a href="<%= ctx %>/admin/vaccine.jsp?id=<%= u.get("id") %>"><%= Html.h(u.get("vaccine_name")) %></a> (<%= Html.h(u.get("manufacturer")) %>)</li>
        <% } %></ul></div>
    <% } %>
  </section>
<% } %>

<% if (!empty.isEmpty()) { %>
  <p class="muted">Categories with no vaccines yet: <%= Html.h(String.join(", ", empty)) %>.</p>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
