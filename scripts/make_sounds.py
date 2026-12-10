#!/usr/bin/env python3
import math
import random
import statistics
import struct
import sys
import wave
from pathlib import Path

RATE = 44100


def envelope(t, attack, decay):
    rise = min(t / attack, 1.0) if attack > 0 else 1.0
    return rise * math.exp(-t / decay)


def taper(i, count, portion=0.25):
    edge = count * (1 - portion)
    return 1.0 if i < edge else 0.5 + 0.5 * math.cos(math.pi * (i - edge) / (count - edge))


def tone(freq, duration, attack=0.004, decay=0.18, partials=((1, 1.0),), start=0.0, glide=0.0):
    count = int(max(duration, attack + decay * 5.5) * RATE)
    samples = [0.0] * (int(start * RATE) + count)
    phases = [0.0] * len(partials)
    for i in range(count):
        t = i / RATE
        f = freq * (1 + glide * min(t / duration, 1.0))
        value = 0.0
        for index, (ratio, gain) in enumerate(partials):
            phases[index] += 2 * math.pi * f * ratio / RATE
            value += gain * math.sin(phases[index])
        samples[int(start * RATE) + i] = value * envelope(t, attack, decay) * taper(i, count)
    return samples


def mix(*layers):
    length = max(len(layer) for layer in layers)
    out = [0.0] * length
    for layer in layers:
        for i, value in enumerate(layer):
            out[i] += value
    return out


def trim(samples, floor=-54):
    peak = max(abs(s) for s in samples) or 1.0
    limit = peak * 10 ** (floor / 20)
    end = max(i for i, s in enumerate(samples) if abs(s) > limit) + 1
    samples = samples[:end]
    count = len(samples)
    return [s * taper(i, count, 0.2) for i, s in enumerate(samples)]


def finish(samples):
    samples = trim(samples)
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


def voice(freq, duration, attack=0.01, decay=0.3, partials=((1, 1.0),), start=0.0, gain=1.0, bend=0.0, settle=0.03, detune=0.0):
    count = int(max(duration, attack + decay * 5.5) * RATE)
    offset = int(start * RATE)
    spread = (1 - detune, 1 + detune) if detune else (1.0,)
    phases = [0.0] * (len(partials) * len(spread))
    samples = [0.0] * (offset + count)
    for i in range(count):
        t = i / RATE
        f = freq * (1 + bend * math.exp(-t / settle))
        rise = 0.5 - 0.5 * math.cos(math.pi * min(t / attack, 1.0))
        fall = taper(i, count)
        value = 0.0
        slot = 0
        for ratio, weight in partials:
            strength = weight * math.exp(-t * math.sqrt(ratio) / decay)
            for width in spread:
                phases[slot] += 2 * math.pi * f * ratio * width / RATE
                value += strength * math.sin(phases[slot])
                slot += 1
        samples[offset + i] = gain * rise * fall * value / len(spread)
    return samples


def space(samples, wet=0.1, size=0.72, damp=0.35, tail=0.6):
    dry = samples + [0.0] * int(tail * RATE)
    room = [0.0] * len(dry)
    combs = (1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617)
    for delay in combs:
        line = [0.0] * delay
        store = 0.0
        for i, value in enumerate(dry):
            echo = line[i % delay]
            store = echo * (1 - damp) + store * damp
            line[i % delay] = value + store * size
            room[i] += echo
    for delay in (556, 441, 341):
        line = [0.0] * delay
        for i, value in enumerate(room):
            held = line[i % delay]
            room[i] = held - value
            line[i % delay] = value + held * 0.5
    return [d + r * wet / len(combs) for d, r in zip(dry, room)]


def presence(samples):
    lift = 10 ** (4 / 40)
    w = 2 * math.pi * 1500 / RATE
    c = math.cos(w)
    root = 2 * math.sqrt(lift) * math.sin(w) / math.sqrt(2)
    a0 = (lift + 1) - (lift - 1) * c + root
    b0 = lift * ((lift + 1) + (lift - 1) * c + root) / a0
    b1 = -2 * lift * ((lift - 1) + (lift + 1) * c) / a0
    b2 = lift * ((lift + 1) + (lift - 1) * c - root) / a0
    a1 = 2 * ((lift - 1) - (lift + 1) * c) / a0
    a2 = ((lift + 1) - (lift - 1) * c - root) / a0
    out = []
    x1 = x2 = y1 = y2 = 0.0
    for x in samples:
        y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, x, y1, y
        out.append(y)
    return out


def loudness(samples, window=0.2):
    energy = [s * s for s in presence(samples)]
    span = min(int(window * RATE), len(energy))
    total = sum(energy[:span])
    best = total
    for i in range(span, len(energy)):
        total += energy[i] - energy[i - span]
        best = max(best, total)
    return 10 * math.log10(best / span)


def level(samples, target, ceiling=0.85):
    samples = trim(samples)
    gain = min(10 ** ((target - loudness(samples)) / 20), ceiling / max(abs(s) for s in samples))
    return [s * gain for s in samples]


def bloom():
    warm = ((1, 1.0), (2, 0.32), (3, 0.12), (4, 0.05))
    chord = (349.23, 440.0, 523.25, 659.25)
    notes = [
        voice(f, 0.95 - 0.07 * k, attack=0.045, decay=0.42, partials=warm, start=0.075 * k, gain=1.0 - 0.1 * k, detune=0.0018)
        for k, f in enumerate(chord)
    ]
    return space(mix(*notes), wet=0.1, tail=0.6)


def dew():
    drop = ((1, 1.0), (2, 0.1), (3, 0.025))
    return space(voice(1174.66, 0.42, attack=0.0025, decay=0.085, partials=drop, bend=-0.2, settle=0.02), wet=0.11, tail=0.6)


def lumen():
    bell = ((1, 1.0), (2, 0.18), (3.01, 0.05), (4.2, 0.03))
    stars = ((1318.51, 0.0, 0.9), (1760.0, 0.065, 0.75), (2217.46, 0.13, 0.55), (1975.53, 0.21, 0.6))
    notes = [voice(f, 0.7, attack=0.006, decay=0.24, partials=bell, start=s, gain=g, detune=0.0012) for f, s, g in stars]
    return space(mix(*notes), wet=0.11, tail=0.6)


def halt():
    round_tone = ((1, 1.0), (2, 0.28), (3, 0.09), (4, 0.03))
    return space(
        mix(
            voice(659.25, 0.42, attack=0.012, decay=0.17, partials=round_tone),
            voice(523.25, 0.6, attack=0.012, decay=0.24, partials=round_tone, start=0.2, gain=0.9),
        ),
        wet=0.09,
        tail=0.6,
    )


def crest():
    mallet = ((1, 1.0), (2, 0.3), (3, 0.1), (4, 0.04))
    return space(
        mix(
            voice(698.46, 0.3, attack=0.006, decay=0.12, partials=mallet, gain=0.8),
            voice(932.33, 0.75, attack=0.006, decay=0.3, partials=mallet, start=0.13),
            voice(466.16, 0.75, attack=0.012, decay=0.32, partials=mallet, start=0.13, gain=0.38),
            voice(1174.66, 0.7, attack=0.01, decay=0.26, partials=mallet, start=0.15, gain=0.32),
        ),
        wet=0.09,
        tail=0.6,
    )


CLASSIC = {"spark": spark, "drift": drift, "pulse": pulse, "glass": glass, "hum": hum}
FRESH = {"bloom": bloom, "dew": dew, "lumen": lumen, "halt": halt, "crest": crest}


def write(path, samples):
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Voltie/Resources/Sounds")
    out.mkdir(parents=True, exist_ok=True)
    sounds = {name: finish(build()) for name, build in CLASSIC.items()}
    target = statistics.median(loudness(samples) for samples in sounds.values())
    sounds.update({name: level(build(), target) for name, build in FRESH.items()})
    for name, samples in sounds.items():
        write(out / f"{name}.wav", samples)
        print(f"wrote {out / name}.wav")


if __name__ == "__main__":
    main()
