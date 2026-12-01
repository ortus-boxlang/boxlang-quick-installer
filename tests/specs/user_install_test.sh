#!/bin/sh
# Non-root users without sudo must still get Java (per-user install), the helpers download must not use a
# fixed /tmp path, and sudo runs must not leave the invoking user's files owned by root.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
FAILURES=0
fail() { echo "FAIL: $1"; FAILURES=$((FAILURES + 1)); }

# 1. The helpers download uses a private directory, not a fixed shared path
if grep -n 'helpers_file="${TEMP_DIR}/helpers.sh"' "$PROJECT_ROOT/src/install-boxlang.sh"; then
    fail "helpers.sh must be downloaded into a mktemp directory, not a fixed path"
else
    echo "PASS: helpers.sh is downloaded to a private temp directory"
fi

# 2. Without root or sudo, Java goes under HOME
dir="$(sh -c '
    . "$1/src/helpers/helpers.sh" >/dev/null 2>&1
    can_install_system_wide() { return 1; }
    HOME=/home/someone java_install_dir' sh "$PROJECT_ROOT" 2>/dev/null)"
if [ "$dir" = "/home/someone/.local/java/openjdk-21-jre" ]; then
    echo "PASS: no root and no sudo installs Java under HOME"
else
    fail "expected a per-user Java directory, got: $dir"
fi

# 3. With system access, Java goes to the system location
dir="$(sh -c '
    . "$1/src/helpers/helpers.sh" >/dev/null 2>&1
    can_install_system_wide() { return 0; }
    java_install_dir' sh "$PROJECT_ROOT" 2>/dev/null)"
case "$dir" in
    /usr/local/java/openjdk-21-jre|/Library/Java/JavaVirtualMachines/openjdk-21-jre) echo "PASS: system access installs Java system-wide" ;;
    *) fail "expected a system Java directory, got: $dir" ;;
esac

# 4. A per-user Java is found by the version check
if grep -q '\.local/java/openjdk-21-jre/bin/java' "$PROJECT_ROOT/src/helpers/helpers.sh"; then
    echo "PASS: check_java_version looks in the per-user Java location"
else
    fail "check_java_version must look in ~/.local/java"
fi

# 5. restore_user_ownership does nothing when not root, and never touches paths outside the user's home
if [ "$(id -u)" -ne 0 ]; then
    sh -c '. "$1/src/helpers/helpers.sh" >/dev/null 2>&1; restore_user_ownership /etc' sh "$PROJECT_ROOT" \
        && echo "PASS: restore_user_ownership is a no-op for non-root" || fail "restore_user_ownership failed as non-root"
else
    tmp="$(mktemp -d "${TMPDIR:-/tmp}/ownership.XXXXXX")"
    trap 'rm -rf "$tmp"' EXIT
    mkdir "$tmp/home" "$tmp/outside"
    # SUDO_USER=nobody but HOME elsewhere: must not chown anything
    HOME="$tmp/home" SUDO_USER=nobody sh -c '. "$1/src/helpers/helpers.sh" >/dev/null 2>&1; restore_user_ownership "$2/outside"' sh "$PROJECT_ROOT" "$tmp"
    owner="$(ls -ld "$tmp/outside" | awk '{print $3}')"
    if [ "$owner" = root ]; then echo "PASS: restore_user_ownership ignores paths outside the user's home"
    else fail "restore_user_ownership changed ownership outside the user's home"; fi
fi

if [ "$FAILURES" -gt 0 ]; then echo "$FAILURES user install assertion(s) failed."; exit 1; fi
echo "User install test passed."
