#!/bin/bash
# KHC AudioLink - "church LAN with no internet" test. No admin password needed.
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
#
# Every app copy runs inside a macOS sandbox (no_internet.sb): no DNS, no internet, only this computer.
# First the sandbox itself is checked (a web request must fail, a local one must work).
# The update check is switched ON in the test settings (worst case) - it must not block anything.
#   1. compatible mode: two clients join a local server and 1 kHz flows; time to join is measured
#   2. encrypted mode: the same with a throw-away key
#   3. the system log must show no attempt by the app to reach the internet
# usage: offline_lan_test.sh <app binary> <server binary> <label>
set -euo pipefail
APP="$1"; SERVER="$2"; LABEL="$3"
HERE="$(cd "$(dirname "$0")" && pwd)"; SB="$HERE/no_internet.sb"
SETDIR="$HOME/Library/Application Support/${KHC_SETTINGS_FOLDER:-KHC AudioLink}"
SETFILE="$SETDIR/${KHC_SETTINGS_FILE:-KHC AudioLink.settings}"
if [ -f "$SETFILE" ]; then cp -p "$SETFILE" "$SETFILE.user-backup"; fi
OUTDIR="${KHC_TEST_OUT:-/Volumes/LOGIC DRIVE/KHC_AudioLink_build/tests}/$LABEL-$(date +%H%M%S)"
PY="${KHC_PY:-$HOME/.venvs/wing/bin/python}"
PORT_PLAIN=11993; PORT_SEC=11992
[ "$(basename "$SETDIR")" = "SonoBus" ] && { echo "refusing: real app's settings folder"; exit 1; }
mkdir -p "$OUTDIR" "$SETDIR"
KEYDIR="$(mktemp -d "${TMPDIR:-/tmp}/khc-offline-test.XXXXXX")"; chmod 700 "$KEYDIR"
PIDS=(); START=$(date "+%Y-%m-%d %H:%M:%S")
cleanup() {
  for p in "${PIDS[@]:-}"; do kill "$p" 2>/dev/null || true; done; sleep 1
  for p in "${PIDS[@]:-}"; do kill -9 "$p" 2>/dev/null || true; done
  rm -rf "$KEYDIR"; [ -f "$SETFILE.user-backup" ] && mv -f "$SETFILE.user-backup" "$SETFILE"; true
}
trap cleanup EXIT

# 0. the sandbox really is offline
NET=$(sandbox-exec -f "$SB" curl -sS -m 5 -o /dev/null https://example.com >/dev/null 2>&1 && echo "REACHED" || echo "blocked")
NETIP=$(sandbox-exec -f "$SB" curl -sS -m 5 -o /dev/null https://1.1.1.1 >/dev/null 2>&1 && echo "REACHED" || echo "blocked")
[ "$NET" != "REACHED" ] && [ "$NETIP" != "REACHED" ] || { echo "FAIL: sandbox does not block the internet"; exit 1; }

settings() {
  rm -f "$SETDIR/SENTINEL"
  python3 -I "$HERE/make_test_settings.py" "$SETFILE" "BlackHole 2ch" "BlackHole 16ch" 0 0 >/dev/null
  # worst case: update check switched on
  sed -i '' 's#<VALUE name="shouldCheckForNewVersion" val="0"/>#<VALUE name="khcCheckForNewVersion" val="1"/>#' "$SETFILE"
}
measure() { # name seconds
  sox -q -n -t coreaudio "BlackHole 2ch" synth $(( $2 + 4 )) sine 1000 vol 0.25 & local tone=$!
  sleep 2
  sox -q -t coreaudio "BlackHole 16ch" -c 2 "$OUTDIR/$1.wav" trim 0 "$2"
  wait $tone 2>/dev/null || true
  sox "$OUTDIR/$1.wav" -n stat 2>&1 | awk -F: '/RMS     amplitude/{gsub(/ /,"",$2);print $2}'
}
client() { # name port mode
  sandbox-exec -f "$SB" "$APP" "$3" -q -c "127.0.0.1:$2" -g "$GROUP" -p pw -n "$1" > "$OUTDIR/$1.log" 2>&1 & PIDS+=($!)
}
wait_joined() { # log group count timeout -> seconds taken or 999
  local t0=$(date +%s)
  while [ $(( $(date +%s) - t0 )) -lt "$4" ]; do
    [ "$(grep -c "joined group '$2'" "$1" 2>/dev/null || true)" -ge "$3" ] && { echo $(( $(date +%s) - t0 )); return; }
    sleep 0.5
  done; echo 999
}
( umask 077; "$SERVER" --print-new-key > "$KEYDIR/key" )
"$SERVER" -p $PORT_PLAIN -l 3 > "$OUTDIR/server_plain.log" 2>&1 & PIDS+=($!)
"$SERVER" -p $PORT_SEC -s -l 3 < "$KEYDIR/key" > "$OUTDIR/server_secure.log" 2>&1 & PIDS+=($!)
sleep 1

# 1. compatible
settings; GROUP="khc-offline-$RANDOM"; G1=$GROUP
client offA $PORT_PLAIN --compatible; sleep 1; client offB $PORT_PLAIN --compatible
JOIN1=$(wait_joined "$OUTDIR/server_plain.log" "$GROUP" 2 30); sleep 6
RMS1=$(measure compatible 6)
for p in "${PIDS[@]:2}"; do kill "$p" 2>/dev/null || true; done; sleep 3

# 2. encrypted
settings; GROUP="khc-offline-sec-$RANDOM"
export KHC_AUDIOLINK_KEY_FILE="$KEYDIR/key"
client secA $PORT_SEC --secure; sleep 1; client secB $PORT_SEC --secure
JOIN2=$(wait_joined "$OUTDIR/server_secure.log" "$GROUP" 2 30); sleep 6
RMS2=$(measure encrypted 6)
unset KHC_AUDIOLINK_KEY_FILE

# 3. did the app try to reach anything outside this computer?
sleep 1
# AOO looks up its own LAN address with a UDP "connect" towards port 9 (a routing-table lookup: no packet is
# sent). Those show up as denied "remote:*:9" (+ a bare line for the IPv6 variant) and are not counted.
log show --style compact --start "$START" --predicate 'eventMessage CONTAINS "deny" AND eventMessage CONTAINS "network-outbound" AND eventMessage CONTAINS "KHC AudioLink"' 2>/dev/null \
  | grep "Sandbox: KHC AudioLink" > "$OUTDIR/sandbox_denials.txt" || true
PROBES=$(grep -c "remote:\*:9$" "$OUTDIR/sandbox_denials.txt" || true)
DENIED=$(grep "remote:" "$OUTDIR/sandbox_denials.txt" | grep -vc "remote:\*:9$" || true)

echo "label=$LABEL sandbox_web=$NET/$NETIP compatible: join_s=$JOIN1 rms=$RMS1  encrypted: join_s=$JOIN2 rms=$RMS2  app_internet_attempts=$DENIED (route lookups, no packets: $PROBES)" | tee "$OUTDIR/result.txt"
if awk "BEGIN{exit !($RMS1 > 0.02 && $RMS2 > 0.02 && $JOIN1 <= 15 && $JOIN2 <= 15)}" && [ "$DENIED" = "0" ]; then
  echo "PASS: with no internet and no DNS, both modes join in seconds and audio flows; the app never tried to go online" | tee -a "$OUTDIR/result.txt"
else
  echo "FAIL" | tee -a "$OUTDIR/result.txt"; exit 1
fi
