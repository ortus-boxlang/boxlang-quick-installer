#!/bin/sh
# Installer PowerShell scripts that contain non-ASCII characters must start with a UTF-8 BOM.
# Windows PowerShell 5.1 reads a script without one as ANSI, which turns characters such as the
# check mark into smart quotes and breaks parsing.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"

FAILURES=0
CHECKED=0

for script in "$PROJECT_ROOT"/src/*.ps1 "$PROJECT_ROOT"/src/helpers/*.ps1; do
    [ -f "$script" ] || continue
    name="${script#"$PROJECT_ROOT"/}"
    if LC_ALL=C grep -q '[^[:print:][:space:]]' "$script"; then
        CHECKED=$((CHECKED + 1))
        prefix="$(head -c 3 "$script" | od -An -tx1 | tr -d ' \n')"
        if [ "$prefix" = "efbbbf" ]; then
            echo "PASS: $name has a UTF-8 BOM"
        else
            echo "FAIL: $name has non-ASCII characters but no UTF-8 BOM"
            FAILURES=$((FAILURES + 1))
        fi
    fi
done

if [ "$CHECKED" -eq 0 ]; then
    echo "FAIL: no PowerShell scripts with non-ASCII characters were found, the check is not looking in the right place"
    exit 1
fi
if [ "$FAILURES" -ne 0 ]; then
    printf '%s PowerShell script(s) are missing the UTF-8 BOM.\n' "$FAILURES" >&2
    exit 1
fi
printf 'PowerShell script encoding test passed (%s checked).\n' "$CHECKED"
