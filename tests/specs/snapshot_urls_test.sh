#!/bin/sh
# A snapshot build must point every installer entry point at /snapshot. A file that hardcodes the
# installer URL but is missing from build.sh's snapshot rewrite downloads the stable build instead.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
URL='downloads.ortussolutions.com/ortussolutions/boxlang-quick-installer'
FAILURES=0
CHECKED=0

for f in "$PROJECT_ROOT"/src/install-*.sh "$PROJECT_ROOT"/src/install-*.ps1; do
    [ -f "$f" ] || continue
    grep -q "$URL" "$f" || continue
    name="$(basename "$f")"
    CHECKED=$((CHECKED + 1))
    if grep -q "install-boxlang.sh install-boxlang.ps1 install-bvm.sh install-bvm.ps1" "$PROJECT_ROOT/build.sh" \
        && grep 'for snapshot_file in' "$PROJECT_ROOT/build.sh" | grep -q "$name"; then
        echo "PASS: build.sh --snapshot rewrites $name"
    else
        echo "FAIL: $name hardcodes the installer URL but build.sh --snapshot does not rewrite it"
        FAILURES=$((FAILURES + 1))
    fi
done

[ "$CHECKED" -gt 0 ] || { echo "FAIL: no installer scripts with the URL were found"; exit 1; }
[ "$FAILURES" -eq 0 ] || { echo "$FAILURES snapshot URL assertion(s) failed."; exit 1; }
echo "Snapshot URL test passed."
