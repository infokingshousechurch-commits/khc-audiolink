#!/bin/bash
# KHC AudioLink - what happens to a live session when the room server goes down and comes back?
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
# Same safety rules and devices as loopback_audio_test.sh (test-only settings folder, BlackHole only).
# usage: server_restart_test.sh <app binary> <server binary> <label>
#   KHC_TEST_SECURE=1 runs it in KHC secure mode (throw-away key, encrypted server + clients)
set -euo pipefail
APP="$1"; SERVER="$2"; LABEL="$3"
HERE="$(cd "$(dirname "$0")" && pwd)"
SETDIR="$HOME/Library/Application Support/${KHC_SETTINGS_FOLDER:-KHC AudioLink}"
# KHC: keep the user's real KHC AudioLink settings safe; put them back when the test ends
SETFILE="$SETDIR/${KHC_SETTINGS_FILE:-KHC AudioLink.settings}"
if [ -f "$SETFILE" ]; then cp -p "$SETFILE" "$SETFILE.user-backup"; fi
OUTDIR="${KHC_TEST_OUT:-/Volumes/LOGIC DRIVE/KHC_AudioLink_build/tests}/$LABEL-$(date +%H%M%S)"
PORT=11996; GROUP="khc-test-$RANDOM"
[ "$(basename "$SETDIR")" = "SonoBus" ] && { echo "refusing: real app's settings folder"; exit 1; }
mkdir -p "$OUTDIR" "$SETDIR"; PIDS=()
cleanup() { for p in "${PIDS[@]:-}"; do kill "$p" 2>/dev/null || true; done; sleep 1; for p in "${PIDS[@]:-}"; do kill -9 "$p" 2>/dev/null || true; done; [ -f "$SETFILE.user-backup" ] && mv -f "$SETFILE.user-backup" "$SETFILE"; true; }
trap cleanup EXIT
MODE=--compatible; SRVOPT=(); KEYIN=/dev/null
if [ "${KHC_TEST_SECURE:-0}" = "1" ]; then
  KEYDIR="$(mktemp -d "${TMPDIR:-/tmp}/khc-restart-test.XXXXXX")"; chmod 700 "$KEYDIR"
  ( umask 077; "$SERVER" --print-new-key > "$KEYDIR/key" )
  export KHC_AUDIOLINK_KEY_FILE="$KEYDIR/key"; MODE=--secure; SRVOPT=(-s); KEYIN="$KEYDIR/key"
  trap 'cleanup; rm -rf "$KEYDIR"' EXIT
fi
rm -f "$SETDIR/SENTINEL"
python3 -I "$HERE/make_test_settings.py" "$SETDIR/${KHC_SETTINGS_FILE:-KHC AudioLink.settings}" "BlackHole 2ch" "BlackHole 16ch" 0 0 >/dev/null

level() { sox -q -t coreaudio "BlackHole 16ch" -c 2 "$OUTDIR/$1.wav" trim 0 3; sox "$OUTDIR/$1.wav" -n stat 2>&1 | awk -F: '/RMS     amplitude/{gsub(/ /,"",$2);print $2}'; }
joined() { grep -c "joined group '$GROUP'" "$OUTDIR/$1" 2>/dev/null || true; }

"$SERVER" -p $PORT ${SRVOPT[@]+"${SRVOPT[@]}"} -l 3 < "$KEYIN" > "$OUTDIR/server1.log" 2>&1 & SRV=$!; PIDS+=($SRV); sleep 1
"$APP" $MODE -q -c "127.0.0.1:$PORT" -g "$GROUP" -n clientA > "$OUTDIR/clientA.log" 2>&1 & PIDS+=($!); sleep 2
"$APP" $MODE -q -c "127.0.0.1:$PORT" -g "$GROUP" -n clientB > "$OUTDIR/clientB.log" 2>&1 & PIDS+=($!); sleep 8
sox -q -n -t coreaudio "BlackHole 2ch" synth 90 sine 1000 vol 0.25 & PIDS+=($!); sleep 2

BEFORE=$(level before)
kill $SRV; wait $SRV 2>/dev/null || true; sleep 5
DURING=$(level during_server_down)
"$SERVER" -p $PORT ${SRVOPT[@]+"${SRVOPT[@]}"} -l 3 < "$KEYIN" > "$OUTDIR/server2.log" 2>&1 & PIDS+=($!)
sleep 30
AFTER=$(level after_restart)
REJOINED=$(joined server2.log)
echo "label=$LABEL mode=$MODE before=$BEFORE during_down=$DURING after_restart=$AFTER clients_rejoined_server=$REJOINED/2" | tee "$OUTDIR/result.txt"
