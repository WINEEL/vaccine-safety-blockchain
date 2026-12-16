#!/usr/bin/env bash
# Builds the app and runs it on Tomcat 11 at http://localhost:8080/vaccine-safety/
#
# Usage:  scripts/run.sh          build and run in the foreground (Ctrl+C to stop)
#         scripts/run.sh start    build and start in the background
#         scripts/run.sh stop     stop the background server
#         scripts/run.sh build    only download the driver and compile
#
# Uses a private Tomcat instance in ./.tomcat, so your Tomcat installation is not modified.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CMD="${1:-run}"
APP="vaccine-safety"
CONNECTOR_VERSION="26.10.0"
CONNECTOR_JAR="mysql-connector-j-$CONNECTOR_VERSION.jar"
CONNECTOR_URL="https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/$CONNECTOR_VERSION/$CONNECTOR_JAR"

# ---- locate Java 21+ and Tomcat 11 (Homebrew defaults, or set JAVA_HOME / CATALINA_HOME) ----
if [[ -z "${JAVA_HOME:-}" ]] && command -v brew >/dev/null; then
  for jdk in openjdk@25 openjdk@21 openjdk; do
    prefix="$(brew --prefix "$jdk" 2>/dev/null || true)"
    for home in "$prefix/libexec/openjdk.jdk/Contents/Home" "$prefix/libexec"; do
      if [[ -x "$home/bin/javac" ]]; then JAVA_HOME="$home"; break 2; fi
    done
  done
fi
if [[ -z "${CATALINA_HOME:-}" ]] && command -v brew >/dev/null; then
  CATALINA_HOME="$(brew --prefix tomcat 2>/dev/null)/libexec"
fi
[[ -x "${JAVA_HOME:-}/bin/javac" ]] || { echo "Java 21+ not found. Set JAVA_HOME (see README)." >&2; exit 1; }
[[ -f "${CATALINA_HOME:-}/lib/servlet-api.jar" ]] || { echo "Tomcat 11 not found. Set CATALINA_HOME (see README)." >&2; exit 1; }
export JAVA_HOME CATALINA_HOME
export CATALINA_BASE="$ROOT/.tomcat"

build() {
  local lib="$ROOT/webapp/WEB-INF/lib"
  mkdir -p "$lib"
  if [[ ! -f "$lib/$CONNECTOR_JAR" ]]; then
    echo "Downloading MySQL Connector/J $CONNECTOR_VERSION ..."
    curl -fsSL -o "$lib/$CONNECTOR_JAR.part" "$CONNECTOR_URL"
    expected="$(curl -fsSL "$CONNECTOR_URL.sha1" | cut -c1-40)"
    actual="$(shasum -a 1 "$lib/$CONNECTOR_JAR.part" | cut -c1-40)"
    [[ "$expected" == "$actual" ]] || { echo "Checksum mismatch for $CONNECTOR_JAR" >&2; rm -f "$lib/$CONNECTOR_JAR.part"; exit 1; }
    mv "$lib/$CONNECTOR_JAR.part" "$lib/$CONNECTOR_JAR"
  fi
  echo "Compiling Java sources ..."
  rm -rf "$ROOT/webapp/WEB-INF/classes"
  "$JAVA_HOME/bin/javac" --release 21 -encoding UTF-8 -Xlint:all -Werror \
    -cp "$CATALINA_HOME/lib/servlet-api.jar" -d "$ROOT/webapp/WEB-INF/classes" "$ROOT"/src/vsb/*.java
}

prepare_tomcat() {
  mkdir -p "$CATALINA_BASE"/{conf/Catalina/localhost,logs,temp,webapps,work}
  if [[ ! -f "$CATALINA_BASE/conf/server.xml" ]]; then
    cp -RL "$CATALINA_HOME/conf/." "$CATALINA_BASE/conf/"
  fi
  local docbase="${ROOT//&/&amp;}"
  cat > "$CATALINA_BASE/conf/Catalina/localhost/$APP.xml" <<EOF
<Context docBase="$docbase/webapp" reloadable="true" />
EOF
}

case "$CMD" in
  build) build ;;
  run)   build; prepare_tomcat; echo "Open http://localhost:8080/$APP/"; exec "$CATALINA_HOME/bin/catalina.sh" run ;;
  start) build; prepare_tomcat; "$CATALINA_HOME/bin/catalina.sh" start; echo "Open http://localhost:8080/$APP/" ;;
  stop)  "$CATALINA_HOME/bin/catalina.sh" stop ;;
  *)     echo "Usage: $0 [run|start|stop|build]" >&2; exit 1 ;;
esac
