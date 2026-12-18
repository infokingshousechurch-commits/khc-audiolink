#!/bin/bash
# KHC AudioLink - "KHC secure" end-to-end test on one Mac (no WING, no internet, no real keys).
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
#
# A throw-away random key is made for this run only (owner-only temp folder, deleted at the end).
# Same safety rules as loopback_audio_test.sh: test settings folder only, BlackHole devices only.
#
#   1. KHC secure server (--secure, key on stdin) + client A (right key, right group password).
#   2. Three intruders join the same group:  C = wrong key,  D = plain SonoBus protocol (--compatible),
#      E = right key but wrong group password.  -> A must hear NOTHING (control), none of them may join.
#      A plain TCP sign-in probe must be cut off. The intruders are then stopped.
#   3. Everything but the server stops; a fresh A2 and B (right key + password) join a new group on the
#      same secure server -> 1 kHz tone must flow between them.
#      A secure client drops every packet that is not authenticated with its key, so audio arriving
#      at A/B proves the audio stream itself was encrypted end to end.
#   4. No log may contain the key text.
#
# usage: secure_link_test.sh <app binary> <server binary> <label>
set -euo pipefail
APP="$1"; SERVER="$2"; LABEL="$3"
HERE="$(cd "$(dirname "$0")" && pwd)"
SETDIR="$HOME/Library/Application Support/${KHC_SETTINGS_FOLDER:-KHC AudioLink}"
SETFILE="$SETDIR/${KHC_SETTINGS_FILE:-KHC AudioLink.settings}"
if [ -f "$SETFILE" ]; then cp -p "$SETFILE" "$SETFILE.user-backup"; fi
OUTDIR="${KHC_TEST_OUT:-/Volumes/LOGIC DRIVE/KHC_AudioLink_build/tests}/$LABEL-$(date +%H%M%S)"
PY="${KHC_PY:-$HOME/.venvs/wing/bin/python}"
PORT=11997; GROUP="khc-secure-test-$RANDOM"; GPASS="pw-$RANDOM$RANDOM"
[ "$(basename "$SETDIR")" = "SonoBus" ] && { echo "refusing: real app's settings folder"; exit 1; }
mkdir -p "$OUTDIR" "$SETDIR"
KEYDIR="$(mktemp -d "${TMPDIR:-/tmp}/khc-secure-test.XXXXXX")"; chmod 700 "$KEYDIR"
PIDS=()
cleanup() {
  for p in "${PIDS[@]:-}"; do kill "$p" 2>/dev/null || true; done; sleep 1
  for p in "${PIDS[@]:-}"; do kill -9 "$p" 2>/dev/null || true; done
  rm -rf "$KEYDIR"
  [ -f "$SETFILE.user-backup" ] && mv -f "$SETFILE.user-backup" "$SETFILE"; true
}
trap cleanup EXIT

( umask 077; "$SERVER" --print-new-key > "$KEYDIR/key"; "$SERVER" --print-new-key > "$KEYDIR/wrongkey" )

rm -f "$SETDIR/SENTINEL"
python3 -I "$HERE/make_test_settings.py" "$SETFILE" "BlackHole 2ch" "BlackHole 16ch" 0 0 >/dev/null

measure() { # name seconds
  sox -q -n -t coreaudio "BlackHole 2ch" synth $(( $2 + 4 )) sine 1000 vol 0.25 & local tone=$!
  sleep 2
  sox -q -t coreaudio "BlackHole 16ch" -c 2 "$OUTDIR/$1.wav" trim 0 "$2"
  wait $tone 2>/dev/null || true
  sox "$OUTDIR/$1.wav" -n stat 2> "$OUTDIR/$1_stat.txt" || true
  awk -F: '/RMS     amplitude/{gsub(/ /,"",$2);print $2}' "$OUTDIR/$1_stat.txt"
}
client() { # name keyfile mode password
  local name="$1" key="$2" mode="$3" pw="$4"
  if [ -n "$key" ]; then
    KHC_AUDIOLINK_KEY_FILE="$key" "$APP" "$mode" -q -c "127.0.0.1:$PORT" -g "$GROUP" -p "$pw" -n "$name" > "$OUTDIR/$name.log" 2>&1 &
  else
    env -u KHC_AUDIOLINK_KEY_FILE "$APP" "$mode" -q -c "127.0.0.1:$PORT" -g "$GROUP" -p "$pw" -n "$name" > "$OUTDIR/$name.log" 2>&1 &
  fi
  PIDS+=($!)
}

"$SERVER" -p $PORT -s -l 3 < "$KEYDIR/key" > "$OUTDIR/server.log" 2>&1 & PIDS+=($!); sleep 1
grep -q "KHC secure mode ON" "$OUTDIR/server.log" || { echo "FAIL: server did not start in secure mode"; cat "$OUTDIR/server.log"; exit 1; }

client clientA "$KEYDIR/key" --secure "$GPASS"; sleep 4
NPRE=${#PIDS[@]}
client intruderC_wrongkey "$KEYDIR/wrongkey" --secure "$GPASS"
client intruderD_plain "" --compatible "$GPASS"
client intruderE_wrongpass "$KEYDIR/key" --secure "wrong-$GPASS"
sleep 10
RMS_CONTROL=$(measure control_intruders_only 5)

# plain (unencrypted) sign-in attempt straight to the TCP port: the server must close it
python3 -I - "$PORT" > "$OUTDIR/plain_tcp_probe.txt" 2>&1 <<'PYEOF' || true
# send a few plain (unencrypted) AOO sign-in messages, then read until the server hangs up
import socket, struct, sys
s = socket.create_connection(("127.0.0.1", int(sys.argv[1])), timeout=5)
msg = b"/aoo/server/login\x00\x00\x00,ssi\x00\x00\x00\x00plain-sonobus\x00\x00\x00password\x00\x00\x00\x00\x00\x00\x00\x01"
s.sendall((struct.pack(">i", len(msg)) + msg) * 4)
got = b""
try:
    while True:
        d = s.recv(4096)
        if not d:
            break
        got += d
    print("closed by server" + (" (sent only encrypted bytes)" if b"/aoo" not in got else " BUT SENT PLAIN AOO"))
except ConnectionResetError:
    print("closed by server" + (" (sent only encrypted bytes)" if b"/aoo" not in got else " BUT SENT PLAIN AOO"))
except socket.timeout:
    print("NOT closed by server")
PYEOF

# Phase 2 on a fresh pair: stop A and the intruders first. Five audio apps sharing BlackHole on one
# Mac can stall audio (plain mode does the same), so the audio check runs with just two apps.
for p in "${PIDS[@]:1}"; do kill "$p" 2>/dev/null || true; done; sleep 3
GROUP1="$GROUP"; GROUP="$GROUP1-audio"
rm -f "$SETDIR/SENTINEL"
python3 -I "$HERE/make_test_settings.py" "$SETFILE" "BlackHole 2ch" "BlackHole 16ch" 0 0 >/dev/null
client clientA2 "$KEYDIR/key" --secure "$GPASS"; sleep 2
client clientB "$KEYDIR/key" --secure "$GPASS"; sleep 10
RMS=$(measure received_A_B 8)
FREQ=$("$PY" -I "$HERE/peak_freq.py" "$OUTDIR/received_A_B.wav")

kill "${PIDS[0]}" 2>/dev/null || true; sleep 1   # stop the server so it writes its totals
JOINED=$(( $(grep -c "joined group '$GROUP1'" "$OUTDIR/server.log" || true) + $(grep -c "joined group '$GROUP'" "$OUTDIR/server.log" || true) ))
INTRUDERS_JOINED=$(grep -c "username: 'intruder" "$OUTDIR/server.log" || true)
REFUSED_UDP_TOTAL=$(awk -F': ' '/total refused UDP packets/{print $3}' "$OUTDIR/server.log")
PROBE=$(cat "$OUTDIR/plain_tcp_probe.txt")
REFUSED_TCP=$(grep -c "KHC secure: refused connection" "$OUTDIR/server.log" || true)
SECURE_CLIENTS=$(grep -l "secure mode (encrypted" "$OUTDIR/clientA.log" "$OUTDIR/clientA2.log" "$OUTDIR/clientB.log" | wc -l | tr -d ' ')
LEAK=0
for k in key wrongkey; do
  if grep -rqF "$(cat "$KEYDIR/$k")" "$OUTDIR"; then LEAK=1; fi
done

echo "label=$LABEL group=$GROUP control_rms=$RMS_CONTROL rms=$RMS freq=$FREQ joined=$JOINED intruders_joined=$INTRUDERS_JOINED refused_udp=${REFUSED_UDP_TOTAL:-0} refused_tcp=$REFUSED_TCP plain_tcp_probe='$PROBE' secure_clients=$SECURE_CLIENTS key_in_logs=$LEAK" | tee "$OUTDIR/result.txt"
if awk "BEGIN{exit !($RMS_CONTROL < 0.002 && $RMS > 0.02 && $FREQ > 980 && $FREQ < 1020)}" \
   && [ "$JOINED" = "3" ] && [ "$INTRUDERS_JOINED" = "0" ] && [ "${REFUSED_UDP_TOTAL:-0}" -ge 1 ] \
   && [ "$REFUSED_TCP" -ge 1 ] && [ "$PROBE" = "closed by server (sent only encrypted bytes)" ] \
   && grep -q "wrong password" "$OUTDIR/intruderE_wrongpass.log" \
   && [ "$SECURE_CLIENTS" = "3" ] && [ "$LEAK" = "0" ]; then
  echo "PASS: encrypted audio flows A<->B; wrong-key, plain and wrong-password peers refused; no key in logs" | tee -a "$OUTDIR/result.txt"
else
  echo "FAIL" | tee -a "$OUTDIR/result.txt"; exit 1
fi
