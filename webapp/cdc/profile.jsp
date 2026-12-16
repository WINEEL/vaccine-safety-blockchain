<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    String pageTitle = "My Profile";
    Map<String, Object> u = Db.one("SELECT id, role, username, email, mobile, dob, gender, address, pincode, status, "
        + "created_at, public_key FROM users WHERE id = ?", myId);
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>
<%@ include file="/WEB-INF/jspf/profile-facts.jspf" %>
<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
