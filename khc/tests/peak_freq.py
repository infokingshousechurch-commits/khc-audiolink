#!/usr/bin/env python3
# KHC AudioLink test helper: print the strongest frequency (Hz) in a 16/24/32-bit PCM WAV file.
# Copyright (C) 2026 King's House Church. GPL-3.0-or-later.
import sys, wave
import numpy as np
w = wave.open(sys.argv[1]); n = w.getnframes(); ch = w.getnchannels(); sw = w.getsampwidth(); sr = w.getframerate()
raw = w.readframes(n)
if sw == 3:
    b = np.frombuffer(raw, dtype=np.uint8).reshape(-1, 3)
    x = (b[:, 0].astype(np.int32) | (b[:, 1].astype(np.int32) << 8) | (b[:, 2].astype(np.int32) << 16))
    x = np.where(x & 0x800000, x - 0x1000000, x).astype(np.float64)
else:
    x = np.frombuffer(raw, dtype={2: np.int16, 4: np.int32}[sw]).astype(np.float64)
x = x.reshape(-1, ch)[:, 0]
if not np.any(x):
    print(0); sys.exit()
spec = np.abs(np.fft.rfft(x * np.hanning(len(x))))
print(int(round(np.argmax(spec[1:]) + 1) * sr / len(x)))
