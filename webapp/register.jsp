<%
    String role = Html.param(request, "role");
    if (!role.equals("manufacturer")) role = "cdc";
    String roleName = role.equals("cdc") ? "CDC" : "Manufacturer";
    request.setAttribute("nav", role);
    String pageTitle = roleName + " Registration";
    List<String> errors = new ArrayList<>();
    boolean done = false;

    String username = Html.param(request, "username");
    String email = Html.param(request, "email");
    String mobile = Html.param(request, "mobile");
    String dob = Html.param(request, "dob");
    String gender = Html.param(request, "gender");
    String address = Html.param(request, "address");
    String pincode = Html.param(request, "pincode");

    if (Html.isPost(request)) {
        String password = request.getParameter("password");
        if (!username.matches("[A-Za-z0-9_.-]{3,32}")) errors.add("Username must be 3-32 letters, digits, dots, dashes or underscores.");
        if (password == null || password.length() < 6) errors.add("Password must be at least 6 characters.");
        if (!email.matches("[^@\\s]+@[^@\\s]+\\.[^@\\s]+") || email.length() > 255) errors.add("Enter a valid email address.");
        if (!mobile.isEmpty() && !mobile.matches("[0-9+ -]{6,20}")) errors.add("Enter a valid mobile number.");
        if (!dob.isEmpty()) {
            try {
                if (java.time.LocalDate.parse(dob).isAfter(java.time.LocalDate.now())) errors.add("Date of birth cannot be in the future.");
            } catch (java.time.format.DateTimeParseException e) {
                errors.add("Enter a valid date of birth.");
            }
        }
        if (!List.of("", "Male", "Female", "Other").contains(gender)) errors.add("Choose a gender from the list.");
        if (address.length() > 500) errors.add("Address is too long.");
        if (!pincode.isEmpty() && !pincode.matches("[0-9]{4,10}")) errors.add("Pincode must be 4-10 digits.");

        byte[] photo = null;
        String photoType = null;
        jakarta.servlet.http.Part part = null;
        try {
            part = request.getPart("photo");
        } catch (IllegalStateException tooLarge) {
            errors.add("Photo is larger than 2 MB.");
        }
        if (part != null && part.getSize() > 0) {
            photoType = part.getContentType();
            if (!List.of("image/png", "image/jpeg", "image/gif", "image/webp").contains(photoType)) {
                errors.add("Photo must be a PNG, JPEG, GIF or WebP image.");
            } else {
                photo = part.getInputStream().readAllBytes();
            }
        }

        if (errors.isEmpty()) {
            if (Db.count("SELECT COUNT(*) FROM users WHERE role = ? AND username = ?", role, username) > 0) {
                errors.add("That username is already taken.");
            } else {
                Db.update("INSERT INTO users (role, username, password_hash, email, mobile, dob, gender, address, pincode, photo, photo_type) "
                        + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                        role, username, Crypto.hashPassword(password), email, mobile,
                        dob.isEmpty() ? null : java.sql.Date.valueOf(dob), gender, address, pincode, photo, photoType);
                done = true;
            }
        }
    }
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (done) { %>
  <div class="card narrow">
    <p class="alert ok">Registration successful. Your account is now <strong>waiting for authorization</strong> by the supervision server.</p>
    <p><a href="<%= ctx %>/login.jsp?role=<%= role %>">Go to <%= roleName %> login</a></p>
  </div>
<% } else { %>
  <div class="card">
    <% for (String e : errors) { %><p class="alert error"><%= Html.h(e) %></p><% } %>
    <form method="post" action="<%= ctx %>/register.jsp?role=<%= role %>" enctype="multipart/form-data" class="form two-col">
      <label><%= roleName %> name <input name="username" value="<%= Html.h(username) %>" required pattern="[A-Za-z0-9_.\-]{3,32}"></label>
      <label>Password <input name="password" type="password" required minlength="6" autocomplete="new-password"></label>
      <label>Email <input name="email" type="email" value="<%= Html.h(email) %>" required placeholder="name@example.com"></label>
      <label>Mobile <input name="mobile" value="<%= Html.h(mobile) %>"></label>
      <label>Date of birth <input name="dob" type="date" value="<%= Html.h(dob) %>"></label>
      <label>Gender
        <select name="gender">
          <% for (String g : new String[] {"", "Male", "Female", "Other"}) { %>
            <option value="<%= g %>"<%= g.equals(gender) ? " selected" : "" %>><%= g.isEmpty() ? "-- Select --" : g %></option>
          <% } %>
        </select></label>
      <label class="wide">Address <textarea name="address" rows="2"><%= Html.h(address) %></textarea></label>
      <label>Pincode <input name="pincode" value="<%= Html.h(pincode) %>" inputmode="numeric"></label>
      <label>Profile photo (optional, max 2 MB) <input name="photo" type="file" accept="image/png,image/jpeg,image/gif,image/webp"></label>
      <div class="actions wide"><button type="submit">Register</button> <button type="reset" class="secondary">Reset</button></div>
    </form>
  </div>
<% } %>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
