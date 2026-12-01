#!/bin/sh
# BusyBox mktemp (Alpine) only accepts a template that ends in XXXXXX. A suffix after the X's, such as
# ".log", fails with "mktemp: Invalid argument", so every mktemp template in the scripts must end with X's.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"

FAILURES=0
CHECKED=0

for script in "$PROJECT_ROOT"/src/*.sh "$PROJECT_ROOT"/src/helpers/*.sh; do
    [ -f "$script" ] || continue
    name="${script#"$PROJECT_ROOT"/}"
    lines="$(grep -n 'mktemp.*XXXXXX' "$script" || true)"
    [ -n "$lines" ] || continue
    CHECKED=$((CHECKED + 1))
    # A template is bad when anything other than the closing quote or end of word follows the X's
    bad="$(printf '%s\n' "$lines" | grep -E 'XXXXXX[^"'"'"' )]' || true)"
    if [ -n "$bad" ]; then
        printf '%s\n' "$bad" | while IFS= read -r line; do
            echo "FAIL: $name:$line"
        done
        FAILURES=$((FAILURES + 1))
    else
        echo "PASS: $name mktemp templates end in XXXXXX"
    fi
done

# Prove the rule against the real BusyBox when it is available
if command -v busybox >/dev/null 2>&1 && busybox mktemp -u /tmp/probe.XXXXXX >/dev/null 2>&1; then
    if busybox mktemp -u /tmp/probe.XXXXXX.log >/dev/null 2>&1; then
        echo "NOTE: this BusyBox accepts a suffix, the rule is stricter than it needs to be here"
    else
        echo "PASS: BusyBox rejects a suffix after the X's, so the rule is needed"
    fi
else
    echo "SKIP: BusyBox is not available, only the template check ran"
fi

if [ "$CHECKED" -eq 0 ]; then
    echo "FAIL: no mktemp templates were found, the check is not looking in the right place"
    exit 1
fi
if [ "$FAILURES" -ne 0 ]; then
    printf '%s script(s) use a mktemp template that BusyBox rejects.\n' "$FAILURES" >&2
    exit 1
fi
printf 'mktemp portability test passed (%s scripts checked).\n' "$CHECKED"
