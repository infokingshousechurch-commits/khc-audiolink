#!/bin/bash
# KHC AudioLink - one-command macOS build (universal arm64 + x86_64)
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
#
# Usage: khc/scripts/build-macos.sh [debug] [target]
#   target defaults to SonoBus_Standalone (CMake target name; the app is "KHC AudioLink.app").
#   Other targets: SonoBus_AU, SonoBus_VST3, SonoBus_All
# Build output goes to the LOGIC DRIVE (internal disk is nearly full).
set -euo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
ROOT="${KHC_BUILD_ROOT:-/Volumes/LOGIC DRIVE/KHC_AudioLink_build}"
CONFIG=Release; [ "${1:-}" = "debug" ] && { CONFIG=Debug; shift; }
TARGET="${1:-SonoBus_Standalone}"
B="$ROOT/app-$(echo $CONFIG | tr A-Z a-z)"

[ -d "$ROOT" ] || { echo "Build drive not found: $ROOT"; exit 1; }
git -C "$REPO" submodule update --init --depth 1
"$REPO/khc/scripts/apply-patches.sh"   # KHC encryption patch for AOO
[ -f "$ROOT/prefix/lib/libopus.a" ] && [ -f "$ROOT/prefix/lib/libsodium.a" ] || "$REPO/khc/scripts/build-deps-macos.sh" "$ROOT"

cmake -S "$REPO" -B "$B" -G Ninja -DCMAKE_BUILD_TYPE=$CONFIG \
  -DAOO_LOCAL_OPUS=OFF -DCMAKE_PREFIX_PATH="$ROOT/prefix"
ninja -C "$B" "$TARGET"
# KHC room server (same AOO + encryption code)
cmake -S "$REPO/server" -B "$ROOT/server-secure" -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DAOO_LOCAL_OPUS=OFF -DCMAKE_PREFIX_PATH="$ROOT/prefix" >/dev/null
ninja -C "$ROOT/server-secure" sonobus_server
echo "Built $TARGET ($CONFIG) in: $B"
find "$B" -maxdepth 4 -name "*.app" -o -maxdepth 4 -name "*.component" -o -maxdepth 4 -name "*.vst3" | grep -v CMakeFiles || true
