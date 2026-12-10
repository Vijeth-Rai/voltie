#!/usr/bin/env python3
import math
import random
import struct
import sys
import wave
from pathlib import Path

RATE = 44100


def envelope(t, attack, decay):
    rise = min(t / attack, 1.0) if attack > 0 else 1.0
    return rise * math.exp(-t / decay)


def tone(freq, duration, attack=0.004, decay=0.18, partials=((1, 1.0),), start=0.0, glide=0.0):
    samples = [0.0] * int((start + duration) * RATE)
    phases = [0.0] * len(partials)
    for i in range(int(duration * RATE)):
        t = i / RATE
        f = freq * (1 + glide * t / duration)
        value = 0.0
        for index, (ratio, gain) in enumerate(partials):
            phases[index] += 2 * math.pi * f * ratio / RATE
            value += gain * math.sin(phases[index])
        samples[int(start * RATE) + i] = value * envelope(t, attack, decay)
    return samples


def mix(*layers):
    length = max(len(layer) for layer in layers)
    out = [0.0] * length
    for layer in layers:
        for i, value in enumerate(layer):
            out[i] += value
    return out


def finish(samples, tail=0.02):
    fade = int(tail * RATE)
    for i in range(fade):
        samples[-1 - i] *= i / fade
    peak = max(abs(s) for s in samples) or 1.0
    return [s / peak * 0.7 for s in samples]


def spark():
    bright = ((1, 1.0), (2, 0.25), (3, 0.08))
    return mix(
        tone(659.25, 0.30, decay=0.12, partials=bright),
        tone(987.77, 0.42, decay=0.16, partials=bright, start=0.07),
        tone(1318.5, 0.36, decay=0.12, partials=((1, 0.5),), start=0.13),
    )


def drift():
    soft = ((1, 1.0), (2, 0.12))
    return mix(
        tone(783.99, 0.34, attack=0.01, decay=0.16, partials=soft, glide=-0.04),
        tone(587.33, 0.48, attack=0.01, decay=0.2, partials=soft, start=0.12, glide=-0.05),
    )


def pulse():
    body = ((1, 1.0), (2, 0.35), (3, 0.1))
    return mix(
        tone(440.0, 0.16, attack=0.003, decay=0.06, partials=body),
        tone(440.0, 0.22, attack=0.003, decay=0.08, partials=body, start=0.17),
    )


def glass():
    bell = ((1, 1.0), (2.76, 0.4), (5.4, 0.18), (8.93, 0.06))
    return mix(
        tone(1046.5, 1.1, attack=0.002, decay=0.38, partials=bell),
        tone(1567.98, 0.9, attack=0.002, decay=0.3, partials=bell, start=0.09),
    )


def hum():
    warm = ((1, 1.0), (2, 0.3), (3, 0.12), (4, 0.05))
    voices = [tone(f, 0.9, attack=0.18, decay=0.5, partials=warm) for f in (261.63, 392.0, 659.25)]
    rng = random.Random(7)
    air = [rng.uniform(-1, 1) * 0.04 * envelope(i / RATE, 0.2, 0.3) for i in range(int(0.9 * RATE))]
    return mix(*voices, air)


def write(path, samples):
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Voltie/Resources/Sounds")
    out.mkdir(parents=True, exist_ok=True)
    for name, build in {"spark": spark, "drift": drift, "pulse": pulse, "glass": glass, "hum": hum}.items():
        write(out / f"{name}.wav", finish(build()))
        print(f"wrote {out / name}.wav")


if __name__ == "__main__":
    main()
