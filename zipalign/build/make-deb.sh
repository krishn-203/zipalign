#!/usr/bin/env bash
#
# Build one .deb per architecture.
#
#   bash build/make-deb.sh                 # binaries/  (shipped prebuilts)
#   BIN_DIR=build/bin bash build/make-deb.sh   # your own build
#
# Output: build/debs/zipalign_<version>_<arch>.deb
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../config.sh
. "$ROOT/config.sh"

BIN_DIR="${BIN_DIR:-$ROOT/binaries}"
case "$BIN_DIR" in
    /*) ;;
    *) BIN_DIR="$ROOT/$BIN_DIR" ;;
esac

OUT="$ROOT/build/debs"
STAGE="$ROOT/build/.stage"

command -v dpkg-deb >/dev/null 2>&1 || {
    echo "error: dpkg-deb is required (pkg install dpkg / apt install dpkg)" >&2
    exit 1
}
[ -d "$BIN_DIR" ] || { echo "error: no such binary directory: $BIN_DIR" >&2; exit 1; }

# A directory of self-built binaries records its runtime dependency here.
DEPENDS=""
[ -f "$BIN_DIR/.depends" ] && DEPENDS="$(cat "$BIN_DIR/.depends")"
if [ -n "$DEPENDS" ]; then
    DEPENDS_LINE="Depends: $DEPENDS"
else
    DEPENDS_LINE=""
fi

rm -rf "$OUT" "$STAGE"
mkdir -p "$OUT" "$STAGE"

built=0
for arch in $ARCHES; do
    src="$BIN_DIR/$arch/zipalign"
    if [ ! -f "$src" ]; then
        echo "error: missing binary: $src" >&2
        exit 1
    fi

    root="$STAGE/$arch"
    pkgroot="$root$TERMUX_PREFIX"

    install -d "$pkgroot/opt/zipalign/bin" "$root/DEBIAN"
    install -m 0755 "$src" "$pkgroot/opt/zipalign/bin/zipalign"

    for script in postinst prerm postrm; do
        install -m 0755 "$ROOT/packaging/$script" "$root/DEBIAN/$script"
    done

    installed_size="$(du -sk --apparent-size "$pkgroot" | cut -f1)"

    sed -e "s|@PKG_NAME@|$PKG_NAME|g" \
        -e "s|@PKG_VERSION@|$PKG_VERSION|g" \
        -e "s|@PKG_MAINTAINER@|$PKG_MAINTAINER|g" \
        -e "s|@PKG_HOMEPAGE@|$PKG_HOMEPAGE|g" \
        -e "s|@ARCH@|$arch|g" \
        -e "s|@INSTALLED_SIZE@|$installed_size|g" \
        -e "s|@DEPENDS_LINE@|@DEPENDS_LINE@|g" \
        "$ROOT/packaging/control.in" \
        | awk -v d="$DEPENDS_LINE" '{ if ($0 == "@DEPENDS_LINE@") { if (d != "") print d } else print }' \
        > "$root/DEBIAN/control"

    # Keep directory modes plain (no inherited setgid bit from the build host).
    chmod -R g-s "$root"

    deb="$OUT/${PKG_NAME}_${PKG_VERSION}_${arch}.deb"
    dpkg-deb --root-owner-group -Zxz --build "$root" "$deb" >/dev/null
    echo "built: build/debs/$(basename "$deb")  (from ${BIN_DIR#"$ROOT/"})"
    built=$((built + 1))
done

rm -rf "$STAGE"
echo "done: $built package(s) in build/debs"
