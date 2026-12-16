<%@ include file="/WEB-INF/jspf/me.jspf" %>
<%
    String pageTitle = "Add Vaccine";
    List<Map<String, Object>> cats = Db.query("SELECT id, name FROM categories ORDER BY name");
    List<String> errors = new ArrayList<>();
    Map<String, Object> added = null;

    String categoryId = Html.param(request, "category");
    String disease = Html.param(request, "disease");
    String vaccineName = Html.param(request, "vaccine_name");
    String made = Html.param(request, "manufactured_on");
    String price = Html.param(request, "price");
    String docName = Html.param(request, "doc_name");
    String description = request.getParameter("description") == null ? "" : request.getParameter("description").strip();

    if (Html.isPost(request)) {
        boolean catOk = false;
        for (Map<String, Object> c : cats) if (String.valueOf(c.get("id")).equals(categoryId)) catOk = true;
        if (!catOk) errors.add("Select a category.");
        if (disease.isEmpty() || disease.length() > 100) errors.add("Enter what the vaccine is for (up to 100 characters).");
        if (vaccineName.isEmpty() || vaccineName.length() > 100) errors.add("Enter the vaccine name (up to 100 characters).");
        java.time.LocalDate madeOn = null;
        try {
            madeOn = java.time.LocalDate.parse(made);
            if (madeOn.isAfter(java.time.LocalDate.now())) errors.add("The manufacturing date cannot be in the future.");
        } catch (java.time.format.DateTimeParseException e) {
            errors.add("Enter the manufacturing date.");
        }
        java.math.BigDecimal amount = null;
        try {
            amount = new java.math.BigDecimal(price);
            if (amount.signum() <= 0 || amount.compareTo(new java.math.BigDecimal("10000000")) >= 0 || amount.scale() > 2) {
                errors.add("Enter a price above 0 and below 1,00,00,000 with at most 2 decimals.");
            }
        } catch (NumberFormatException e) {
            errors.add("Enter the price as a number, e.g. 1450 or 1450.50");
        }
        if (description.isEmpty() || description.length() > 60000) errors.add("Load or type the vaccine description (up to 60,000 characters).");
        if (docName.isEmpty()) docName = "description.txt";
        if (docName.length() > 255) errors.add("The description document's name is too long.");

        byte[] image = null;
        String imageType = null;
        jakarta.servlet.http.Part part = null;
        try {
            part = request.getPart("image");
        } catch (IllegalStateException tooLarge) {
            errors.add("Image is larger than 2 MB.");
        }
        if (part != null && part.getSize() > 0) {
            imageType = part.getContentType();
            if (!List.of("image/png", "image/jpeg", "image/gif", "image/webp").contains(imageType)) {
                errors.add("Image must be a PNG, JPEG, GIF or WebP file.");
            } else {
                image = part.getInputStream().readAllBytes();
            }
        }

        if (errors.isEmpty()) {
            final java.time.LocalDate d = madeOn;
            final java.math.BigDecimal p = amount.setScale(2);
            final byte[] img = image;
            final String imgType = imageType, doc = docName, dis = disease, name = vaccineName, desc = description;
            final int catId = Integer.parseInt(categoryId);
            int id = Db.tx(c -> Chain.addVaccine(c, myId, catId, dis, name, d, p, doc, desc, img, imgType));
            added = Db.one("SELECT v.vaccine_name, b.height, b.block_hash, c.name AS chain FROM vaccines v "
                + "JOIN blocks b ON b.vaccine_id = v.id JOIN categories c ON c.id = b.category_id WHERE v.id = ?", id);
            categoryId = disease = vaccineName = made = price = docName = description = "";
        }
    }
%>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<% if (added != null) { %>
  <p class="alert ok"><strong><%= Html.h(added.get("vaccine_name")) %></strong> was added as block #<%= added.get("height") %>
    of the <%= Html.h(added.get("chain")) %> chain. Block hash <span class="mono"><%= Html.shortH(added.get("block_hash"), 16) %></span>.
    <a href="<%= ctx %>/manufacturer/vaccines.jsp">See my vaccines</a>.</p>
<% } %>
<% for (String e : errors) { %><p class="alert error"><%= Html.h(e) %></p><% } %>

<div class="card">
  <form method="post" action="<%= ctx %>/manufacturer/add-vaccine.jsp" enctype="multipart/form-data" class="form two-col">
    <%= Html.csrf(session) %>
    <label>Category
      <select name="category" required>
        <option value="">-- Select category --</option>
        <% for (Map<String, Object> c : cats) { %>
          <option value="<%= c.get("id") %>"<%= String.valueOf(c.get("id")).equals(categoryId) ? " selected" : "" %>><%= Html.h(c.get("name")) %></option>
        <% } %>
      </select></label>
    <label>Vaccine for (disease) <input name="disease" value="<%= Html.h(disease) %>" required maxlength="100" placeholder="e.g. Hepatitis A"></label>
    <label>Vaccine name <input name="vaccine_name" value="<%= Html.h(vaccineName) %>" required maxlength="100"></label>
    <label>Manufacturing date <input name="manufactured_on" type="date" value="<%= Html.h(made) %>" required></label>
    <label>Price (&#8377;) <input name="price" value="<%= Html.h(price) %>" required inputmode="decimal" placeholder="e.g. 1450.00"></label>
    <label>Vaccine image (optional, max 2 MB) <input name="image" type="file" accept="image/png,image/jpeg,image/gif,image/webp"></label>
    <label>Description document (.txt) <input type="file" accept=".txt,text/plain" data-load-into="description" data-name-into="doc_name"></label>
    <label>Document name <input id="doc_name" name="doc_name" value="<%= Html.h(docName) %>" maxlength="255" placeholder="description.txt"></label>
    <label class="wide">Document content <textarea id="description" name="description" rows="10" required><%= Html.h(description) %></textarea></label>
    <div class="actions wide"><button type="submit">Add Vaccine</button>
      <span class="muted">The record is hashed, signed with your key and added to the category's block chain.</span></div>
  </form>
</div>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
