<%@ page isErrorPage="true" %>
<%
    Integer status = (Integer) request.getAttribute("jakarta.servlet.error.status_code");
    String message = (String) request.getAttribute("jakarta.servlet.error.message");
    int code = status == null ? 500 : status;
    String pageTitle = code == 404 ? "Page not found" : code == 403 ? "Not allowed" : "Something went wrong";
    if (exception != null) application.log("Vaccine Safety error", exception);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>
<div class="card">
  <% if (code == 404) { %>
    <p>The page you asked for does not exist.</p>
  <% } else if (code == 403) { %>
    <p><%= Html.h(message) %></p>
  <% } else { %>
    <p>The server could not complete the request. Check that MySQL is running and the database is set up
    (see the README). Details were written to the server log.</p>
  <% } %>
  <p><a href="<%= ctx %>/">Back to the home page</a></p>
</div>
<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
