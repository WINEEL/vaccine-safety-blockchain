<% String pageTitle = "Home"; %>
<%@ include file="/WEB-INF/jspf/top.jspf" %>

<section class="hero">
  <img src="<%= ctx %>/images/hero.svg" alt="Manufacturers add signed vaccine records; only their hashes go on a block chain that CDCs and the supervision server verify">
</section>

<article class="card">
  <h2>About the project</h2>
  <p class="keywords">Vaccine traceability &middot; block chain &middot; digital signatures &middot; storage efficiency</p>
  <p>Vaccine safety incidents, such as falsified production records or substandard vaccines entering the
  supply chain, damage public trust. A block chain makes records tamper-evident, but putting every vaccine
  record on a chain is slow and makes every node store a lot of data.</p>
  <p>Following the idea of the base paper, this project keeps the full vaccine records in an ordinary
  database (the "cloud") and puts only a short digest of each record, signed by its manufacturer, on a
  hash-linked chain. The supervision server and the CDCs can recompute the digests and check the links,
  so a record that was changed is detected before the vaccine moves on to the next step.</p>
</article>

<article class="card">
  <h2>Who does what</h2>
  <div class="roles">
    <a class="role" href="<%= ctx %>/admin/home.jsp"><strong>Supervision server</strong>
      Authorizes manufacturers and CDCs, manages vaccine categories, audits the block chain and views every purchase, account and vaccine rank.</a>
    <a class="role" href="<%= ctx %>/manufacturer/home.jsp"><strong>Manufacturer</strong>
      Registers, waits for authorization, then adds vaccines (each one becomes a signed block), issues transaction ids and sees its sales.</a>
    <a class="role" href="<%= ctx %>/cdc/home.jsp"><strong>CDC</strong>
      A Center for Disease Control. Registers, opens a bank account, searches vaccines, checks them against the chain, requests a transaction id and buys.</a>
  </div>
</article>

<article class="card">
  <h2>How a vaccine moves</h2>
  <ol class="steps">
    <li>The manufacturer adds a vaccine. Its record is hashed, the hash is signed, and a new block linking to the previous one is added to the category's chain.</li>
    <li>A CDC finds the vaccine. The app recomputes the record's hash, checks the signature and the chain links, and shows whether the vaccine is verified.</li>
    <li>The CDC requests a transaction id; the manufacturer generates it; the CDC pays with it from its bank account. A vaccine that fails verification cannot be bought.</li>
    <li>The supervision server can audit every chain at any time and sees exactly which block or record was changed.</li>
  </ol>
</article>

<%@ include file="/WEB-INF/jspf/bottom.jspf" %>
