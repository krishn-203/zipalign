#!/usr/bin/env bash
#
# Sanity checks for what make produced: package metadata, repository metadata,
# hashes and the generated scripts.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOP="$(cd "$ROOT/.." && pwd)"
# shellcheck source=../config.sh
. "$ROOT/config.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok()   { echo "ok:   $*"; }

DEBS="$ROOT/build/debs"
DIST="$ROOT/dists/$REPO_SUITE"

[ -d "$DEBS" ] || fail "no build/debs - run 'make debs' first"
[ -d "$DIST" ] || fail "no dists - run 'make repo' first"

for arch in $ARCHES; do
    deb="$DEBS/${PKG_NAME}_${PKG_VERSION}_${arch}.deb"
    [ -f "$deb" ] || fail "missing package: $(basename "$deb")"

    pkg="$(dpkg-deb -f "$deb" Package)"
    ver="$(dpkg-deb -f "$deb" Version)"
    a="$(dpkg-deb -f "$deb" Architecture)"
    [ "$pkg" = "$PKG_NAME" ] || fail "$arch: Package is '$pkg'"
    [ "$ver" = "$PKG_VERSION" ] || fail "$arch: Version is '$ver'"
    [ "$a" = "$arch" ] || fail "$arch: Architecture is '$a'"

    listing="$(dpkg-deb -c "$deb")"
    echo "$listing" | grep -q "$TERMUX_PREFIX/opt/zipalign/bin/zipalign" \
        || fail "$arch: binary not at the expected path"
    echo "$listing" | grep -q "^-rwxr-xr-x .*/zipalign$" \
        || fail "$arch: binary is not executable in the archive"
    ok "$arch package: $pkg $ver ($(stat -c%s "$deb") bytes)"
done

for arch in $ARCHES; do
    dir="$DIST/$REPO_COMPONENT/binary-$arch"
    [ -d "$dir" ] || fail "missing repo directory for $arch"
    [ -f "$dir/Packages" ] || fail "missing Packages for $arch"
    [ -f "$dir/Packages.gz" ] || fail "missing Packages.gz for $arch"
    gzip -t "$dir/Packages.gz" || fail "Packages.gz for $arch is not valid gzip"

    name="${PKG_NAME}_${PKG_VERSION}_${arch}.deb"
    grep -qx "Filename: dists/$REPO_SUITE/$REPO_COMPONENT/binary-$arch/$name" "$dir/Packages" \
        || fail "$arch: Packages has no Filename entry for $name"

    want="$(sha256sum "$dir/$name" | cut -d' ' -f1)"
    got="$(awk '/^SHA256:/ {print $2; exit}' "$dir/Packages")"
    [ "$want" = "$got" ] || fail "$arch: SHA256 mismatch between Packages and the .deb"
    ok "$arch repo entry: sha256 matches"
done

[ -f "$DIST/Release" ] || fail "missing Release file"
while read -r hash size path; do
    target="$DIST/$path"
    [ -f "$target" ] || fail "Release lists a missing file: $path"
    [ "$hash" = "$(sha256sum "$target" | cut -d' ' -f1)" ] || fail "Release SHA256 mismatch for $path"
    [ "$size" -eq "$(stat -c%s "$target")" ] || fail "Release size mismatch for $path"
done < <(awk '/^SHA256:$/ {f=1; next} /^[A-Za-z]/ {f=0} f && NF {print $1, $2, $3}' "$DIST/Release")
ok "Release hashes match the index files"

if [ -f "$DIST/InRelease" ]; then
    gpg --verify "$DIST/InRelease" >/dev/null 2>&1 || fail "InRelease signature does not verify"
    ok "InRelease signature verifies"
else
    ok "repository is unsigned (apt uses trusted=yes)"
fi

# The installer must pin the exact Release we just produced.
[ -f "$TOP/install.sh" ] || fail "missing install.sh at the site root"
[ -f "$TOP/remove.sh" ] || fail "missing remove.sh at the site root"
[ -f "$TOP/index.html" ] || fail "missing index.html at the site root"

pinned="$(sed -n 's/^RELEASE_SHA256="\(.*\)"$/\1/p' "$TOP/install.sh")"
actual="$(sha256sum "$DIST/Release" | cut -d' ' -f1)"
[ "$pinned" = "$actual" ] || fail "install.sh pins $pinned but Release is $actual - run 'make repo'"
ok "install.sh pins the current Release"

[ -f "$ROOT/SHA256SUMS" ] || fail "missing SHA256SUMS"
( cd "$ROOT" && sha256sum -c --quiet SHA256SUMS ) || fail "SHA256SUMS does not match the published files"
ok "SHA256SUMS matches every published file"

bash -n "$TOP/install.sh" || fail "install.sh has a syntax error"
bash -n "$TOP/remove.sh" || fail "remove.sh has a syntax error"
ok "install.sh and remove.sh parse"

echo
echo "all checks passed"
