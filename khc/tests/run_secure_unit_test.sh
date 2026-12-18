#!/bin/bash
# Build and run the khc/secure unit test against the KHC-built libsodium. GPL-3.0-or-later.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
PREFIX="${KHC_PREFIX:-/Volumes/LOGIC DRIVE/KHC_AudioLink_build/prefix}"
OUT="$(mktemp -d "${TMPDIR:-/tmp}/khc-unit.XXXXXX")"; trap 'rm -rf "$OUT"' EXIT
c++ -std=c++17 -O1 -I"$REPO/khc/secure" -I"$PREFIX/include" "$REPO/khc/tests/secure_unit_test.cpp" \
    "$REPO/khc/secure/khc_secure.cpp" "$PREFIX/lib/libsodium.a" -o "$OUT/secure_unit_test"
"$OUT/secure_unit_test"
