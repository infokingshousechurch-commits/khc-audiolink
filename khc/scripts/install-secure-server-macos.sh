#!/bin/bash
# KHC AudioLink - install the encrypted ("KHC secure") room server on this Mac as a LaunchAgent.
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
#
# * Leaves the plain (compatible) server on 10998 alone; the secure one listens on 10999.
# * Makes the KHC network key ONCE (if the Keychain has none) and stores it only in the login Keychain
#   (service "KHC AudioLink secure key", account "network-key"). It is never printed.
#   To give the key to a musician: Keychain Access > search "KHC AudioLink secure key" > Show password,
#   or `security find-generic-password -s "KHC AudioLink secure key" -w` - and send it privately.
# * Backs up any previous secure server binary before replacing it.
# usage: install-secure-server-macos.sh <server binary>
set -euo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
BIN="${1:?server binary}"
DIR="$HOME/Library/Application Support/KHC AudioLink Server"
LABEL=org.kingshousechurch.audiolink-server-secure
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
BACKUPS="${KHC_BACKUP_DIR:-/Volumes/LOGIC DRIVE/KHC_AudioLink_build/app-backups}"
STAMP=$(date +%Y-%m-%d_%H%M%S)
mkdir -p "$DIR"

# 1. key in Keychain (create once)
if security find-generic-password -s "KHC AudioLink secure key" -a network-key >/dev/null 2>&1; then
  echo "Keychain: KHC key already present (kept)"
else
  KEY="$("$BIN" --print-new-key)"
  # via `security -i` so the key never appears in any process's command line
  printf 'add-generic-password -s "KHC AudioLink secure key" -a network-key -l "KHC AudioLink secure key" -D "KHC AudioLink encryption key (King%ss House Church)" -T /usr/bin/security -T "/Applications/KHC AudioLink.app" -w "%s"\n' "'" "$KEY" | security -i >/dev/null
  unset KEY
  echo "Keychain: new KHC key created"
fi

# 1b. server-only copy (account server-network-key): the launcher reads this one, so the app's own
#     item (network-key, saved by the app via "KHC key...") never needs a Keychain password prompt.
if ! security find-generic-password -s "KHC AudioLink secure key" -a server-network-key >/dev/null 2>&1; then
  K="$(security find-generic-password -s "KHC AudioLink secure key" -a network-key -w)"
  printf 'add-generic-password -s "KHC AudioLink secure key" -a server-network-key -l "KHC AudioLink secure key (server)" -T /usr/bin/security -w "%s"\n' "$K" | security -i >/dev/null
  unset K
  echo "Keychain: server copy of the KHC key created"
fi

# 2. binary + launcher (back up old ones first)
for f in khc-audiolink-server-secure run-secure-server.sh; do
  [ -f "$DIR/$f" ] && { mkdir -p "$BACKUPS"; cp -p "$DIR/$f" "$BACKUPS/$f.$STAMP"; }
done
cp "$BIN" "$DIR/khc-audiolink-server-secure"; chmod 755 "$DIR/khc-audiolink-server-secure"
cp "$REPO/khc/server/run-secure-server.sh" "$DIR/run-secure-server.sh"; chmod 755 "$DIR/run-secure-server.sh"

# 3. LaunchAgent
[ -f "$PLIST" ] && { mkdir -p "$BACKUPS"; cp -p "$PLIST" "$BACKUPS/$LABEL.plist.$STAMP"; }
cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$DIR/run-secure-server.sh</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ThrottleInterval</key><integer>10</integer>
  <key>StandardOutPath</key><string>$DIR/server-secure.log</string>
  <key>StandardErrorPath</key><string>$DIR/server-secure.log</string>
</dict></plist>
PL
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
sleep 2
launchctl print "gui/$(id -u)/$LABEL" | grep -E "state =|pid =" || true
tail -3 "$DIR/server-secure.log"
