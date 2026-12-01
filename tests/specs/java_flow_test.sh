#!/bin/sh
# Java is a requirement of the Recommended install, so it must install without asking, and the PATH
# set by the install must survive run_task's subshell. EUID does not exist in dash/BusyBox sh.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
FAILURES=0
fail() { echo "FAIL: $1"; FAILURES=$((FAILURES + 1)); }

# 1. No $EUID in the POSIX sh scripts
if grep -n '\$EUID\|\${EUID' "$PROJECT_ROOT"/src/install-boxlang.sh "$PROJECT_ROOT"/src/helpers/*.sh; then
    fail "POSIX sh scripts must use \$(id -u), not \$EUID"
else
    echo "PASS: no EUID in POSIX sh scripts"
fi

# 2. Default mode installs Java without a prompt
if grep -q '^JAVA_INSTALL_MODE="automatic"' "$PROJECT_ROOT/src/install-boxlang.sh"; then
    echo "PASS: Java installs automatically by default"
else
    fail "JAVA_INSTALL_MODE must default to automatic"
fi

# 3. use_installed_java puts a fake JRE on PATH in the calling shell
TMP="$(mktemp -d "${TMPDIR:-/tmp}/javaflow.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/jre/bin"
printf '#!/bin/sh\nexit 0\n' > "$TMP/jre/bin/java"
chmod +x "$TMP/jre/bin/java"
result="$(sh -c '
    . "$1/src/helpers/helpers.sh" >/dev/null 2>&1
    FAKE_JRE="$2"
    java_install_dir() { printf "%s\n" "$FAKE_JRE"; }
    use_installed_java || exit 1
    [ "$JAVA_HOME" = "$2" ] && command -v java' sh "$PROJECT_ROOT" "$TMP/jre" 2>/dev/null)"
if [ "$result" = "$TMP/jre/bin/java" ]; then
    echo "PASS: use_installed_java exposes the installed Java"
else
    fail "use_installed_java did not put the installed Java on PATH (got: $result)"
fi

# 4. It refuses when nothing is installed there
if sh -c '. "$1/src/helpers/helpers.sh" >/dev/null 2>&1; java_install_dir() { echo /nonexistent; }; use_installed_java' sh "$PROJECT_ROOT" 2>/dev/null; then
    fail "use_installed_java must fail when Java is missing"
else
    echo "PASS: use_installed_java fails when Java is missing"
fi

if [ "$FAILURES" -gt 0 ]; then echo "$FAILURES Java flow assertion(s) failed."; exit 1; fi
echo "Java flow test passed."
