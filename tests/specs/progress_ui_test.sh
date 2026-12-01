#!/bin/sh
# The progress bar must follow the real downloads (several in a row for one task) and never go backwards,
# and Java install details must stay hidden unless --verbose or sudo needs a visible password prompt.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
FAILURES=0
fail() { echo "FAIL: $1"; FAILURES=$((FAILURES + 1)); }

TMP="$(mktemp -d "${TMPDIR:-/tmp}/progressui.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

# Three curl --progress-bar downloads one after another, as the quick installer does
printf '#=#=#   \r##O#- #   \r      5.0%%\r     50.0%%\r    100.0%%\n#=#=#\r     10.0%%\r     60.0%%\r    100.0%%\n     20.0%%' > "$TMP/out"

check() {
    name=$1; script=$2; shell=$3
    sed -n '/^download_percent() {/,/^}/p' "$script" > "$TMP/fn.sh"
    [ -s "$TMP/fn.sh" ] || { fail "$name: download_percent not found"; return; }
    got="$(TASK_OUTPUT_FILE="$TMP/out" TASK_DOWNLOADS=3 $shell -c ". '$TMP/fn.sh'; download_percent")"
    [ "$got" = 73 ] && echo "PASS: $name counts finished downloads (got $got of 3)" || fail "$name: expected 73, got '$got'"
    got="$(TASK_OUTPUT_FILE="$TMP/out" TASK_DOWNLOADS=1 $shell -c ". '$TMP/fn.sh'; download_percent")"
    [ "$got" = 99 ] && echo "PASS: $name caps at 99 until the task ends" || fail "$name: expected 99, got '$got'"
    printf 'no progress here' > "$TMP/none"
    if TASK_OUTPUT_FILE="$TMP/none" $shell -c ". '$TMP/fn.sh'; download_percent" >/dev/null 2>&1; then
        fail "$name: no percentage must report no progress"
    else
        echo "PASS: $name reports nothing when there is no percentage"
    fi
}
check install-boxlang.sh "$PROJECT_ROOT/src/install-boxlang.sh" sh
if command -v bash >/dev/null 2>&1; then check install-bvm.sh "$PROJECT_ROOT/src/install-bvm.sh" bash; else echo "SKIP: bash not available"; fi

# Java output is not forced live
if grep -n 'TASK_OUTPUT=live run_task "Installed Java' "$PROJECT_ROOT"/src/install-boxlang.sh "$PROJECT_ROOT"/src/install-bvm.sh; then
    fail "the Java install must not always stream its output"
else
    echo "PASS: Java install output is hidden unless verbose or a password prompt needs it"
fi

[ "$FAILURES" -eq 0 ] || { echo "$FAILURES progress UI assertion(s) failed."; exit 1; }
echo "Progress UI test passed."
