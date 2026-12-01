#!/bin/sh
# install-bvm.sh is normally run as `curl ... | bash`, so bash reads it from a pipe. There is no script file
# then, BASH_SOURCE is unset, and the script runs with `set -u`. It used to stop with
# "BASH_SOURCE[0]: unbound variable" before doing anything.

if ! command -v bash >/dev/null 2>&1; then
    echo "SKIP: bash is not available, the BVM installer is not tested on this platform"
    exit 0
fi

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
INSTALLER="$PROJECT_ROOT/src/install-bvm.sh"

SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT
mkdir -p "$SANDBOX/home" "$SANDBOX/bvm/scripts" "$SANDBOX/stubs"
# Helpers come from an installed BVM, so the test needs no network
cp "$PROJECT_ROOT/src/helpers/helpers.sh" "$SANDBOX/bvm/scripts/helpers.sh"
# The installer installs missing curl, unzip and jq with sudo and the network. Stub any that are missing.
for tool in curl unzip jq; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        printf '#!/bin/sh\nexit 0\n' > "$SANDBOX/stubs/$tool"
        chmod +x "$SANDBOX/stubs/$tool"
    fi
done

FAILURES=0
fail() {
    printf 'FAIL: %s\n' "$1"
    FAILURES=$((FAILURES + 1))
}
assert_contains() {
    case "$2" in
        *"$1"*) : ;;
        *) fail "$3 (expected: $1)" ;;
    esac
}
assert_not_contains() {
    case "$2" in
        *"$1"*) fail "$3 (unexpected: $1)" ;;
        *) : ;;
    esac
}

run_piped() {
    cat "$INSTALLER" | NO_COLOR=1 HOME="$SANDBOX/home" BVM_HOME="$SANDBOX/bvm" PATH="$SANDBOX/stubs:$PATH" bash -s -- "$@" 2>&1
}

# The script starts when it is piped
OUTPUT="$(run_piped --help)"
assert_not_contains 'unbound variable' "$OUTPUT" 'piping the installer does not hit an unbound variable'
assert_contains 'Usage: install-bvm.sh' "$OUTPUT" 'piping the installer reaches its help'

# --local installs from a checkout, so a piped script has nothing to copy from and must say so instead of
# copying from the root directory
OUTPUT="$(run_piped --non-interactive --local --without-java --without-runtime --bvm-home "$SANDBOX/bvm-local")"
assert_contains 'installs from a checkout' "$OUTPUT" 'a piped --local install explains why it cannot run'
[ ! -d "$SANDBOX/bvm-local/scripts/etc" ] || fail 'a piped --local install must not copy from the root directory'

# Running the file still works
OUTPUT="$(NO_COLOR=1 HOME="$SANDBOX/home2" PATH="$SANDBOX/stubs:$PATH" bash "$INSTALLER" --non-interactive --local --without-java --without-runtime --bvm-home "$SANDBOX/bvm-file" 2>&1)"
assert_contains 'Ready to explore' "$OUTPUT" 'running the script file still installs BVM'

if [ "$FAILURES" -ne 0 ]; then
    printf '%s BVM pipe assertion(s) failed.\n' "$FAILURES" >&2
    exit 1
fi
printf 'BVM installer pipe test passed.\n'
