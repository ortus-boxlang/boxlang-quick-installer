#!/bin/sh
# Running bvm with no arguments must show the help. A bare `shift` with nothing left is fatal in POSIX
# shells such as dash, so `bvm` used to stop with "shift: can't shift that many" instead.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
BVM="$PROJECT_ROOT/src/bvm.sh"
FAILURES=0
CHECKED=0
fail() { echo "FAIL: $1"; FAILURES=$((FAILURES + 1)); }

TMP="$(mktemp -d "${TMPDIR:-/tmp}/bvmnoargs.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

run_with() {
    shell_cmd=$1
    command -v "${shell_cmd%% *}" >/dev/null 2>&1 || { echo "SKIP: ${shell_cmd%% *} is not available"; return; }
    CHECKED=$((CHECKED + 1))
    out="$(BVM_HOME="$TMP/home" HOME="$TMP" NO_COLOR=1 $shell_cmd "$BVM" 2>&1)"; rc=$?
    if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -qi 'usage\|commands\|BoxLang Version Manager'; then
        echo "PASS: '$shell_cmd bvm' with no arguments shows the help"
    else
        fail "'$shell_cmd bvm' with no arguments (rc=$rc): $(printf '%s' "$out" | head -2)"
    fi
    out="$(BVM_HOME="$TMP/home" HOME="$TMP" NO_COLOR=1 $shell_cmd "$BVM" --version 2>&1)"; rc=$?
    [ "$rc" -eq 0 ] && echo "PASS: '$shell_cmd bvm --version' still works" || fail "'$shell_cmd bvm --version' failed (rc=$rc)"
}

run_with sh
run_with dash
run_with "busybox sh"
run_with bash

[ "$CHECKED" -gt 0 ] || { echo "FAIL: no shell was available to run bvm"; exit 1; }
[ "$FAILURES" -eq 0 ] || { echo "$FAILURES bvm no-arguments assertion(s) failed."; exit 1; }
echo "BVM no-arguments test passed."
