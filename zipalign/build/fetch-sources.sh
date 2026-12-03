#!/usr/bin/env bash
#
# Fetch the AOSP sources zipalign needs into build/src/.
# Shallow clones from public GitHub mirrors of the AOSP repositories.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/build/src"
mkdir -p "$SRC"

# Pinned refs. Bump deliberately, then rebuild and re-test.
BUILD_REF="android-14.0.0_r1"
ZIPARCHIVE_REF="lineage-24.0"
ZOPFLI_REF="staging/cm-12.0-caf"

fetch() {
    local url="$1" ref="$2" dir="$3"
    if [ -d "$SRC/$dir/.git" ]; then
        echo "have: $dir ($(git -C "$SRC/$dir" rev-parse --short HEAD))"
        return
    fi
    echo "cloning: $dir @ $ref"
    git clone --quiet --depth 1 --branch "$ref" "$url" "$SRC/$dir"
}

fetch https://github.com/aosp-mirror/platform_build.git              "$BUILD_REF"      platform_build
fetch https://github.com/LineageOS/android_system_libziparchive.git  "$ZIPARCHIVE_REF" android_system_libziparchive
fetch https://github.com/LineageOS/android_external_zopfli.git       "$ZOPFLI_REF"     android_external_zopfli

{
    for d in platform_build android_system_libziparchive android_external_zopfli; do
        printf '%s %s\n' "$d" "$(git -C "$SRC/$d" rev-parse HEAD)"
    done
} > "$SRC/SOURCES.txt"

echo "sources ready in build/src"
cat "$SRC/SOURCES.txt"
