#!/bin/sh
# 1. install-bvm.sh must not download its helpers to a fixed shared path: a file left there by another user
#    ("curl: (23) Failure writing output") broke the install for everyone else.
# 2. An account that cannot use sudo must not be offered a sudo password prompt for Java. It installs Java in
#    its home folder instead.

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$TEST_DIR")")"
HELPERS="$PROJECT_ROOT/src/helpers/helpers.sh"
FAILURES=0
fail() { echo "FAIL: $1"; FAILURES=$((FAILURES + 1)); }
pass() { echo "PASS: $1"; }

TMP="$(mktemp -d "${TMPDIR:-/tmp}/tmpsudo.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

# ---- 1. private helpers directory in install-bvm.sh
if command -v bash >/dev/null 2>&1; then
    mkdir -p "$TMP/home" "$TMP/bvm" "$TMP/stubs" "$TMP/tmp"
    # Something already sits at the old fixed path. A directory blocks the download for every user, root included.
    mkdir "$TMP/tmp/bvm-helpers.sh"
    # A curl that writes a tiny helpers file wherever -o points
    cat > "$TMP/stubs/curl" <<'STUB'
#!/bin/sh
while [ $# -gt 0 ]; do
    if [ "$1" = "-o" ]; then out="$2"; shift; fi
    shift
done
printf 'echo HELPERS_LOADED\nexit 0\n' > "$out"
STUB
    chmod +x "$TMP/stubs/curl"
    OUTPUT="$(cat "$PROJECT_ROOT/src/install-bvm.sh" | NO_COLOR=1 HOME="$TMP/home" BVM_HOME="$TMP/bvm" TMPDIR="$TMP/tmp" PATH="$TMP/stubs:$PATH" bash -s -- --help 2>&1)"
    case "$OUTPUT" in
        *HELPERS_LOADED*) pass "install-bvm.sh downloads its helpers even when the old fixed path is taken" ;;
        *) fail "install-bvm.sh could not download its helpers with the old path blocked: $(printf '%s' "$OUTPUT" | head -2)" ;;
    esac
else
    echo "SKIP: bash is not available"
fi
if grep -n 'helpers_file="${TMPDIR:-/tmp}/bvm-helpers.sh"' "$PROJECT_ROOT/src/install-bvm.sh"; then fail "fixed helpers path is still used"; else pass "no fixed helpers path in install-bvm.sh"; fi
grep -q 'rm -rf "$helpers_dir"' "$PROJECT_ROOT/src/install-bvm.sh" && pass "the private helpers directory is removed after use" || fail "the helpers directory is never removed"

# ---- 2. sudo prompts only for accounts that can use sudo
in_group() { # <groups>
    sh -c ". '$HELPERS' >/dev/null 2>&1; id() { echo \"\$FAKE_GROUPS\"; }; in_sudo_group" sh 2>/dev/null
}
FAKE_GROUPS="dev users" in_group && fail "a plain account is not in a sudo group" || pass "a plain account is not in a sudo group"
export FAKE_GROUPS="dev users sudo"; in_group && pass "the sudo group counts" || fail "sudo group not recognised"
export FAKE_GROUPS="dev wheel"; in_group && pass "the wheel group counts" || fail "wheel group not recognised"
export FAKE_GROUPS="dev admin staff"; in_group && pass "the admin group counts" || fail "admin group not recognised"

# A non-root account without sudo rights never gets a system-wide install, terminal or not
sh -c ". '$HELPERS' >/dev/null 2>&1
    id() { case \"\$1\" in -u) echo 1000 ;; *) echo 'dev users' ;; esac; }
    command_exists() { return 0; }
    sudo() { return 1; }
    can_install_system_wide" sh 2>/dev/null && fail "an account without sudo rights must not be offered a system install" \
    || pass "an account without sudo rights installs Java in its home folder"

# A failed system install falls back to the home folder
grep -q 'installing Java in your home folder instead' "$HELPERS" && pass "install_java falls back to the home folder when the system folder cannot be created" \
    || fail "install_java must fall back to the home folder"

[ "$FAILURES" -eq 0 ] || { echo "$FAILURES assertion(s) failed."; exit 1; }
echo "Temp path and sudo test passed."
