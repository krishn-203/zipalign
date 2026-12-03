#!/usr/bin/env bash
#
# Set up GPG signing for this repository.
#
# Everything runs on THIS machine. The private key is created in (or imported
# into) your own GnuPG home - normally $HOME/.gnupg - and never leaves it. The
# repository only ever receives the public half, inside the published directory.
#
# Usage:
#   bash keys/setup-signing.sh --new "Your Name <you@example.com>"
#   bash keys/setup-signing.sh --import /path/to/private-key.asc
#   bash keys/setup-signing.sh --key <fingerprint>
#   bash keys/setup-signing.sh --status
#
# Options:
#   --no-passphrase   generate the new key without a passphrase (convenient,
#                     less safe - only for a throwaway signing key)
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOP="$(cd "$ROOT/.." && pwd)"
# shellcheck source=../config.sh
. "$ROOT/config.sh"

MODE=""
IDENTITY=""
IMPORT_FILE=""
KEY_ID=""
NO_PASSPHRASE=0

while [ $# -gt 0 ]; do
    case "$1" in
        --new)           MODE="new";    IDENTITY="${2:-}"; shift 2 ;;
        --import)        MODE="import"; IMPORT_FILE="${2:-}"; shift 2 ;;
        --key)           MODE="key";    KEY_ID="${2:-}"; shift 2 ;;
        --status)        MODE="status"; shift ;;
        --no-passphrase) NO_PASSPHRASE=1; shift ;;
        -h|--help)       sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "error: unknown option $1" >&2; exit 2 ;;
    esac
done

say()  { printf '\033[38;5;46m  >>\033[0m %s\n' "$*"; }
warn() { printf '\033[38;5;28m  !!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;38;5;46m  ERROR\033[0m %s\n' "$*" >&2; exit 1; }

command -v gpg >/dev/null 2>&1 \
    || die "gpg not found. In Termux: pkg install gnupg   (Debian/Ubuntu: apt install gnupg)"

: "${GNUPGHOME:=$HOME/.gnupg}"
export GNUPGHOME
mkdir -p "$GNUPGHOME"
chmod 700 "$GNUPGHOME"

first_secret_fingerprint() {
    gpg --batch --list-secret-keys --with-colons 2>/dev/null \
        | awk -F: '/^fpr/ {print $10; exit}'
}

case "$MODE" in
    status)
        say "GnuPG home: $GNUPGHOME"
        fpr="$(first_secret_fingerprint || true)"
        if [ -z "$fpr" ]; then
            warn "no secret key here yet"
            say "create one:  bash keys/setup-signing.sh --new \"Your Name <you@example.com>\""
        else
            say "signing key: $fpr"
            gpg --list-secret-keys --keyid-format=long 2>/dev/null | sed 's/^/     /'
        fi
        if [ -f "$ROOT/dists/$REPO_SUITE/InRelease" ]; then
            if gpg --verify "$ROOT/dists/$REPO_SUITE/InRelease" >/dev/null 2>&1; then
                say "published repository: signed and verifiable"
            else
                warn "published repository has an InRelease that does not verify with this keyring"
            fi
        else
            say "published repository: unsigned"
        fi
        exit 0
        ;;
    new)
        [ -n "$IDENTITY" ] || die "--new needs an identity, e.g. --new \"Krishn <you@example.com>\""
        say "creating a new RSA-3072 signing key for: $IDENTITY"
        if [ "$NO_PASSPHRASE" = 1 ]; then
            warn "generating WITHOUT a passphrase - anyone who copies the key can sign as you"
            gpg --batch --pinentry-mode loopback --passphrase '' \
                --quick-generate-key "$IDENTITY" rsa3072 sign 2y
        else
            gpg --quick-generate-key "$IDENTITY" rsa3072 sign 2y
        fi
        ;;
    import)
        [ -f "$IMPORT_FILE" ] || die "no such file: $IMPORT_FILE"
        say "importing secret key from $IMPORT_FILE"
        gpg --import "$IMPORT_FILE"
        ;;
    key)
        [ -n "$KEY_ID" ] || die "--key needs a fingerprint"
        ;;
    "")
        ;;
    *)
        die "unknown mode"
        ;;
esac

if [ -n "${KEY_ID:-}" ]; then
    FPR="$KEY_ID"
else
    FPR="$(first_secret_fingerprint || true)"
fi
[ -n "$FPR" ] || die "no secret key available. Create one with --new, or import one with --import."

# The key must actually be a secret key we can use for signing.
gpg --batch --list-secret-keys "$FPR" >/dev/null 2>&1 \
    || die "$FPR is not a secret key in $GNUPGHOME (a public key cannot sign)"

say "signing key: $FPR"

say "building packages"
bash "$ROOT/build/make-deb.sh" >/dev/null

say "building and signing the repository"
SIGN_KEY="$FPR" bash "$ROOT/build/gen-repo.sh"

say "verifying the signature"
gpg --verify "$ROOT/dists/$REPO_SUITE/InRelease" || die "the generated InRelease does not verify"

[ -f "$TOP/zipalign-archive-keyring.gpg" ] \
    || die "keyring was not exported to the site root"

# Sanity: the private half must never be inside the published tree.
if grep -rl "PRIVATE KEY BLOCK" "$ROOT/public" >/dev/null 2>&1; then
    die "a private key was found in the published tree - delete it before publishing"
fi

cat <<EOF

  done. The repository is signed with:
    $FPR

  What is now published (safe):
    dists/$REPO_SUITE/InRelease
    dists/$REPO_SUITE/Release.gpg
    zipalign-archive-keyring.gpg     <- public half only
    install.sh                       <- now uses signed-by, no [trusted=yes]

  Your private key stays in $GNUPGHOME.
  Do not copy that directory into the repository, and keep an offline backup:
    gpg --export-secret-keys --armor $FPR > ~/zipalign-signing-key.asc

  Next: publish the repository (see README "Publish"), then on a phone:
    curl -sL $REPO_BASE_URL/install.sh | bash
    pkg install zipalign

EOF
