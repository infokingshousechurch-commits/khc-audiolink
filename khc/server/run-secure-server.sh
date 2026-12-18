#!/bin/bash
# KHC AudioLink secure room server launcher (used by LaunchAgent org.kingshousechurch.audiolink-server-secure).
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
# The KHC key is read from the macOS Keychain and handed to the server on standard input:
# Server reads its own copy (account server-network-key) so the app keeps a separate item with its own access.
# it is never on the command line (visible in `ps`), in a file, or in the log.
set -euo pipefail
DIR="$HOME/Library/Application Support/KHC AudioLink Server"
PORT="${KHC_SECURE_PORT:-10999}"
exec "$DIR/khc-audiolink-server-secure" -p "$PORT" -r -s -l 2 < <(security find-generic-password -s "KHC AudioLink secure key" -a server-network-key -w 2>/dev/null || security find-generic-password -s "KHC AudioLink secure key" -a network-key -w)
