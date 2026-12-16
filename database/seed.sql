-- Demo data for local use. All people, companies and accounts here are fictional.
-- Every password is the username followed by 123, e.g.  supervisor / supervisor123
-- Generate a new hash with:  java -cp webapp/WEB-INF/classes vsb.Crypto <password>
-- The vaccines, their blocks and the demo transactions are added afterwards by vsb.Seed
-- (scripts/setup-db.sh runs it), because blocks are signed by the app's own code.
USE vaccine_safety;

INSERT INTO admins (username, password_hash) VALUES
  ('supervisor', 'pbkdf2_sha256$210000$JnTOSAPsDfRqEyRVEvWAAg==$1/A3ICsTjcqLdWnhL/pY+qhfgDUflqM7MNwfSVSgujo=');

-- alpha_labs and delta_pharma are authorized manufacturers; omega_bio waits for approval.
-- cdc_north and cdc_south are authorized CDCs; cdc_east waits for approval.
INSERT INTO users (role, username, password_hash, email, mobile, dob, gender, address, pincode, status) VALUES
  ('manufacturer', 'alpha_labs',   'pbkdf2_sha256$210000$WXdT3T3vlAuD1qKwGMNi9A==$v/gkgEpF+IOldaLJwUI/XyBCp0kc9wN0rf4/AcxMaX0=',
   'alpha_labs@example.com',   '0000000001', '1995-04-12', 'Other', '1 Example Industrial Area, Demo City', '000001', 'Authorized'),
  ('manufacturer', 'delta_pharma', 'pbkdf2_sha256$210000$SXq7++1F2nl/2iw1JCPZtw==$udZmq272ShJUhdvhFV406s1ZF8jwPYSv0V8i42J7234=',
   'delta_pharma@example.com', '0000000002', '1998-09-30', 'Other', '2 Example Industrial Area, Demo City', '000002', 'Authorized'),
  ('manufacturer', 'omega_bio',    'pbkdf2_sha256$210000$44GxdVs5CdJRJTa4SFGzcw==$JCvX8SdtuhbfWQ//SFNJVH6BOw/SWt6sOst3N6oyeYo=',
   'omega_bio@example.com',    '0000000003', '2001-01-18', 'Other', '3 Example Industrial Area, Demo City', '000003', 'Waiting'),
  ('cdc', 'cdc_north', 'pbkdf2_sha256$210000$bwcbQf4V3IpvnBn0UtmFCw==$+Kr7bey7H3oFRJIvwxWyWRqnOgZW3jCdFFtAjWVjEMY=',
   'cdc_north@example.com', '0000000011', '1990-02-14', 'Female', '11 Example Road, North District', '000011', 'Authorized'),
  ('cdc', 'cdc_south', 'pbkdf2_sha256$210000$2efDzuC/AoYzc9uYU8YEmw==$KaJB51SF3HBna8vqzTT6iiB0hqWYS8Vycr03FXCyzN0=',
   'cdc_south@example.com', '0000000012', '1992-06-08', 'Male',   '12 Example Road, South District', '000012', 'Authorized'),
  ('cdc', 'cdc_east',  'pbkdf2_sha256$210000$ETrpRbTCC1uKI3n6v88gnQ==$CfDNCBH1Pchf4mjKgjjpZ5Ifa43BIeuodkeJFZxFpEE=',
   'cdc_east@example.com',  '0000000013', '1994-11-23', 'Other',  '13 Example Road, East District',  '000013', 'Waiting');

-- Vaccine types. A category's hash is SHA-256 of its name (same as Chain.categoryHash).
INSERT INTO categories (name, hash) VALUES
  ('Inactivated vaccines',     SHA2('Inactivated vaccines', 256)),
  ('Live attenuated vaccines', SHA2('Live attenuated vaccines', 256)),
  ('Messenger RNA vaccines',   SHA2('Messenger RNA vaccines', 256)),
  ('Subunit vaccines',         SHA2('Subunit vaccines', 256)),
  ('Recombinant vaccines',     SHA2('Recombinant vaccines', 256)),
  ('Polysaccharide vaccines',  SHA2('Polysaccharide vaccines', 256)),
  ('Conjugate vaccines',       SHA2('Conjugate vaccines', 256)),
  ('Toxoid vaccines',          SHA2('Toxoid vaccines', 256)),
  ('Viral vector vaccines',    SHA2('Viral vector vaccines', 256));

-- cdc_north has a bank account; cdc_south has to create one first.
INSERT INTO bank_accounts (cdc_id, holder_name, account_number, email, mobile, balance) VALUES
  ((SELECT id FROM users WHERE role = 'cdc' AND username = 'cdc_north'),
   'North District CDC', '64000000011', 'cdc_north@example.com', '0000000011', 50000.00);
