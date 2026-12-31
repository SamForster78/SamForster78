#!/usr/bin/env python3
"""Makes the four game sounds (no samples, so nothing to license)."""
import math, pathlib, struct, wave

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "Spelloop" / "Sounds"

def notes(seq, gain=0.32):
    """seq: (start seconds, frequency, length). A soft marimba-like tone."""
    total = max(s + l for s, _, l in seq) + 0.05
    buf = [0.0] * int(total * RATE)
    for start, freq, length in seq:
        for i in range(int(length * RATE)):
            t = i / RATE
            env = min(t / 0.004, 1) * math.exp(-5.5 * t / length)
            tone = math.sin(2 * math.pi * freq * t) + 0.28 * math.sin(8 * math.pi * freq * t) * math.exp(-18 * t)
            buf[int(start * RATE) + i] += gain * env * tone
    return buf

def save(name, buf):
    OUT.mkdir(exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32000)) for v in buf))

save("found", notes([(0, 659.3, 0.25), (0.08, 987.8, 0.4)]))
save("miss", notes([(0, 246.9, 0.22)], 0.25))
save("win", notes([(0, 523.3, 0.4), (0.11, 659.3, 0.4), (0.22, 784.0, 0.4), (0.33, 1046.5, 0.8)]))
save("timeup", notes([(0, 440, 0.35), (0.2, 349.2, 0.6)], 0.28))
