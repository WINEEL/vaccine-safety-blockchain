<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    String pageTitle = "Transaction ID Requests";
    String message = null;
    if (Html.isPost(request)) {
        int id = Html.intParam(request, "id");
        String tid = Crypto.digits(6);
        int n = Db.update("UPDATE tid_requests r JOIN vaccines v ON v.id = r.vaccine_id "
            + "SET r.tid = ?, r.status = 'Issued', r.issued_at = NOW() "
            + "WHERE r.id = ? AND r.status = 'Requested' AND v.manufacturer_id = ?", tid, id, myId);
        message = n > 0 ? "Transaction id generated. The CDC can now see it and complete the purchase." : "That request was already handled.";
    }
    List<Map<String, Object>> rows = Db.query(
        "SELECT r.id, r.status, r.requested_at, r.issued_at, u.username AS cdc, v.vaccine_name, v.manufactured_on, v.price "
      + "FROM tid_requests r JOIN vaccines v ON v.id = r.vaccine_id JOIN users u ON u.id = r.cdc_id "
      + "WHERE v.manufacturer_id = ? ORDER BY FIELD(r.status, 'Requested', 'Issued', 'Used'), r.requested_at DESC", myId);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (message != null) { %><p class="alert ok"><%= Html.h(message) %></p><% } %>
<p class="muted">A CDC must ask for a transaction id before it can buy one of your vaccines. Each id can be used for one purchase.
The id is shown only to the CDC that asked for it.</p>

<% if (rows.isEmpty()) { %>
  <p class="card">No requests yet.</p>
<% } else { %>
<div class="table-wrap">
<table>
  <thead><tr><th>CDC</th><th>Vaccine</th><th>Manufactured</th><th>Price</th><th>Requested</th><th>Status</th><th></th></tr></thead>
  <tbody>
  <% for (Map<String, Object> r : rows) { String st = (String) r.get("status"); %>
    <tr>
      <td><%= Html.h(r.get("cdc")) %></td>
      <td><%= Html.h(r.get("vaccine_name")) %></td>
      <td class="nowrap"><%= Html.h(r.get("manufactured_on")) %></td>
      <td class="nowrap"><%= Html.money(r.get("price")) %></td>
      <td class="nowrap"><%= Html.when(r.get("requested_at")) %></td>
      <td><span class="badge <%= st.equals("Requested") ? "wait" : "ok" %>"><%= st.equals("Issued") ? "Id issued" : st.equals("Used") ? "Purchased" : "Waiting for id" %></span></td>
      <td>
        <% if (st.equals("Requested")) { %>
          <form method="post">
            <%= Html.csrf(session) %>
            <input type="hidden" name="id" value="<%= r.get("id") %>">
            <button class="small">Generate Transaction ID</button>
          </form>
        <% } %>
      </td>
    </tr>
  <% } %>
  </tbody>
</table>
</div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
