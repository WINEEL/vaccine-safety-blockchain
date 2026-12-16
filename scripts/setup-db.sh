#!/usr/bin/env bash
# Creates (or re-creates) the `vaccine_safety` database, its app user and the demo data.
# Usage:  scripts/setup-db.sh            (uses: mysql -u root)
#         scripts/setup-db.sh -p         (any extra arguments are passed to mysql, e.g. -p for a password prompt)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

MYSQL="$(command -v mysql || true)"
if [[ -z "$MYSQL" ]] && command -v brew >/dev/null; then
  MYSQL="$(brew --prefix mysql@8.4 2>/dev/null)/bin/mysql"
fi
[[ -x "$MYSQL" ]] || { echo "mysql client not found. Install MySQL 8.4 (see README)." >&2; exit 1; }

echo "This drops and re-creates the 'vaccine_safety' database."
"$MYSQL" -u "${MYSQL_ADMIN_USER:-root}" "$@" < "$ROOT/database/schema.sql"
"$MYSQL" -u "${MYSQL_ADMIN_USER:-root}" "$@" < "$ROOT/database/seed.sql"

# Vaccines are added through the app's own code, which builds their blocks and signatures.
"$ROOT/scripts/run.sh" build
java_home="${JAVA_HOME:-}"
if [[ -z "$java_home" ]] && command -v brew >/dev/null; then
  for jdk in openjdk@25 openjdk@21 openjdk; do
    prefix="$(brew --prefix "$jdk" 2>/dev/null || true)"
    for home in "$prefix/libexec/openjdk.jdk/Contents/Home" "$prefix/libexec"; do
      if [[ -x "$home/bin/java" ]]; then java_home="$home"; break 2; fi
    done
  done
fi
"$java_home/bin/java" -cp "$ROOT/webapp/WEB-INF/classes:$ROOT/webapp/WEB-INF/lib/*" vsb.Seed "$ROOT/samples"
echo "Database ready."
