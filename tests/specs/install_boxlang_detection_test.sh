#!/bin/sh
# Existing-install detection test for install-boxlang.sh.
# An existing BoxLang must be found wherever it lives, so --keep-existing leaves it alone and a reinstall
# is announced instead of silently replacing it. Uses local artifacts and a disposable HOME.

set -eu

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
INSTALLER="$PROJECT_ROOT/src/install-boxlang.sh"

SANDBOX="$(mktemp -d)"
mkdir -p "$SANDBOX/runtime/bin" "$SANDBOX/mock-bin"
trap 'rm -rf "$SANDBOX"' EXIT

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

# Artifacts for a fresh install, so a run that does not stop at the existing install can finish
printf '#!/bin/sh\nif [ "$1" = "--version" ]; then echo "BoxLang new"; fi\n' > "$SANDBOX/runtime/bin/boxlang"
printf '#!/bin/sh\nexit 0\n' > "$SANDBOX/runtime/bin/boxlang-miniserver"
chmod +x "$SANDBOX/runtime/bin/"*
(cd "$SANDBOX/runtime" && zip -qr "$SANDBOX/new.zip" .)
printf '#!/bin/sh\nexit 99\n' > "$SANDBOX/mock-bin/curl"
chmod +x "$SANDBOX/mock-bin/curl"

# An executable that reports a version, at the given path
make_boxlang() {
    mkdir -p "$(dirname "$1")"
    printf '#!/bin/sh\nif [ "$1" = "--version" ]; then echo "BoxLang 1.0.0-existing"; fi\n' > "$1"
    chmod +x "$1"
}

# run_case <name> <home> <extra PATH entry or empty> <BOXLANG_INSTALL_HOME or empty> [expected location]
run_case() {
    name="$1"; home_dir="$2"; extra_path="$3"; install_home="$4"
    mkdir -p "$home_dir"
    if [ -n "$install_home" ]; then export BOXLANG_INSTALL_HOME="$install_home"; else unset BOXLANG_INSTALL_HOME; fi
    env -u BOXLANG_HOME \
        HOME="$home_dir" SHELL=/bin/bash TERM=xterm-256color \
        PATH="$SANDBOX/mock-bin:${extra_path:+$extra_path:}/usr/bin:/bin" \
        sh "$INSTALLER" new --non-interactive --keep-existing \
            --without-commandbox --without-jre \
            --boxlang-path "$SANDBOX/new.zip" \
            --miniserver-path "$SANDBOX/new.zip" \
            --installer-scripts-path "$PROJECT_ROOT/src" > "$SANDBOX/$name.log" 2>&1 || true
    unset BOXLANG_INSTALL_HOME
    OUTPUT="$(cat "$SANDBOX/$name.log")"
    assert_contains 'Existing BoxLang 1.0.0' "$OUTPUT" "$name: the existing install is detected"
    assert_not_contains 'Ready to explore' "$OUTPUT" "$name: --keep-existing does not reinstall"
    if [ -n "${5:-}" ]; then assert_contains "detected at [$5]" "$OUTPUT" "$name: the message names where it was found"; fi
}

# The user bin directory, which is where a non-root install lands
make_boxlang "$SANDBOX/home-user-bin/.local/bin/boxlang"
run_case user-bin "$SANDBOX/home-user-bin" "" "" "$SANDBOX/home-user-bin/.local/bin/boxlang"

# The user install directory
make_boxlang "$SANDBOX/home-user-home/.local/boxlang/bin/boxlang"
run_case user-home "$SANDBOX/home-user-home" "" ""

# Only on the PATH, which is how a BVM install at ~/.bvm/current/bin is found
make_boxlang "$SANDBOX/path-dir/boxlang"
run_case on-path "$SANDBOX/home-on-path" "$SANDBOX/path-dir" "" "$SANDBOX/path-dir/boxlang"

# Only under BOXLANG_INSTALL_HOME
make_boxlang "$SANDBOX/custom-home/bin/boxlang"
run_case install-home-var "$SANDBOX/home-install-var" "" "$SANDBOX/custom-home" "$SANDBOX/custom-home/bin/boxlang"

# A home directory with a space in it must not split the candidate
make_boxlang "$SANDBOX/home with space/.local/bin/boxlang"
run_case home-with-space "$SANDBOX/home with space" "" ""

# Nothing installed anywhere: no existing install is reported, and the install goes ahead.
# The system locations are searched too, so this case only means something on a machine that has no
# BoxLang there. It also installs, so it is skipped rather than touching a real system install.
if [ -e /usr/local/bin/boxlang ] || [ -e /usr/local/boxlang/bin/boxlang ]; then
    echo "SKIP: empty case, a BoxLang is already installed in /usr/local on this machine"
else
    mkdir -p "$SANDBOX/home-empty"
    env -u BOXLANG_HOME -u BOXLANG_INSTALL_HOME \
        HOME="$SANDBOX/home-empty" SHELL=/bin/bash TERM=xterm-256color \
        PATH="$SANDBOX/mock-bin:/usr/bin:/bin" \
        sh "$INSTALLER" new --non-interactive \
            --without-commandbox --without-jre \
            --boxlang-path "$SANDBOX/new.zip" \
            --miniserver-path "$SANDBOX/new.zip" \
            --installer-scripts-path "$PROJECT_ROOT/src" > "$SANDBOX/empty.log" 2>&1 || true
    EMPTY="$(cat "$SANDBOX/empty.log")"
    assert_not_contains 'Existing BoxLang' "$EMPTY" 'empty: nothing is reported as already installed'
fi

# The PowerShell installer must detect an existing install even when --keep-existing is given,
# because the handler that turns the flag into a clean exit lives behind that detection
PS_INSTALLER="$(cat "$PROJECT_ROOT/src/install-boxlang.ps1")"
assert_not_contains 'if (-not $KEEP_EXISTING)' "$PS_INSTALLER" 'PowerShell detection is not skipped by --keep-existing'

if [ "$FAILURES" -ne 0 ]; then
    printf '%s existing-install detection assertion(s) failed.\n' "$FAILURES" >&2
    exit 1
fi
printf 'BoxLang existing-install detection test passed.\n'
