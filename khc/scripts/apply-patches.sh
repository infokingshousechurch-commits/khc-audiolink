#!/bin/bash
# KHC AudioLink - apply KHC patches to pinned submodules (idempotent). GPL-3.0-or-later.
# Copyright (C) 2026 King's House Church.
#   khc/patches/aoo-khc-secure.patch : encrypted TCP sign-in/control channel in AOO (client + server),
#                                      + LAN-address route lookup uses port 9 (no packets; lets the offline test tell it apart)
set -euo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
P="$REPO/khc/patches/aoo-khc-secure.patch"
if git -C "$REPO/subdeps/aoo" apply --reverse --check "$P" 2>/dev/null; then
  echo "aoo: KHC secure patch already applied"
else
  git -C "$REPO/subdeps/aoo" apply "$P"
  echo "aoo: KHC secure patch applied"
fi
