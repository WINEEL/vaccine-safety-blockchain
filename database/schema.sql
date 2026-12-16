-- Protecting Vaccine Safety: An Improved, Blockchain-Based, Storage-Efficient Scheme
-- Database schema for MySQL 8.4+.  Run as an admin user:  mysql -u root < database/schema.sql
-- WARNING: this drops and recreates the `vaccine_safety` database.

DROP DATABASE IF EXISTS vaccine_safety;
CREATE DATABASE vaccine_safety CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE vaccine_safety;

-- Supervision server (the national authority that oversees the system).
CREATE TABLE admins (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  username      VARCHAR(64)  NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL
);

-- Manufacturers and CDCs (Centers for Disease Control). Both register, then wait for
-- the supervision server to authorize them before they can log in.
CREATE TABLE users (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  role          ENUM('manufacturer', 'cdc') NOT NULL,
  username      VARCHAR(64)  NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  email         VARCHAR(255) NOT NULL,
  mobile        VARCHAR(20),
  dob           DATE,
  gender        VARCHAR(16),
  address       VARCHAR(500),
  pincode       VARCHAR(10),
  status        ENUM('Waiting', 'Authorized') NOT NULL DEFAULT 'Waiting',
  photo         MEDIUMBLOB,
  photo_type    VARCHAR(50),
  public_key    TEXT,                       -- manufacturers only: Ed25519, Base64 X.509
  private_key   TEXT,                       -- manufacturers only: Ed25519, Base64 PKCS#8
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_user (role, username)
);

-- Vaccine categories. Each category has its own chain of blocks; the SHA-256 hash of the
-- category name is the "previous hash" of that chain's first block.
CREATE TABLE categories (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  name       VARCHAR(100) NOT NULL UNIQUE,
  hash       CHAR(64)     NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Vaccines posted by manufacturers. The record itself stays in this table ("the cloud");
-- only its hash and the manufacturer's signature go into the block chain.
CREATE TABLE vaccines (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  manufacturer_id INT           NOT NULL,
  category_id     INT           NOT NULL,
  disease         VARCHAR(100)  NOT NULL,   -- "vaccine for"
  vaccine_name    VARCHAR(100)  NOT NULL,
  manufactured_on DATE          NOT NULL,
  price           DECIMAL(10,2) NOT NULL,
  doc_name        VARCHAR(255)  NOT NULL,   -- name of the description document
  description     TEXT          NOT NULL,
  image           MEDIUMBLOB,
  image_type      VARCHAR(50),
  purchases       INT           NOT NULL DEFAULT 0,   -- the vaccine's rank
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (manufacturer_id) REFERENCES users (id),
  FOREIGN KEY (category_id) REFERENCES categories (id)
);

-- The block chain: one block per vaccine, linked by hashes within its category.
--   data_hash  = SHA-256 of the vaccine record (see Chain.java)
--   signature  = manufacturer's Ed25519 signature of data_hash
--   block_hash = SHA-256 of category, height, prev_hash, data_hash and signature
CREATE TABLE blocks (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  category_id INT          NOT NULL,
  height      INT          NOT NULL,
  vaccine_id  INT          NOT NULL UNIQUE,
  prev_hash   CHAR(64)     NOT NULL,
  data_hash   CHAR(64)     NOT NULL,
  signature   VARCHAR(255) NOT NULL,
  block_hash  CHAR(64)     NOT NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_block (category_id, height),
  FOREIGN KEY (category_id) REFERENCES categories (id),
  FOREIGN KEY (vaccine_id) REFERENCES vaccines (id)
);

-- One demo bank account per CDC, used to pay for vaccines.
CREATE TABLE bank_accounts (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  cdc_id         INT           NOT NULL UNIQUE,
  holder_name    VARCHAR(100)  NOT NULL,
  account_number CHAR(11)      NOT NULL UNIQUE,
  email          VARCHAR(255)  NOT NULL,
  mobile         VARCHAR(20),
  balance        DECIMAL(12,2) NOT NULL DEFAULT 0,
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (cdc_id) REFERENCES users (id)
);

-- A CDC asks the manufacturer for a transaction id before it can buy a vaccine.
-- Requested -> Issued (manufacturer generated the id) -> Used (purchase completed).
CREATE TABLE tid_requests (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  cdc_id       INT      NOT NULL,
  vaccine_id   INT      NOT NULL,
  tid          CHAR(6),
  status       ENUM('Requested', 'Issued', 'Used') NOT NULL DEFAULT 'Requested',
  requested_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  issued_at    DATETIME,
  FOREIGN KEY (cdc_id) REFERENCES users (id),
  FOREIGN KEY (vaccine_id) REFERENCES vaccines (id)
);

CREATE TABLE purchases (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  cdc_id         INT           NOT NULL,
  vaccine_id     INT           NOT NULL,
  request_id     INT           NOT NULL UNIQUE,
  tid            CHAR(6)       NOT NULL,
  account_number CHAR(11)      NOT NULL,
  amount         DECIMAL(10,2) NOT NULL,
  purchased_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (cdc_id) REFERENCES users (id),
  FOREIGN KEY (vaccine_id) REFERENCES vaccines (id),
  FOREIGN KEY (request_id) REFERENCES tid_requests (id)
);

-- Application login used by the web app (see Db.java). Change the password outside local development.
CREATE USER IF NOT EXISTS 'vaccine'@'localhost' IDENTIFIED BY 'vaccine';
GRANT SELECT, INSERT, UPDATE, DELETE ON vaccine_safety.* TO 'vaccine'@'localhost';
