<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    String pageTitle = "Bank Account";
    List<String> errors = new ArrayList<>();
    String message = null;
    java.math.BigDecimal maxDeposit = new java.math.BigDecimal("1000000");

    String holder = Html.param(request, "holder");
    String email = Html.param(request, "email");
    String mobile = Html.param(request, "mobile");
    String amountText = Html.param(request, "amount");

    if (Html.isPost(request)) {
        java.math.BigDecimal amount = null;
        try {
            amount = new java.math.BigDecimal(amountText.isEmpty() ? "0" : amountText);
            if (amount.signum() < 0 || amount.compareTo(maxDeposit) > 0 || amount.scale() > 2) {
                errors.add("Enter an amount between 0 and 10,00,000 with at most 2 decimals.");
            }
        } catch (NumberFormatException e) {
            errors.add("Enter the amount as a number.");
        }
        String action = Html.param(request, "action");
        if (action.equals("create")) {
            if (holder.isEmpty() || holder.length() > 100) errors.add("Enter the account holder's name.");
            if (!email.matches("[^@\\s]+@[^@\\s]+\\.[^@\\s]+") || email.length() > 255) errors.add("Enter a valid email address.");
            if (!mobile.isEmpty() && !mobile.matches("[0-9+ -]{6,20}")) errors.add("Enter a valid mobile number.");
            if (errors.isEmpty()) {
                if (Db.count("SELECT COUNT(*) FROM bank_accounts WHERE cdc_id = ?", myId) > 0) {
                    errors.add("You already have an account.");
                } else {
                    // 11-digit account number starting with 64, as in the original project.
                    String number;
                    do { number = "64" + Crypto.digits(9); }
                    while (Db.count("SELECT COUNT(*) FROM bank_accounts WHERE account_number = ?", number) > 0);
                    Db.update("INSERT INTO bank_accounts (cdc_id, holder_name, account_number, email, mobile, balance) "
                        + "VALUES (?, ?, ?, ?, ?, ?)", myId, holder, number, email, mobile, amount.setScale(2));
                    message = "Account created. Your account number is " + number + ".";
                }
            }
        } else if (action.equals("deposit")) {
            if (errors.isEmpty() && amount.signum() == 0) errors.add("Enter an amount above 0.");
            if (errors.isEmpty()) {
                Db.update("UPDATE bank_accounts SET balance = balance + ? WHERE cdc_id = ?", amount.setScale(2), myId);
                message = "Added " + String.format(Locale.ENGLISH, "%,.2f", amount) + " to your account.";
            }
        }
    }
    Map<String, Object> account = Db.one("SELECT * FROM bank_accounts WHERE cdc_id = ?", myId);
    if (account == null && holder.isEmpty()) {
        holder = myName;
        email = (String) me.get("email");
    }
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (message != null) { %><p class="alert ok"><%= Html.h(message) %></p><% } %>
<% for (String e : errors) { %><p class="alert error"><%= Html.h(e) %></p><% } %>

<% if (account == null) { %>
  <div class="card">
    <h2>Create account</h2>
    <form method="post" class="form two-col">
      <%= Html.csrf(session) %>
      <input type="hidden" name="action" value="create">
      <label>Account holder name <input name="holder" value="<%= Html.h(holder) %>" required maxlength="100"></label>
      <label>Email <input name="email" type="email" value="<%= Html.h(email) %>" required></label>
      <label>Mobile <input name="mobile" value="<%= Html.h(mobile) %>"></label>
      <label>Opening amount (&#8377;) <input name="amount" value="<%= Html.h(amountText) %>" inputmode="decimal" placeholder="0.00"></label>
      <div class="actions wide"><button type="submit">Create Account</button></div>
    </form>
  </div>
<% } else { %>
  <div class="card">
    <h2>Your account</h2>
    <dl class="facts">
      <dt>Account holder</dt><dd><%= Html.h(account.get("holder_name")) %></dd>
      <dt>Account number</dt><dd class="mono"><%= Html.h(account.get("account_number")) %></dd>
      <dt>Email</dt><dd><%= Html.h(account.get("email")) %></dd>
      <dt>Mobile</dt><dd><%= Html.h(account.get("mobile")) %></dd>
      <dt>Balance</dt><dd><strong><%= Html.money(account.get("balance")) %></strong></dd>
      <dt>Created</dt><dd><%= Html.when(account.get("created_at")) %></dd>
    </dl>
  </div>
  <div class="card">
    <h2>Add money</h2>
    <form method="post" class="form inline">
      <%= Html.csrf(session) %>
      <input type="hidden" name="action" value="deposit">
      <label>Amount (&#8377;) <input name="amount" required inputmode="decimal" placeholder="e.g. 5000"></label>
      <button type="submit">Add Money</button>
    </form>
  </div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
