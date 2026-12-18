#!/bin/bash
# KHC AudioLink - end-to-end audio test on one Mac (no WING, no internet).
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
#
#   sox 1 kHz tone -> BlackHole 2ch -> client(s) --UDP via local room server--> client(s) -> BlackHole 16ch -> recording
#
# macOS apps ignore $HOME, so both test clients share one settings file. That file belongs ONLY to the
# test build (folder "KHC AudioLink"; the installed SonoBus 1.7.2 uses "SonoBus" and is
# never touched). Input monitoring is off (dry=0), so the tone can only reach BlackHole 16ch over the network:
#   control run: ONE client alone  -> output must be silent
#   main run:    TWO clients in the same room -> each plays the other's tone -> 1 kHz must arrive
#
# usage: loopback_audio_test.sh <app binary> <server binary> <label>
# Needs: sox (brew), BlackHole 2ch + 16ch, numpy (KHC_PY).
set -euo pipefail
APP="$1"; SERVER="$2"; LABEL="$3"
HERE="$(cd "$(dirname "$0")" && pwd)"
SETDIR="$HOME/Library/Application Support/${KHC_SETTINGS_FOLDER:-KHC AudioLink}"
# KHC: keep the user's real KHC AudioLink settings safe; put them back when the test ends
SETFILE="$SETDIR/${KHC_SETTINGS_FILE:-KHC AudioLink.settings}"
if [ -f "$SETFILE" ]; then cp -p "$SETFILE" "$SETFILE.user-backup"; fi
OUTDIR="${KHC_TEST_OUT:-/Volumes/LOGIC DRIVE/KHC_AudioLink_build/tests}/$LABEL-$(date +%H%M%S)"
PY="${KHC_PY:-$HOME/.venvs/wing/bin/python}"
PORT=11996
GROUP="khc-test-$RANDOM"
[ "$(basename "$SETDIR")" = "SonoBus" ] && { echo "refusing: 'SonoBus' is the real installed app's settings folder"; exit 1; }
mkdir -p "$OUTDIR" "$SETDIR"
PIDS=()
cleanup() { for p in "${PIDS[@]:-}"; do kill "$p" 2>/dev/null || true; done; sleep 1; for p in "${PIDS[@]:-}"; do kill -9 "$p" 2>/dev/null || true; done; [ -f "$SETFILE.user-backup" ] && mv -f "$SETFILE.user-backup" "$SETFILE"; true; }
trap cleanup EXIT

write_settings() {
  rm -f "$SETDIR/SENTINEL"
  python3 -I "$HERE/make_test_settings.py" "$SETDIR/${KHC_SETTINGS_FILE:-KHC AudioLink.settings}" "BlackHole 2ch" "BlackHole 16ch" 0 0 >/dev/null
}
measure() { # name seconds
  sox -q -n -t coreaudio "BlackHole 2ch" synth $(( $2 + 4 )) sine 1000 vol 0.25 & local tone=$!
  sleep 2
  sox -q -t coreaudio "BlackHole 16ch" -c 2 "$OUTDIR/$1.wav" trim 0 "$2"
  wait $tone 2>/dev/null || true
  sox "$OUTDIR/$1.wav" -n stat 2> "$OUTDIR/$1_stat.txt" || true
  awk -F: '/RMS     amplitude/{gsub(/ /,"",$2);print $2}' "$OUTDIR/$1_stat.txt"
}

"$SERVER" -p $PORT -l 3 > "$OUTDIR/server.log" 2>&1 & PIDS+=($!); sleep 1

# --- control: one client alone ---
write_settings
"$APP" --compatible -q -c "127.0.0.1:$PORT" -g "$GROUP" -n solo > "$OUTDIR/control_client.log" 2>&1 & SOLO=$!; PIDS+=($SOLO)
sleep 6
RMS_CONTROL=$(measure control 4)
kill $SOLO; wait $SOLO 2>/dev/null || true; sleep 1

# --- main: two clients ---
write_settings
"$APP" --compatible -q -c "127.0.0.1:$PORT" -g "$GROUP" -n clientA > "$OUTDIR/clientA.log" 2>&1 & PIDS+=($!)
sleep 2
"$APP" --compatible -q -c "127.0.0.1:$PORT" -g "$GROUP" -n clientB > "$OUTDIR/clientB.log" 2>&1 & PIDS+=($!)
sleep 8
RMS=$(measure received 8)
FREQ=$("$PY" -I "$HERE/peak_freq.py" "$OUTDIR/received.wav")

echo "label=$LABEL group=$GROUP control_rms=$RMS_CONTROL rms=$RMS freq=$FREQ" | tee "$OUTDIR/result.txt"
if awk "BEGIN{exit !($RMS_CONTROL < 0.002 && $RMS > 0.02 && $FREQ > 980 && $FREQ < 1020)}"; then
  echo "PASS: silent when alone, 1 kHz tone received over the network with two clients" | tee -a "$OUTDIR/result.txt"
else
  echo "FAIL" | tee -a "$OUTDIR/result.txt"; exit 1
fi
