#!/usr/bin/env bash
#
# Build zipalign from AOSP source for all four Termux architectures, using the
# Android NDK. Output: build/bin/<arch>/zipalign
#
#   ANDROID_NDK_HOME=/path/to/android-ndk  bash build/build-zipalign.sh
#
# The source is unmodified AOSP; build/compat/ only supplies the few libbase and
# libutils headers that AOSP normally gets from its own tree.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../config.sh
. "$ROOT/config.sh"

SRC="$ROOT/build/src"
COMPAT="$ROOT/build/compat"
OUT="$ROOT/build/bin"
OBJ="$OUT/.obj"
API="${ZIPALIGN_API:-24}"

NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-${NDK_HOME:-}}}"
if [ -z "$NDK" ] || [ ! -d "$NDK/toolchains/llvm" ]; then
    echo "error: set ANDROID_NDK_HOME to an Android NDK (r25 or newer)." >&2
    echo "       download: https://developer.android.com/ndk/downloads" >&2
    exit 1
fi
TOOLCHAIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64"
[ -d "$TOOLCHAIN" ] || TOOLCHAIN="$NDK/toolchains/llvm/prebuilt/darwin-x86_64"

for d in platform_build android_system_libziparchive android_external_zopfli; do
    [ -d "$SRC/$d" ] || { echo "error: missing $SRC/$d - run build/fetch-sources.sh first" >&2; exit 1; }
done

ZIPALIGN="$SRC/platform_build/tools/zipalign"
ZIPARCHIVE="$SRC/android_system_libziparchive"
ZOPFLI="$SRC/android_external_zopfli/src"

INCLUDES=(
    -I "$COMPAT"
    -I "$ZIPALIGN/include"
    -I "$ZIPARCHIVE/include"
    -I "$ZIPARCHIVE"
    -I "$ZIPARCHIVE/incfs_support/include"
    -I "$ZOPFLI"
)
CXXFLAGS=(-std=c++20 -O2 -fPIE -DZLIB_CONST -D_FILE_OFFSET_BITS=64 -fvisibility=hidden)
LDFLAGS=(-fPIE -pie -static-libstdc++ -Wl,--gc-sections -Wl,-z,max-page-size=16384)

rm -rf "$OBJ"
mkdir -p "$OUT"

built=0
for arch in $ARCHES; do
    case "$arch" in
        aarch64) triple="aarch64-linux-android" ;;
        arm)     triple="armv7a-linux-androideabi" ;;
        i686)    triple="i686-linux-android" ;;
        x86_64)  triple="x86_64-linux-android" ;;
        *) echo "error: unknown arch $arch" >&2; exit 1 ;;
    esac

    CXX="$TOOLCHAIN/bin/${triple}${API}-clang++"
    CC="$TOOLCHAIN/bin/${triple}${API}-clang"
    [ -x "$CXX" ] || { echo "error: missing compiler $CXX" >&2; exit 1; }

    odir="$OBJ/$arch"
    mkdir -p "$odir/zopfli"

    for f in ZipAlign ZipEntry ZipFile ZipAlignMain; do
        "$CXX" "${CXXFLAGS[@]}" "${INCLUDES[@]}" -c "$ZIPALIGN/$f.cpp" -o "$odir/$f.o"
    done
    for f in zip_archive zip_cd_entry_map; do
        "$CXX" "${CXXFLAGS[@]}" "${INCLUDES[@]}" -c "$ZIPARCHIVE/$f.cc" -o "$odir/$f.o"
    done
    "$CXX" "${CXXFLAGS[@]}" "${INCLUDES[@]}" \
        -c "$ZIPARCHIVE/incfs_support/signal_handling.cpp" -o "$odir/signal_handling.o"

    for f in "$ZOPFLI"/zopfli/*.c; do
        name="$(basename "$f" .c)"
        [ "$name" = "zopfli_bin" ] && continue
        "$CC" -O2 -fPIE -I "$ZOPFLI" -c "$f" -o "$odir/zopfli/$name.o"
    done

    mkdir -p "$OUT/$arch"
    "$CXX" "${LDFLAGS[@]}" "$odir"/*.o "$odir"/zopfli/*.o -lz -o "$OUT/$arch/zipalign"
    echo "built: build/bin/$arch/zipalign ($(stat -c%s "$OUT/$arch/zipalign") bytes)"
    built=$((built + 1))
done

rm -rf "$OBJ"
# These binaries link against Termux's libz, so packages built from them need
# "Depends: zlib". make-deb.sh reads this marker.
echo "zlib" > "$OUT/.depends"
echo "done: $built binaries in build/bin (API $API)"
echo "package them with:  BIN_DIR=build/bin bash build/make-deb.sh"
