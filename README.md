# Protecting Vaccine Safety: An Improved, Blockchain-Based, Storage-Efficient Scheme

A web application in which vaccine manufacturers, CDCs (Centers for Disease Control) and a supervision
server track vaccines through a **hash-linked block chain**. Full vaccine records stay in an ordinary
database; only a short, manufacturer-signed digest of each record goes on the chain, so any record that
is changed afterwards is detected before the vaccine is bought.

This was our **B.Tech (Computer Science & Engineering) main project** for the 8th semester (2022&ndash;23) at
**QIS College of Engineering & Technology (Autonomous)**. In 2026 it was brought up to date: same
technology stack (Java, JSP, Tomcat, MySQL) on current versions, a real hash chain with signatures, and
current security practices.

![Home page](docs/screenshots/home.png)

## Team

| Name | Role |
|---|---|
| Motumarri Lakshmi Chandana | Team member |
| Dasari Wineel Wilson | Team member |
| Kollipara Naga Likhitha | Team member |
| Arudra Vineela | Team member |
| M. Prathyusha, Assistant Professor, Dept. of CSE | Project guide |

## Paper

Our write-up of the project appeared as:

> M. Prathyusha, Lakshmi Chandana Motumarri, Dasari Wineel Wilson, Naga Likhitha Kollipara, Arudra Vineela,
> **"An Improved, Blockchain-based, Storage-Efficient Scheme for Vaccine Safety"**,
> *International Journal of Management, Technology and Engineering*, Vol. XIII, Issue V, May 2023, pp. 32&ndash;42.

### Base paper

The project implements the idea of:

> L. Cui, Z. Xiao, F. Chen, H. Dai, J. Li, **"Protecting Vaccine Safety: An Improved, Blockchain-Based, Storage-Efficient Scheme"**,
> *IEEE Transactions on Cybernetics*, vol. 53, no. 6, pp. 3588&ndash;3598, 2023. DOI: [10.1109/TCYB.2022.3163743](https://doi.org/10.1109/TCYB.2022.3163743)

## Roles

| Role | What they do |
|---|---|
| **Supervision server** | Authorizes manufacturers and CDCs, manages vaccine categories, audits every chain (and sees exactly which block or record was changed), and views all vaccines, purchases, CDC bank accounts and the vaccine rank chart. |
| **Manufacturer** | Registers and waits for authorization. Then adds vaccines (each becomes a signed block), generates transaction ids for CDCs, and sees its purchased vaccines and total bill. |
| **CDC** | Registers and waits for authorization. Then opens a demo bank account, searches vaccines, checks each one against the chain, requests a transaction id and buys the vaccine with it. |

## How it works

| Step | Mechanism |
|---|---|
| Categories | Each vaccine category has its own chain. The **SHA-256** hash of the category's name is the "previous hash" of the chain's first block. |
| Adding a vaccine | The full record (with its description and image) is stored in MySQL, the "cloud". The **SHA-256** hash of the record is signed with the manufacturer's **Ed25519** key, and a block holding the hash, the signature and the previous block's hash is appended to the category's chain. |
| Storage efficiency | A block is a few hundred bytes, whatever the size of the vaccine record it protects. |
| Verifying | The app recomputes each record's hash, checks the manufacturer's signature, recomputes each block's hash and follows the previous-hash links. Any change to a record, a block or the order of blocks is reported. |
| Before a purchase | A CDC's vaccine page runs the check first. A vaccine that fails it cannot be requested or bought. |
| Buying | The CDC requests a transaction id, the manufacturer generates one (random, from `SecureRandom`), and the CDC pays with it. Each id works for one purchase. The price is always taken from the database. |
| Passwords | Salted **PBKDF2-HMAC-SHA256** (210,000 iterations). |

> **Note on "blockchain".** The base paper uses a consortium block chain shared between organizations,
> with Merkle trees and aggregate signatures. This project keeps the chain in the same MySQL database and
> uses one signature per block, to show the same idea on one machine: digests on the chain, data off
> the chain, and tampering detected by recomputing hashes. It is not a distributed ledger. To keep the
> demo simple, manufacturers' signing keys are also stored on the server, so anyone with full database
> access could re-sign a forged record. This is a teaching project, not production software.

## Screenshots

| CDC: a verified vaccine, ready to buy | Manufacturer: transaction id requests |
|---|---|
| ![Vaccine details](docs/screenshots/cdc-vaccine.png) | ![Transaction id requests](docs/screenshots/manufacturer-requests.png) |
| **Supervision: the block chain audit** | **Supervision: a changed record is detected** |
| ![Block chain](docs/screenshots/admin-blockchain.png) | ![Tampering detected](docs/screenshots/admin-tampered.png) |

## Tech stack

| | Original (2022&ndash;23) | Now |
|---|---|---|
| Language / runtime | Java 6&ndash;8 | **Java 25 LTS** (21+ works) |
| Web | JSP on Tomcat 7 (`javax.servlet`, Servlet 3.0) | JSP on **Tomcat 11** (`jakarta.servlet`, Servlet 6.1) |
| Database | MySQL 5.x, Connector/J 5.1.5 | **MySQL 8.4 LTS**, Connector/J 26.10 |
| Libraries | 8 jars (Bouncy Castle, COS upload, JavaMail, pager taglib...) plus JS Charts, jQuery and Cuf&oacute;n | **only the MySQL driver**; everything else uses the JDK, Servlet API and plain CSS/JS |

## Getting started (macOS with Homebrew)

```bash
# 1. Install Java 25, Tomcat 11 and MySQL 8.4
brew install openjdk@25 tomcat mysql@8.4
brew services start mysql@8.4

# 2. Create the database, its user and the demo data (drops any existing 'vaccine_safety' database)
scripts/setup-db.sh

# 3. Build and run (downloads the MySQL driver on first run and verifies its checksum)
scripts/run.sh            # foreground, Ctrl+C to stop
# or: scripts/run.sh start / scripts/run.sh stop
```

Open **http://localhost:8080/vaccine-safety/**

On Linux or Windows, install JDK 21+, Tomcat 11 and MySQL 8.4 yourself, then set `JAVA_HOME` and
`CATALINA_HOME` before running the scripts (on Windows, use WSL or Git Bash). If your MySQL root
user has a password, use `scripts/setup-db.sh -p`.

### Demo accounts

Every password is the username followed by `123`.

| Role | Username | Password |
|---|---|---|
| Supervision | `supervisor` | `supervisor123` |
| Manufacturer | `alpha_labs` | `alpha_labs123` |
| Manufacturer | `delta_pharma` | `delta_pharma123` |
| Manufacturer (waiting for authorization) | `omega_bio` | `omega_bio123` |
| CDC (has a bank account and a transaction id ready) | `cdc_north` | `cdc_north123` |
| CDC (no bank account yet) | `cdc_south` | `cdc_south123` |
| CDC (waiting for authorization) | `cdc_east` | `cdc_east123` |

### A 5-minute demo

1. Log in as **cdc_north**, open *My Transaction IDs*, and use the ready id to buy **TetaSafe**.
2. Log in as **alpha_labs**, open *Transaction ID Requests* and generate the id cdc_north asked for. Then *Add Vaccine*, loading a description from [`samples/`](samples/).
3. Log in as **supervisor** and open *Vaccines by Blockchain*: the new vaccine is the newest block of its category's chain.
4. Change a vaccine's record directly in the database, as a dishonest insider might:
   ```bash
   mysql -u root vaccine_safety -e "UPDATE vaccines SET price = 99 WHERE vaccine_name = 'PolioSafe-IPV'"
   ```
5. Reload *Vaccines by Blockchain*: the block is marked invalid. As **cdc_north**, open PolioSafe-IPV: it fails the check and cannot be bought.
6. As **supervisor**, authorize **omega_bio** and **cdc_east**, who can then log in.
7. Run `scripts/setup-db.sh` to start again from clean demo data.

## Configuration

The app reads its database connection from environment variables:

| Variable | Default |
|---|---|
| `VSB_DB_URL` | `jdbc:mysql://localhost:3306/vaccine_safety?...` |
| `VSB_DB_USER` | `vaccine` |
| `VSB_DB_PASSWORD` | `vaccine` |

Change the `vaccine` user's password (in `database/schema.sql`) and set `VSB_DB_PASSWORD` for anything other than local use.

## Project structure

```
src/vsb/             Java helpers: database access, block chain, crypto, login filter, image servlet, demo seeder
webapp/              The web application (JSP pages, CSS, JS, images, WEB-INF/web.xml)
  admin/ manufacturer/ cdc/   pages for each role (protected by AuthFilter)
  WEB-INF/jspf/      shared page layout and fragments
database/            schema.sql and seed.sql (demo accounts and categories)
samples/             vaccine description documents to upload
scripts/             setup-db.sh and run.sh
```

## History

The original 2022&ndash;23 code was built on an existing base project and adapted for our main project.
The 2026 update rewrote it while keeping the same features and roles:

- Upgraded to Java 25, Tomcat 11 (Jakarta EE) and MySQL 8.4, and removed every third-party library except the MySQL driver.
- Replaced the placeholder "blockchain" (vaccines grouped by a SHA-1 hash of their category name) with a real hash-linked
  chain of SHA-256 digests signed with Ed25519, and checks that detect changed records and blocks.
- Fixed login state being shared between all visitors, missing access control, SQL injection (prepared statements everywhere),
  plain-text passwords, cross-site scripting and cross-site request forgery.
- Fixed purchase bugs: the buyer could set the price, a transaction id could be reused for any number of purchases, CDCs had
  no working page to see their transaction id, and manufacturers saw every company's requests.
- Fixed MySQL 8 incompatibilities, broken links, dead pages, Windows-only file paths and a hard-coded category list.
- Organized pages by role, with a shared layout and a new self-made stylesheet and graphics.
- Replaced all sample data with fictional accounts and original sample texts.

## License

[MIT](LICENSE)
