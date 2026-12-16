<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    String pageTitle = "CDC Dashboard";
    Map<String, Object> account = Db.one("SELECT account_number, balance FROM bank_accounts WHERE cdc_id = ?", myId);
    long bought = Db.count("SELECT COUNT(*) FROM purchases WHERE cdc_id = ?", myId);
    long waiting = Db.count("SELECT COUNT(*) FROM tid_requests WHERE cdc_id = ? AND status = 'Requested'", myId);
    long ready = Db.count("SELECT COUNT(*) FROM tid_requests WHERE cdc_id = ? AND status = 'Issued'", myId);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<div class="stats">
  <div class="stat"><span><%= account == null ? "&ndash;" : Html.money(account.get("balance")) %></span>Account balance</div>
  <div class="stat"><span><%= bought %></span>Vaccines bought</div>
  <div class="stat"><span><%= waiting %></span>Waiting for a transaction id</div>
  <div class="stat"><span><%= ready %></span>Transaction ids ready to use</div>
</div>

<% if (account == null) { %>
  <p class="alert info">Create a bank account before you buy vaccines. <a href="<%= ctx %>/cdc/account.jsp">Create account</a>.</p>
<% } %>
<% if (ready > 0) { %>
  <p class="alert ok">You have <%= ready %> transaction id<%= ready == 1 ? "" : "s" %> ready. <a href="<%= ctx %>/cdc/requests.jsp">Complete the purchase</a>.</p>
<% } %>

<div class="card">
  <h2>Welcome, <%= Html.h(myName) %></h2>
  <ol class="steps">
    <li><a href="<%= ctx %>/cdc/search.jsp">Search for a vaccine</a> and open it. The app checks it against the block chain.</li>
    <li>Request a transaction id. The manufacturer generates it.</li>
    <li>Enter the id to pay from your <a href="<%= ctx %>/cdc/account.jsp">bank account</a>. Each id works for one purchase.</li>
  </ol>
</div>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
