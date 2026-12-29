# SPDX-License-Identifier: GPL-3.0-or-later
import math
import os
import struct
import sys
import wave

RATE = 44100
SCALE = 2.0
PICO_MAX = 0.70
QUEUE = 0.020

PROFILE = {
    "panel_open": [(523.25, 0.000, 0.080, 0.28, None), (783.99, 0.045, 0.120, 0.30, None)],
    "panel_close": [(783.99, 0.000, 0.070, 0.24, None), (523.25, 0.045, 0.100, 0.24, None)],
    "dock_click": [(466.16, 0.000, 0.075, 0.34, 783.99), (1046.5, 0.030, 0.070, 0.14, None)],
    "toggle": [(620.0, 0.000, 0.045, 0.28, 760.0)],
    "theme": [(523.25, 0.000, 0.140, 0.26, None), (783.99, 0.060, 0.180, 0.26, None),
             (987.77, 0.120, 0.240, 0.22, None)],
    "notif": [(880.0, 0.000, 0.100, 0.28, None), (1318.5, 0.065, 0.180, 0.24, None)],
    "hover": [(1046.5, 0.000, 0.025, 0.10, None)],
}

def tone(samples, f0, t0, dur, gain, f1):
    peak = gain * SCALE
    attack = min(0.012, dur * 0.25)
    n0 = int(round(t0 * RATE))
    n = int(round(dur * RATE))
    fade = int(0.004 * RATE)
    phase = 0.0
    for i in range(n):
        t = i / RATE
        f = f0 if f1 is None else f0 * (f1 / f0) ** (t / dur)
        if t < attack:
            env = peak * (t / attack)
        else:
            env = peak * (0.0001 / peak) ** ((t - attack) / max(1e-6, dur - attack))
        remainder = n - 1 - i
        if remainder < fade:
            env *= 0.5 - 0.5 * math.cos(math.pi * remainder / fade)
        samples[n0 + i] += env * math.sin(phase)
        phase += 2 * math.pi * f / RATE

def generate(label, tones):
    total = max(t0 + dur for _, t0, dur, _, _ in tones) + QUEUE
    samples = [0.0] * (int(round(total * RATE)) + 1)
    for f0, t0, dur, g, f1 in tones:
        tone(samples, f0, t0, dur, g, f1)
    peak = max(abs(m) for m in samples)
    if peak > PICO_MAX:
        samples = [m * PICO_MAX / peak for m in samples]
        peak = PICO_MAX
    integers = [int(round(m * 32767)) for m in samples]
    rms = math.sqrt(sum(m * m for m in samples) / len(samples))
    assert peak > 0.05, f"{label}: peak {peak:.3f} excess under (muted)"
    assert max(abs(e) for e in integers) < 32767, f"{label}: satura"
    assert abs(integers[0]) <= 1 and abs(integers[-1]) <= 1, f"{label}: does not start and end at 0"
    return integers, peak, rms

def main():
    outputName = sys.argv[1]
    os.makedirs(outputName, exist_ok=True)
    for label, tones in PROFILE.items():
        integers, peak, rms = generate(label, tones)
        path = os.path.join(outputName, label + ".wav")
        with wave.open(path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(struct.pack("<%dh" % len(integers), *integers))
        print(f"{label}.wav  {len(integers) / RATE * 1000:.0f} ms  peak {peak:.2f}  rms {rms:.3f}")

if __name__ == "__main__":
    main()
