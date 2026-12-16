<%
    String pageTitle = "Vaccine Rank Results";
    List<Map<String, Object>> rows = Db.query(
        "SELECT CONCAT(v.vaccine_name, ' (', u.username, ')') AS label, v.purchases AS value FROM vaccines v "
      + "JOIN users u ON u.id = v.manufacturer_id ORDER BY v.purchases DESC, label");
    double max = 0;
    for (Map<String, Object> r : rows) max = Math.max(max, ((Number) r.get("value")).doubleValue());
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<p class="muted">A vaccine's rank is the number of times CDCs have purchased it.</p>
<% if (rows.isEmpty()) { %>
  <p class="card">No vaccines yet.</p>
<% } else { %>
  <div class="card chart" role="img" aria-label="Purchases per vaccine">
    <% for (Map<String, Object> r : rows) {
         double v = ((Number) r.get("value")).doubleValue();
         double pct = max > 0 ? v * 100 / max : 0; %>
      <div class="bar-row">
        <span class="bar-label" title="<%= Html.h(r.get("label")) %>"><%= Html.h(r.get("label")) %></span>
        <span class="bar-track"><span class="bar" style="width: <%= String.format(java.util.Locale.ROOT, "%.1f", pct) %>%"></span></span>
        <span class="bar-value"><%= r.get("value") %> <small>purchases</small></span>
      </div>
    <% } %>
  </div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
