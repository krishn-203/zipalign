#!/usr/bin/env bash
#
# Generate the published repository:
#   ../install.sh, ../remove.sh, ../index.html   (site root)
#   ./dists, ./SHA256SUMS                        (this folder)
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOP="$(cd "$ROOT/.." && pwd)"
# shellcheck source=../config.sh
. "$ROOT/config.sh"

SIGN_ARGS=()
if [ "${SIGN_KEY:-}" != "" ]; then
    SIGN_ARGS=(--sign "$SIGN_KEY")
fi

exec python3 "$ROOT/build/gen-repo.py" \
    --debs "$ROOT/build/debs" \
    --out "$ROOT" \
    --site-dir "$TOP" \
    --templates "$ROOT/packaging" \
    --base-url "$REPO_BASE_URL" \
    --origin "$REPO_ORIGIN" \
    --suite "$REPO_SUITE" \
    --component "$REPO_COMPONENT" \
    --owner "$OWNER_NAME" \
    --github "$GITHUB_OWNER" \
    --instagram "$INSTAGRAM_HANDLE" \
    --credit1 "$CREDIT_ONE" \
    --credit2 "$CREDIT_TWO" \
    "${SIGN_ARGS[@]}"
