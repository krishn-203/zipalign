#!/usr/bin/env bash
#
# Check the DEPLOYED site over HTTP - the exact thing a phone will do.
#
#   bash build/verify-live.sh                     # uses REPO_BASE_URL from config.sh
#   bash build/verify-live.sh https://example/x   # check any URL
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../config.sh
. "$ROOT/config.sh"

URL="${1:-$REPO_BASE_URL}"
URL="${URL%/}"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fails=0
ok()  { printf '  \033[38;5;46m[ok]\033[0m   %s\n' "$*"; }
bad() { printf '  \033[1;38;5;46m[fail]\033[0m %s\n' "$*"; fails=$((fails + 1)); }
hint() { printf '         %s\n' "$*"; }
fetch() { curl -fsSL --max-time 60 "$1" -o "$2" 2>"$TMP/err"; }

printf '\n  checking %s\n\n' "$URL"

# --- 1. install.sh is served as a script -----------------------------------
if fetch "$URL/install.sh" "$TMP/install.sh"; then
    case "$(head -1 "$TMP/install.sh")" in
        '#!'*) ok "install.sh served as a script" ;;
        '<'*)  bad "install.sh served HTML, not the script" ;;
        *)     bad "install.sh has an unexpected first line" ;;
    esac
else
    bad "cannot fetch $URL/install.sh"
    hint "$(head -1 "$TMP/err" 2>/dev/null)"
fi

# --- 2. the URL and hash baked into it -------------------------------------
if [ -s "$TMP/install.sh" ]; then
    repo="$(sed -n 's/^REPO_URL="\(.*\)"$/\1/p' "$TMP/install.sh" | head -1)"
    pinned="$(sed -n 's/^RELEASE_SHA256="\(.*\)"$/\1/p' "$TMP/install.sh" | head -1)"
    [ -n "$repo" ] && ok "install.sh points at $repo" || bad "install.sh has no REPO_URL"

    if [ -n "$repo" ] && fetch "$repo/dists/$REPO_SUITE/Release" "$TMP/Release"; then
        got="$(sha256sum "$TMP/Release" | cut -d' ' -f1)"
        if [ "$got" = "$pinned" ]; then
            ok "Release matches the hash pinned in install.sh"
        else
            bad "Release does not match the pinned hash"
            hint "install.sh pins ${pinned:-<none>}"
            hint "server sent  $got"
            hint "re-run 'make repo', commit, and re-upload install.sh together with the repo"
        fi
    else
        bad "cannot fetch $repo/dists/$REPO_SUITE/Release"
    fi
fi

fetch "$URL/remove.sh" "$TMP/remove.sh" && ok "remove.sh reachable" || bad "cannot fetch $URL/remove.sh"
fetch "$URL/" "$TMP/index.html" && grep -qi "zipalign" "$TMP/index.html" \
    && ok "website reachable" || bad "website not reachable at $URL/"

# --- 3. Packages and the .deb for every architecture -----------------------
for arch in $ARCHES; do
    idx="$repo/dists/$REPO_SUITE/$REPO_COMPONENT/binary-$arch/Packages"
    if ! fetch "$idx" "$TMP/Packages-$arch"; then
        bad "$arch: cannot fetch Packages"
        continue
    fi
    # Use the Filename field verbatim - that is what apt requests.
    deb_path="$(sed -n 's/^Filename: //p' "$TMP/Packages-$arch" | head -1)"
    want="$(sed -n 's/^SHA256: //p' "$TMP/Packages-$arch" | head -1)"
    if [ -z "$deb_path" ] || [ -z "$want" ]; then
        bad "$arch: Packages has no Filename/SHA256"
        continue
    fi
    if fetch "$repo/$deb_path" "$TMP/$arch.deb"; then
        got="$(sha256sum "$TMP/$arch.deb" | cut -d' ' -f1)"
        if [ "$got" = "$want" ]; then
            ok "$arch: $deb_path ($(stat -c%s "$TMP/$arch.deb") bytes, sha256 matches)"
        else
            bad "$arch: downloaded .deb does not match the SHA256 in Packages"
        fi
    else
        bad "$arch: cannot download $repo/$deb_path"
    fi
done

echo
if [ "$fails" -eq 0 ]; then
    printf '  \033[38;5;46mall good\033[0m — this URL is ready:\n'
    printf '    curl -fsSL %s/install.sh | bash\n\n' "$URL"
else
    printf '  \033[1;38;5;46m%d problem(s)\033[0m — see the hints above.\n\n' "$fails"
    exit 1
fi
