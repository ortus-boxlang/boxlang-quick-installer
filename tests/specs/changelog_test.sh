#!/bin/sh
# The release workflow builds the GitHub release notes from changelog.md. Its parser rejects a changelog
# with the same version heading twice ("multiple release notes for '1.39.0'"), and a release with no
# entries has nothing to publish. Both went unnoticed for eight releases, so they are checked here.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
CHANGELOG="$PROJECT_ROOT/changelog.md"

FAILURES=0
fail() {
    printf 'FAIL: %s\n' "$1"
    FAILURES=$((FAILURES + 1))
}

[ -f "$CHANGELOG" ] || { echo "FAIL: changelog.md not found"; exit 1; }

# 1. Every version heading appears once
duplicates="$(grep -E '^## \[[0-9]+\.[0-9]+\.[0-9]+\]' "$CHANGELOG" | sed 's/^## \[\([0-9.]*\)\].*/\1/' | sort | uniq -d)"
if [ -n "$duplicates" ]; then
    for version in $duplicates; do fail "version $version has more than one heading in changelog.md"; done
else
    echo "PASS: every version heading appears once"
fi

# 2. Every released version from 1.33.0 on has at least one entry. Older versions predate this check.
empty="$(awk '
    function flush() {
        if (version != "" && count == 0) print version
    }
    /^## \[/ {
        flush()
        version = ""; count = 0
        if (match($0, /^## \[[0-9]+\.[0-9]+\.[0-9]+\]/)) {
            version = substr($0, 5, RLENGTH - 5)
            split(version, v, ".")
            if (v[1] < 1 || (v[1] == 1 && v[2] < 33)) version = ""
        }
        next
    }
    /^- / { count++ }
    END { flush() }
' "$CHANGELOG")"
if [ -n "$empty" ]; then
    for version in $empty; do fail "version $version has no entries in changelog.md"; done
else
    echo "PASS: every released version since 1.33.0 has entries"
fi

if [ "$FAILURES" -ne 0 ]; then
    printf '%s changelog problem(s) found.\n' "$FAILURES" >&2
    exit 1
fi
printf 'Changelog test passed.\n'
