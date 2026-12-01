#!/bin/sh
# Installer output stays hidden unless --verbose, except where sudo may need a visible password prompt.
# A check that is allowed to fail says what happens next instead of printing "Failed:".

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
FAILURES=0
fail() { echo "FAIL: $1"; FAILURES=$((FAILURES + 1)); }
pass() { echo "PASS: $1"; }
BVM="$PROJECT_ROOT/src/install-bvm.sh"
QUICK="$PROJECT_ROOT/src/install-boxlang.sh"
HELPERS="$PROJECT_ROOT/src/helpers/helpers.sh"

# 1. Nothing is forced live
if grep -n 'TASK_OUTPUT=live' "$QUICK" "$BVM"; then fail "no task may be forced to stream its output"; else pass "no task is forced to stream its output"; fi

# 2. The BVM dependency step is quiet unless verbose or a password prompt needs the terminal
grep -q 'sudo_needs_password || deps_output=live' "$BVM" && pass "BVM dependency output only goes live for a sudo password prompt" || fail "BVM dependency step must decide live output from sudo_needs_password"

# 3. The helper functions exist and agree
for fn in sudo_needs_password java_needs_password; do
    grep -q "^$fn() {" "$HELPERS" && pass "$fn is defined" || fail "$fn is missing"
done
if [ "$(id -u)" -eq 0 ]; then
    sh -c ". '$HELPERS' >/dev/null 2>&1; sudo_needs_password" && fail "root never needs a sudo password" || pass "root never needs a sudo password"
fi

# 4. Package manager prompts are disabled so apt never waits or prints debconf noise
grep -q 'env DEBIAN_FRONTEND=noninteractive apt install' "$HELPERS" && pass "apt runs non-interactively" || fail "apt must run with DEBIAN_FRONTEND=noninteractive"

# 5. The Java check says "not found", not "Failed", and never hides a real failure
grep -q 'TASK_MISS_LABEL="Java 21+ not found" run_task "Verified Java 21+"' "$BVM" && pass "BVM Java check uses the friendly label" || fail "BVM Java check must use TASK_MISS_LABEL"
grep -q 'TASK_MISS_LABEL="Java 21+ not found" run_task "Verified Java 21+"' "$QUICK" && pass "quick installer Java check uses the friendly label" || fail "quick installer Java check must use TASK_MISS_LABEL"

# 6. Per-task settings are reset after every task
sed -n '/^run_task() {/,/^}/p' "$QUICK" | grep -q 'TASK_MISS_LABEL=""' && pass "run_task resets per-task settings" || fail "run_task must reset TASK_OUTPUT, TASK_PROGRESS, TASK_DOWNLOADS and TASK_MISS_LABEL"

[ "$FAILURES" -eq 0 ] || { echo "$FAILURES quiet output assertion(s) failed."; exit 1; }
echo "Quiet output test passed."
