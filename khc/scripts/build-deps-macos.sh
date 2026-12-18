#!/bin/bash
# KHC AudioLink - build third-party libraries from verified source (macOS, universal arm64 + x86_64)
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
#
# Usage: khc/scripts/build-deps-macos.sh [BUILD_ROOT]
#   BUILD_ROOT defaults to "/Volumes/LOGIC DRIVE/KHC_AudioLink_build"
# Needs: cmake, ninja (brew install cmake ninja), Xcode Command Line Tools,
#        minisign (brew install minisign) to verify libsodium.
# Source tarballs are read from ../thirdparty-src next to the repo (downloaded once, checked below).
set -euo pipefail

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="${KHC_THIRDPARTY_SRC:-$REPO/../thirdparty-src}"
B="${1:-/Volumes/LOGIC DRIVE/KHC_AudioLink_build}"
PREFIX="$B/prefix"
MACOS_MIN=11.0

OPUS_VER=1.6.1
OPUS_SHA256=6ffcb593207be92584df15b32466ed64bbec99109f007c82205f0194572411a1
SODIUM_VER=1.0.22
SODIUM_SHA256=adbdd8f16149e81ac6078a03aca6fc03b592b89ef7b5ed83841c086191be3349
SODIUM_MINISIGN_KEY=RWQf6LRCGA9i53mlYecO4IzT51TGPpvWucNSCh1CBM0QTaLn73Y7GFO3

check_sha() { echo "$2  $1" | shasum -a 256 -c - >/dev/null || { echo "Checksum FAILED for $1"; exit 1; }; }

mkdir -p "$B/src" "$PREFIX"

# ---- Opus (CMake, works with spaces in paths) ----
check_sha "$SRC/opus-$OPUS_VER.tar.gz" "$OPUS_SHA256"
rm -rf "$B/src/opus-$OPUS_VER" "$B/src/opus-build"
tar xzf "$SRC/opus-$OPUS_VER.tar.gz" -C "$B/src"
cmake -S "$B/src/opus-$OPUS_VER" -B "$B/src/opus-build" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=$MACOS_MIN -DOPUS_BUILD_SHARED_LIBRARY=OFF \
  -DOPUS_BUILD_TESTING=OFF -DOPUS_BUILD_PROGRAMS=OFF -DCMAKE_INSTALL_PREFIX="$PREFIX"
cmake --build "$B/src/opus-build"
cmake --install "$B/src/opus-build"

# ---- libsodium (autotools: refuses paths with spaces, so build in a temp dir) ----
check_sha "$SRC/libsodium-$SODIUM_VER.tar.gz" "$SODIUM_SHA256"
if command -v minisign >/dev/null; then
  minisign -Vm "$SRC/libsodium-$SODIUM_VER.tar.gz" -P "$SODIUM_MINISIGN_KEY"
fi
TMP="$(mktemp -d /tmp/khc-sodium.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT
for arch in arm64 x86_64; do
  host=$([ $arch = arm64 ] && echo aarch64-apple-darwin || echo x86_64-apple-darwin)
  tar xzf "$SRC/libsodium-$SODIUM_VER.tar.gz" -C "$TMP"
  mv "$TMP/libsodium-$SODIUM_VER" "$TMP/src-$arch"
  cd "$TMP/src-$arch"
  CFLAGS="-O3 -arch $arch -mmacosx-version-min=$MACOS_MIN" LDFLAGS="-arch $arch" \
    ./configure --host=$host --disable-shared --enable-static --prefix="$TMP/out-$arch" >/dev/null
  make -j"$(sysctl -n hw.logicalcpu)" >/dev/null
  if [ "$(uname -m)" = "$arch" ]; then
    # run libsodium's own test suite on the native architecture
    make check -j"$(sysctl -n hw.logicalcpu)" >/dev/null || { echo "libsodium self-test FAILED ($arch)"; exit 1; }
    echo "libsodium self-test passed ($arch)"
  fi
  make install >/dev/null
  cd "$REPO"
done
mkdir -p "$PREFIX/lib" "$PREFIX/include"
lipo -create "$TMP/out-arm64/lib/libsodium.a" "$TMP/out-x86_64/lib/libsodium.a" -output "$PREFIX/lib/libsodium.a"
rm -rf "$PREFIX/include/sodium" "$PREFIX/include/sodium.h"
cp -R "$TMP/out-arm64/include/." "$PREFIX/include/"

echo "Done. Libraries in: $PREFIX/lib"
lipo -info "$PREFIX/lib/libopus.a" "$PREFIX/lib/libsodium.a"
