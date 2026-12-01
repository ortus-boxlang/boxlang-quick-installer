#!/bin/sh
# The quick installer keeps everything the shell needs in <install>/scripts/boxlang-init.sh, sourced from a
# single marked stanza in the profile. Uninstall removes the stanza, and removes Java only when we installed it.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
FAILURES=0
fail() { echo "FAIL: $1"; FAILURES=$((FAILURES + 1)); }
pass() { echo "PASS: $1"; }

TMP="$(mktemp -d "${TMPDIR:-/tmp}/initscript.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
HELPERS="$PROJECT_ROOT/src/helpers/helpers.sh"
run() { HOME="$TMP/home" SHELL=/bin/bash sh -c ". '$HELPERS' >/dev/null 2>&1; $1" 2>/dev/null; }
mkdir -p "$TMP/home" "$TMP/install"

# 1. Init script content without Java of ours: install home, BOXLANG_HOME default, PATH, completions
run "write_boxlang_init '$TMP/install' /usr/local/bin"
INIT="$TMP/install/scripts/boxlang-init.sh"
[ -f "$INIT" ] && pass "boxlang-init.sh is written into the install folder" || fail "boxlang-init.sh was not written"
grep -q "BOXLANG_INSTALL_HOME=\"$TMP/install\"" "$INIT" && pass "sets BOXLANG_INSTALL_HOME" || fail "BOXLANG_INSTALL_HOME missing"
grep -q 'BOXLANG_HOME="${BOXLANG_HOME:-$HOME/.boxlang}"' "$INIT" && pass "BOXLANG_HOME defaults to ~/.boxlang per user" || fail "BOXLANG_HOME default missing"
grep -q 'completions/load.sh' "$INIT" && pass "loads the completions" || fail "completions loader missing"
grep -q 'JAVA_HOME' "$INIT" && fail "JAVA_HOME must not be set when we did not install Java" || pass "no JAVA_HOME when we did not install Java"
[ -f "$TMP/install/scripts/boxlang-init.fish" ] && grep -q 'set -gx BOXLANG_INSTALL_HOME' "$TMP/install/scripts/boxlang-init.fish" \
    && pass "fish gets its own init script" || fail "boxlang-init.fish missing or not fish syntax"

# 2. With a Java of ours (marker present) JAVA_HOME is set, and any user's shell gets their own BOXLANG_HOME
mkdir -p "$TMP/home/.local/java/openjdk-21-jre/bin"
: > "$TMP/home/.local/java/openjdk-21-jre/.boxlang-installer"
run "write_boxlang_init '$TMP/install' /usr/local/bin"
grep -q "JAVA_HOME=\"$TMP/home/.local/java/openjdk-21-jre\"" "$INIT" && pass "JAVA_HOME is set when we installed Java" || fail "JAVA_HOME missing for our Java"
got="$(env -i HOME="$TMP/otheruser" PATH=/usr/bin:/bin sh -c ". '$INIT'; echo \"\$BOXLANG_HOME|\$BOXLANG_INSTALL_HOME\"")"
[ "$got" = "$TMP/otheruser/.boxlang|$TMP/install" ] && pass "another user sourcing it gets their own BOXLANG_HOME" || fail "sourced values wrong: $got"

# 3. One stanza, replaced rather than repeated
printf 'export FOO=1\n' > "$TMP/home/.bashrc"
run "ensure_boxlang_profile_stanza '$TMP/install'" >/dev/null
run "ensure_boxlang_profile_stanza '$TMP/install'" >/dev/null
run "ensure_boxlang_profile_stanza '$TMP/other-install'" >/dev/null
count="$(grep -c 'BoxLang shell initialization' "$TMP/home/.bashrc")"
[ "$count" = 1 ] && pass "the profile has one stanza after three runs" || fail "expected 1 stanza, found $count"
grep -q "$TMP/other-install/scripts/boxlang-init.sh" "$TMP/home/.bashrc" && ! grep -q "$TMP/install/scripts" "$TMP/home/.bashrc" \
    && pass "moving the install replaces the stanza" || fail "stanza was not replaced"
grep -q 'export FOO=1' "$TMP/home/.bashrc" && pass "existing profile lines are kept" || fail "existing profile lines were lost"

# 4. Stripping removes only our two lines
run "strip_boxlang_stanza '$TMP/home/.bashrc'"
grep -q 'BoxLang shell initialization\|boxlang-init' "$TMP/home/.bashrc" && fail "stanza was not removed" || pass "strip removes the stanza"
grep -q 'export FOO=1' "$TMP/home/.bashrc" && pass "strip keeps the rest of the profile" || fail "strip removed other lines"

# 5. Java removal: only a Java with our marker, only its own folder
mkdir -p "$TMP/home/.local/java/openjdk-21-jre/bin"
run "remove_installed_java" >/dev/null
[ ! -d "$TMP/home/.local/java/openjdk-21-jre" ] && pass "Java with our marker is removed" || fail "Java with our marker was not removed"
mkdir -p "$TMP/home/.local/java/openjdk-21-jre/bin"
run "remove_installed_java" >/dev/null
[ -d "$TMP/home/.local/java/openjdk-21-jre" ] && pass "Java without our marker is never removed" || fail "Java without a marker was removed"

# 6. Java location and flag wiring
grep -q '/usr/local/java/openjdk-21-jre' "$HELPERS" && pass "system Java lives under /usr/local/java" || fail "system Java location is not /usr/local/java"
grep -q '"--keep-java")' "$PROJECT_ROOT/src/install-boxlang.sh" && pass "--keep-java is a known option" || fail "--keep-java is not handled"

[ "$FAILURES" -eq 0 ] || { echo "$FAILURES init script assertion(s) failed."; exit 1; }
echo "Init script test passed."
