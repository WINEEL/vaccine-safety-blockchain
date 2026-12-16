<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    int id = Html.intParam(request, "id");
    String detailSql =
        "SELECT v.id, v.vaccine_name, v.disease, v.manufactured_on, v.price, v.doc_name, v.description, v.purchases, "
      + "v.created_at, c.name AS category, u.username AS manufacturer FROM vaccines v "
      + "JOIN categories c ON c.id = v.category_id JOIN users u ON u.id = v.manufacturer_id WHERE v.id = ?";
    Map<String, Object> v = Db.one(detailSql, id);
    if (v == null) { response.sendError(404); return; }
    String pageTitle = "Vaccine Details";

    // Paper: every entity verifies the vaccine's data against the chain before the next circulation step.
    List<String> problems = Chain.checkVaccine(id);
    String message = null, error = null;

    if (Html.isPost(request) && !problems.isEmpty()) {
        error = "This vaccine failed the block chain check, so it cannot be requested or bought.";
    } else if (Html.isPost(request)) {
        String action = Html.param(request, "action");
        if (action.equals("request")) {
            if (Db.count("SELECT COUNT(*) FROM tid_requests WHERE cdc_id = ? AND vaccine_id = ? AND status <> 'Used'", myId, id) > 0) {
                error = "You already have an open transaction id request for this vaccine.";
            } else {
                Db.update("INSERT INTO tid_requests (cdc_id, vaccine_id) VALUES (?, ?)", myId, id);
                message = "Request sent. The manufacturer will generate your transaction id.";
            }
        } else if (action.equals("purchase")) {
            String tid = Html.param(request, "tid");
            error = Db.tx(c -> {
                Map<String, Object> req = Db.one(c, "SELECT id, tid FROM tid_requests WHERE cdc_id = ? AND vaccine_id = ? "
                    + "AND status = 'Issued' FOR UPDATE", myId, id);
                if (req == null) return "You have no transaction id for this vaccine. Request one first.";
                if (!req.get("tid").equals(tid)) return "That transaction id is not correct.";
                Map<String, Object> acc = Db.one(c, "SELECT account_number, balance FROM bank_accounts WHERE cdc_id = ? FOR UPDATE", myId);
                if (acc == null) return "Create a bank account first.";
                java.math.BigDecimal price = (java.math.BigDecimal) Db.one(c, "SELECT price FROM vaccines WHERE id = ?", id).get("price");
                if (((java.math.BigDecimal) acc.get("balance")).compareTo(price) < 0) return "Your balance is too low to buy this vaccine.";
                Db.update(c, "UPDATE bank_accounts SET balance = balance - ? WHERE cdc_id = ?", price, myId);
                Db.update(c, "INSERT INTO purchases (cdc_id, vaccine_id, request_id, tid, account_number, amount) VALUES (?, ?, ?, ?, ?, ?)",
                    myId, id, req.get("id"), tid, acc.get("account_number"), price);
                Db.update(c, "UPDATE tid_requests SET status = 'Used' WHERE id = ?", req.get("id"));
                Db.update(c, "UPDATE vaccines SET purchases = purchases + 1 WHERE id = ?", id);
                return null;
            });
            if (error == null) {
                message = "Vaccine purchased successfully.";
                v = Db.one(detailSql, id);
            }
        }
    }
    Map<String, Object> open = Db.one("SELECT status FROM tid_requests WHERE cdc_id = ? AND vaccine_id = ? AND status <> 'Used'", myId, id);
    Map<String, Object> account = Db.one("SELECT account_number, balance FROM bank_accounts WHERE cdc_id = ?", myId);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (message != null) { %><p class="alert ok"><%= Html.h(message) %></p><% } %>
<% if (error != null) { %><p class="alert error"><%= Html.h(error) %></p><% } %>

<% if (problems.isEmpty()) { %>
  <p class="alert ok">Verified against the block chain: this record matches the hash signed by <%= Html.h(v.get("manufacturer")) %>, and the chain links are intact.</p>
<% } else { %>
  <div class="alert error"><strong>Block chain check failed. Do not use this vaccine record.</strong>
    <ul><% for (String p : problems) { %><li><%= Html.h(p) %></li><% } %></ul></div>
<% } %>

<% if (problems.isEmpty()) { %>
<div class="card">
  <h2>Buy this vaccine</h2>
  <% if (open == null) { %>
    <p>To buy, ask <%= Html.h(v.get("manufacturer")) %> for a transaction id first.</p>
    <form method="post">
      <%= Html.csrf(session) %>
      <input type="hidden" name="action" value="request">
      <button type="submit">Request Transaction ID</button>
    </form>
  <% } else if ("Requested".equals(open.get("status"))) { %>
    <p class="muted">Your request was sent. Waiting for <%= Html.h(v.get("manufacturer")) %> to generate the transaction id.</p>
  <% } else if (account == null) { %>
    <p>Your transaction id is ready. <a href="<%= ctx %>/cdc/account.jsp">Create a bank account</a> to pay.</p>
  <% } else { %>
    <p>Your transaction id is ready (see <a href="<%= ctx %>/cdc/requests.jsp">My Transaction IDs</a>).
      You pay <strong><%= Html.money(v.get("price")) %></strong> from account <span class="mono"><%= Html.h(account.get("account_number")) %></span>
      (balance <%= Html.money(account.get("balance")) %>).</p>
    <form method="post" class="form inline">
      <%= Html.csrf(session) %>
      <input type="hidden" name="action" value="purchase">
      <label>Transaction ID <input name="tid" required pattern="[0-9]{6}" inputmode="numeric" maxlength="6" autocomplete="off"></label>
      <button type="submit">Purchase</button>
    </form>
  <% } %>
</div>
<% } %>

<%@ include file="/WEB-INF/jspf/vaccine-facts.jspf" %>
<p><a href="<%= ctx %>/cdc/search.jsp">Back to search</a></p>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
