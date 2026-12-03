#!/data/data/com.termux/files/usr/bin/bash
#
#   zipalign · termux
#
#   bash install.sh              install everything (default)
#   bash install.sh --repo-only  only add the repository
#
#   The Release file is checked against a SHA-256 baked into this script, so a
#   modified or half-uploaded repository is refused instead of installed.
#
set -eu

PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
REPO_URL="https://krishn-203.github.io/zipalign/zipalign"
FALLBACK_URL="https://krishn-203.github.io/zipalign/docs/zipalign"
RELEASE_SHA256="684bc4936b14cbf00b05c770afc0c7c812c877a8583b127adab5a0b9c702998b"
SUITE="termux"
COMPONENT="zipalign"
ARCH_LIST="aarch64 arm i686 x86_64"
LIST="$PREFIX/etc/apt/sources.list.d/zipalign.list"

# ---- colours -------------------------------------------------------------
if [ -t 1 ] && [ "${TERM:-dumb}" != "dumb" ]; then
    TTY=1
    G=$'\033[38;5;46m'    # green
    B=$'\033[1;38;5;46m'  # bold green
    D=$'\033[38;5;28m'    # dim green
    R=$'\033[38;5;203m'   # red
    X=$'\033[0m'
else
    TTY=0; G=; B=; D=; R=; X=
fi
SPIN='|/-\'
LOG="${TMPDIR:-/tmp}/zipalign-install.log"

die() { printf '\n  %sx%s %s\n\n' "$R" "$X" "$*" >&2; exit 1; }

# ---- banner --------------------------------------------------------------
banner() {
    if [ "$TTY" != 1 ]; then
        printf '\n  zipalign · termux\n\n'
        return 0
    fi

    local rows=(
        "█████ █████ ████   ███  █     █████  ████ █   █"
        "   ██   █   █  █  █   █ █       █   █     ██  █"
        "  ██    █   ████  █████ █       █   █  ██ █ █ █"
        " ██     █   █     █   █ █       █   █   █ █  ██"
        "█████ █████ █     █   █ █████ █████  ███  █   █"

    INSTAGRAM: _.krishn._09 ❇️
    TELEGRAM: nullkrishn ✅
    WEBSITE: https://xstool.vercel.app
    )

    printf '\n'
    local row
    for row in "${rows[@]}"; do
        printf '  %s%s%s\n' "$B" "$row" "$X"
        sleep 0.055
    done

    printf '  %stermux · android apk alignment · v1.0.0%s\n\n' "$D" "$X"
}

# one animated line per step; on failure print only the apt error lines
spin() {
    local msg="$1" rc=0 i=0 pid
    shift

    if [ "$TTY" != 1 ]; then
        printf '  .. %s\n' "$msg"
        "$@" </dev/null >"$LOG" 2>&1 || rc=$?
        [ "$rc" -eq 0 ] || grep -E '^(E|Err):' "$LOG" | head -3 | sed 's/^/     /' >&2
        return "$rc"
    fi

    "$@" </dev/null >"$LOG" 2>&1 &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
        printf '\r  %s%s%s %s…\033[K' "$G" "${SPIN:i%4:1}" "$X" "$msg"
        i=$((i + 1))
        sleep 0.09
    done
    wait "$pid" || rc=$?

    if [ "$rc" -eq 0 ]; then
        printf '\r  %s✓%s %s\033[K\n' "$G" "$X" "$msg"
    else
        printf '\r  %sx%s %s\033[K\n' "$R" "$X" "$msg"
        grep -E '^(E|Err):' "$LOG" | head -3 | sed 's/^/     /' >&2
    fi
    return "$rc"
}

banner

# ---- checks --------------------------------------------------------------
[ -d "$PREFIX" ] || die "PREFIX ($PREFIX) not found - run this inside Termux."
command -v apt-get >/dev/null 2>&1 || die "apt-get not found - this script only runs inside Termux."
command -v sha256sum >/dev/null 2>&1 || die "sha256sum not found - pkg install coreutils"

ARCH="$(dpkg --print-architecture 2>/dev/null || echo unknown)"
case " $ARCH_LIST " in
    *" $ARCH "*) ;;
    *) die "unsupported architecture '$ARCH' (this repo carries: $ARCH_LIST)" ;;
esac

# ---- find the repository and check it is the one we built -----------------
BASE=""
for candidate in "$REPO_URL" "$FALLBACK_URL"; do
    if curl -fsS --max-time 20 "$candidate/dists/$SUITE/Release" -o "$LOG" 2>/dev/null; then
        BASE="$candidate"
        break
    fi
done
[ -n "$BASE" ] || die "repository not reachable.
     tried: $REPO_URL
     open $REPO_URL/dists/$SUITE/Release in a browser to see what is there"

GOT="$(sha256sum "$LOG" | cut -d' ' -f1)"
if [ "$GOT" != "$RELEASE_SHA256" ]; then
    die "integrity check failed - the repository files do not match this installer.

     expected: $RELEASE_SHA256
     received: $GOT

     Someone changed the published files, or a deploy is half finished.
     Nothing was installed."
fi

KEYRING=

# ---- add the repository --------------------------------------------------
mkdir -p "$PREFIX/etc/apt/sources.list.d"
OPTS="[trusted=yes]"
if [ -n "$OPTS" ]; then
    echo "deb $OPTS $BASE $SUITE $COMPONENT" > "$LIST"
else
    echo "deb $BASE $SUITE $COMPONENT" > "$LIST"
fi

spin "updating package lists" apt-get update \
    || die "apt-get update failed. Check $BASE/dists/$SUITE/Release in a browser."

if [ "${1:-}" = "--repo-only" ]; then
    printf '\n  %sdone%s — now run: pkg install zipalign\n\n' "$G" "$X"
    exit 0
fi

spin "installing zipalign" apt-get install -y zipalign \
    || die "install failed. Try: pkg install zipalign"

printf '\n'
if command -v zipalign >/dev/null 2>&1; then
    printf '  %s✓ zipalign ready%s\n' "$B" "$X"
    printf '  %s\n\n' "$(command -v zipalign)"
    printf '  %stry:%s  zipalign -c -v 4 your-app.apk\n\n' "$D" "$X"
else
    printf '  %s✓ installed%s — reopen Termux, then run: zipalign\n\n' "$B" "$X"
fi
