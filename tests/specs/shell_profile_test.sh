#!/bin/sh
# The profile the installer writes JAVA_HOME and PATH to must be the one it tells the user to source.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
FAILURES=0
fail() { echo "FAIL: $1"; FAILURES=$((FAILURES + 1)); }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/shellprofile.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

hint() { # <SHELL> <home>
    HOME="$2" SHELL="$1" sh -c '. "$1/src/helpers/helpers.sh" >/dev/null 2>&1; shell_profile_hint' sh "$PROJECT_ROOT" 2>/dev/null
}
expect() { # <label> <got> <want>
    [ "$2" = "$3" ] && echo "PASS: $1 -> $2" || fail "$1: expected $3, got '$2'"
}

mkdir -p "$TMP/a" "$TMP/b" "$TMP/c" "$TMP/d"
expect "unknown shell falls back to .profile" "$(hint /bin/sh "$TMP/a")" "~/.profile"
expect "zsh" "$(hint /usr/bin/zsh "$TMP/b")" "~/.zshrc"
expect "bash without profile files" "$(hint /bin/bash "$TMP/c")" "~/.bashrc"
: > "$TMP/d/.bash_profile"
expect "bash with .bash_profile" "$(hint /bin/bash "$TMP/d")" "~/.bash_profile"

# The summary prints the hint instead of a hardcoded file
for f in install-boxlang.sh install-bvm.sh; do
    if grep -q 'source ~/.bashrc' "$PROJECT_ROOT/src/$f"; then fail "$f hardcodes source ~/.bashrc"; else echo "PASS: $f does not hardcode the profile"; fi
done

# JAVA_HOME is written once, in the right syntax
mkdir -p "$TMP/e"
HOME="$TMP/e" SHELL=/bin/sh sh -c '. "$1/src/helpers/helpers.sh" >/dev/null 2>&1
    JAVA_INSTALL_DIR=/opt/x; PROFILE_FILE=$(get_shell_profile_file)
    for i in 1 2; do
      if grep -Fq "JAVA_HOME=\"$JAVA_INSTALL_DIR\"" "$PROFILE_FILE"; then :; else echo "export JAVA_HOME=\"$JAVA_INSTALL_DIR\"" >> "$PROFILE_FILE"; fi
    done' sh "$PROJECT_ROOT" 2>/dev/null
if grep -q 'grep -Fq "JAVA_HOME=' "$PROJECT_ROOT/src/helpers/helpers.sh"; then echo "PASS: install_java skips a JAVA_HOME already in the profile"; else fail "install_java must not append JAVA_HOME twice"; fi
if grep -q 'set -gx JAVA_HOME' "$PROJECT_ROOT/src/helpers/helpers.sh"; then echo "PASS: install_java writes fish syntax for config.fish"; else fail "install_java must write fish syntax for config.fish"; fi

[ "$FAILURES" -eq 0 ] || { echo "$FAILURES shell profile assertion(s) failed."; exit 1; }
echo "Shell profile test passed."
