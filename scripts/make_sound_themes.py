#!/usr/bin/env python3
import io
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 48000
CEILING = 0.89
EVENTS = ("pluggedIn", "unplugged", "lowBattery", "chargeLimit")
NOTE = {
    "E3": 164.81, "B3": 246.94, "E4": 329.63, "G4": 392.00, "G#4": 415.30, "B4": 493.88,
    "D#5": 622.25, "E5": 659.26, "F#5": 739.99, "G5": 783.99, "G#5": 830.61, "B5": 987.77,
    "E6": 1318.51, "G#6": 1661.22, "B6": 1975.53, "E7": 2637.02,
}
rng = np.random.default_rng(11)


def frames(seconds):
    return int(round(seconds * SR))


def timeline(count):
    return np.arange(count) / SR


def cents(value):
    return 2 ** (value / 1200)


def silence(seconds=0.0):
    return np.zeros((frames(seconds), 2))


def taper(count, portion=0.25):
    size = max(int(count * portion), 1)
    curve = np.ones(count)
    curve[-size:] = 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, size))
    return curve


def envelope(count, attack, decay):
    t = timeline(count)
    rise = np.clip(t / attack, 0, 1) if attack > 0 else np.ones(count)
    rise = 0.5 - 0.5 * np.cos(np.pi * rise)
    return rise * np.exp(-np.maximum(t - attack, 0) / decay)


def place(target, signal, at=0.0, gain=1.0, pan=0.0):
    start = frames(at)
    end = start + len(signal)
    if end > len(target):
        target = np.concatenate([target, np.zeros((end - len(target), 2))])
    left = np.cos((pan + 1) * np.pi / 4) * np.sqrt(2)
    right = np.sin((pan + 1) * np.pi / 4) * np.sqrt(2)
    target[start:end, 0] += signal[:, 0] * gain * left
    target[start:end, 1] += signal[:, 1] * gain * right
    return target


def band(signal, low, high, soft=0.35):
    size = 1 << (len(signal) + 16384 - 1).bit_length()
    spectrum = np.fft.rfft(signal, n=size, axis=0)
    octaves = np.log2(np.maximum(np.fft.rfftfreq(size, 1 / SR), 1))
    shape = np.ones_like(octaves)
    if low:
        shape *= 1 / (1 + np.exp(-(octaves - np.log2(low)) / soft))
    if high:
        shape *= 1 / (1 + np.exp((octaves - np.log2(high)) / soft))
    shaped = spectrum * (shape[:, None] if spectrum.ndim == 2 else shape)
    return np.fft.irfft(shaped, n=size, axis=0)[: len(signal)]


def voice(freq, spec, attack=0.003, spread=0.9, bend=0.0, bend_time=0.04, tremolo=0.0):
    longest = max(decay for _, _, decay in spec)
    count = frames(attack + longest * 5.2)
    t = timeline(count)
    glide = 1 + bend * np.exp(-t / bend_time)
    out = np.zeros((count, 2))
    for ratio, amp, decay in spec:
        f = freq * ratio
        if f > 16000:
            continue
        shape = envelope(count, attack, decay)
        phase = rng.uniform(0, 2 * np.pi)
        for channel, detune in enumerate((cents(-spread), cents(spread))):
            out[:, channel] += amp * shape * np.sin(np.cumsum(2 * np.pi * f * detune * glide / SR) + phase)
    if tremolo:
        wobble = tremolo * np.sin(2 * np.pi * 4.6 * t)
        out[:, 0] *= 1 + wobble
        out[:, 1] *= 1 - wobble
    return out * taper(count)[:, None]


def noise_burst(seconds, low, high, decay):
    count = frames(seconds)
    burst = rng.standard_normal(count) * envelope(count, 0.0003, decay)
    burst = band(burst, low, high, 0.4) * taper(count, 0.4)
    return np.stack([burst, burst], axis=1)


def snap(tone=3200, body=150, level=1.0, drop=1.5):
    count = frames(0.09)
    t = timeline(count)
    click = noise_burst(0.09, tone * 0.6, tone * 1.8, 0.0011)[:, 0] * 1.4
    pitch = body * (1 + (drop - 1) * np.exp(-t / 0.006))
    thump = np.sin(np.cumsum(2 * np.pi * pitch / SR)) * envelope(count, 0.0006, 0.016)
    mono = (click + thump * 0.9) * taper(count, 0.5)
    return np.stack([mono, mono], axis=1) * level


def latch(level=1.0):
    out = place(silence(0.12), snap(3600, 170, 0.55), 0.0)
    return place(out, snap(2400, 120, 1.0, 1.8), 0.014) * level


def release(level=1.0):
    out = place(silence(0.12), snap(4200, 210, 0.8, 1.3), 0.0)
    return place(out, snap(5200, 260, 0.35, 1.2), 0.011) * level


def swoosh(seconds, start, end, level=1.0, width=0.5):
    count = frames(seconds)
    size, hop = 2048, 256
    noise = rng.standard_normal((count + size, 2))
    window = np.hanning(size)
    out = np.zeros((count + size, 2))
    octaves = np.log2(np.maximum(np.fft.rfftfreq(size, 1 / SR), 1))
    for offset in range(0, count, hop):
        eased = 0.5 - 0.5 * np.cos(np.pi * offset / max(count - 1, 1))
        center = np.log2(start) + (np.log2(end) - np.log2(start)) * eased
        shape = np.exp(-0.5 * ((octaves - center) / width) ** 2)
        chunk = noise[offset:offset + size] * window[:, None]
        out[offset:offset + size] += np.fft.irfft(np.fft.rfft(chunk, axis=0) * shape[:, None], n=size, axis=0) * window[:, None]
    swell = np.sin(np.pi * np.clip(timeline(count) / seconds, 0, 1)) ** 1.6
    return out[:count] * swell[:, None] * level * 0.35


def glide(seconds, start, end, gain=1.0):
    count = frames(seconds)
    t = timeline(count)
    freq = start * (end / start) ** (1 - (1 - t / seconds) ** 3)
    phase = np.cumsum(2 * np.pi * freq / SR)
    tone = np.sin(phase) + 0.12 * np.sin(3 * phase) + 0.04 * np.sin(5 * phase)
    shape = np.sin(np.pi * np.clip(t / seconds, 0, 1)) ** 0.9
    return np.stack([tone, tone], axis=1) * shape[:, None] * gain


def impulse(rt60, bright):
    count = frames(rt60 * 1.4)
    t = timeline(count)
    tail = np.zeros((count, 2))
    for low, high, factor in ((None, 700, 1.0), (700, 3500, 0.75), (3500, None, bright)):
        tail += band(rng.standard_normal((count, 2)), low, high, 0.25) * np.exp(-6.91 * t / (rt60 * factor))[:, None]
    tail *= envelope(count, 0.008, 1e6)[:, None] * taper(count, 0.3)[:, None]
    tail = np.concatenate([silence(0.014), tail])
    return tail / np.sqrt(np.sum(tail ** 2) / 2)


def reverb(dry, wet, rt60, bright=0.5):
    ir = impulse(rt60, bright)
    size = len(dry) + len(ir)
    fft = 1 << (size - 1).bit_length()
    out = np.zeros((size, 2))
    for channel in range(2):
        out[:, channel] = np.fft.irfft(np.fft.rfft(dry[:, channel], fft) * np.fft.rfft(ir[:, channel], fft), fft)[:size]
    return np.concatenate([dry, silence(len(ir) / SR)]) + band(out, 220, 9000, 0.4) * wet


GLASS = [(1, 1.0, 0.5), (2.0, 0.2, 0.3), (3.01, 0.07, 0.22), (4.17, 0.05, 0.14), (5.43, 0.03, 0.08), (7.12, 0.025, 0.016)]
FROST = [(1, 1.0, 0.42), (2.0, 0.1, 0.22), (2.76, 0.04, 0.12)]
MARIMBA = [(1, 1.0, 0.3), (3.93, 0.26, 0.06), (9.24, 0.05, 0.018)]
PLUCK = [(n, 1 / n ** 1.7, 0.55 / (1 + 0.55 * (n - 1))) for n in range(1, 11)]
BUBBLE = [(1, 1.0, 0.075), (2.0, 0.06, 0.03)]
PAD = [(1, 1.0, 0.6), (2, 0.08, 0.36), (3, 0.02, 0.24)]
KEYS = [(1, 1.0, 0.55), (2, 0.32, 0.28), (3, 0.08, 0.2), (4, 0.04, 0.12), (7.0, 0.16, 0.012)]


def glass(note, gain=1.0, spec=GLASS):
    return voice(NOTE[note], spec, attack=0.002) * gain


def wood(note, gain=1.0):
    freq = NOTE[note]
    body = voice(freq, MARIMBA, attack=0.0015, spread=0.5)
    return place(body, noise_burst(0.012, freq * 1.5, freq * 6, 0.0012), 0.0, 0.3) * gain


def pluck(note, gain=1.0, sub=0.3, decay=1.0):
    freq = NOTE[note]
    spec = [(ratio, amp, d * decay) for ratio, amp, d in PLUCK]
    body = voice(freq, spec, attack=0.004, spread=1.2)
    if sub:
        body = place(body, voice(freq / 2, [(1, sub, 0.16 * decay)], attack=0.004, spread=0))
    return body * gain


def bubble(note, gain=1.0, rising=True):
    return voice(NOTE[note], BUBBLE, attack=0.0015, spread=0.4, bend=-0.42 if rising else 0.32, bend_time=0.022) * gain


def pad(notes, gain=1.0, attack=0.09, decay=1.0):
    spec = [(ratio, amp, d * decay) for ratio, amp, d in PAD]
    out = silence()
    for note in notes:
        out = place(out, voice(NOTE[note], spec, attack=attack, spread=4))
    return out * gain / len(notes)


def keys(note, gain=1.0):
    return voice(NOTE[note], KEYS, attack=0.002, spread=1.5, tremolo=0.07) * gain


def chord(make, notes, at=0.0, gain=1.0, roll=0.0, spread=0.25):
    out = silence()
    for index, note in enumerate(notes):
        pan = (index / max(len(notes) - 1, 1) - 0.5) * 2 * spread
        out = place(out, make(note), at + index * roll, gain / np.sqrt(len(notes)), pan)
    return out


def crystal_pluggedIn():
    out = place(silence(), latch(0.16))
    out = place(out, swoosh(0.22, 900, 5200, 0.45))
    out = place(out, glass("E5", 0.8), 0.07, pan=-0.12)
    out = place(out, glass("B5", 0.72), 0.17, pan=0.12)
    out = place(out, glass("E6", 0.14, FROST), 0.17, pan=0.3)
    return reverb(out, 0.24, 1.2, 0.55)


def crystal_unplugged():
    out = place(silence(), release(0.13))
    out = place(out, swoosh(0.22, 4200, 900, 0.3))
    out = place(out, glass("B5", 0.62, FROST), 0.05, pan=0.12)
    out = place(out, glass("E5", 0.72, FROST), 0.16, pan=-0.12)
    return reverb(out, 0.22, 1.1, 0.4)


def crystal_lowBattery():
    out = place(silence(), glass("G5", 0.7, FROST), 0.0, pan=0.1)
    out = place(out, glass("E5", 0.75, FROST), 0.18, pan=-0.1)
    out = place(out, glass("G5", 0.3, FROST), 0.56, pan=0.15)
    out = place(out, glass("E5", 0.32, FROST), 0.74, pan=-0.15)
    return reverb(out, 0.22, 1.1, 0.4)


def crystal_chargeLimit():
    out = chord(lambda n: glass(n), ["E5", "G#5", "B5", "E6"], 0.0, 1.0, 0.085, 0.3)
    out = place(out, pad(["E4", "B4", "G#5"], 0.5, 0.16, 0.9), 0.22)
    out = place(out, glass("B6", 0.08, FROST), 0.36, pan=0.4)
    out = place(out, glass("E7", 0.05, FROST), 0.44, pan=-0.4)
    return reverb(out, 0.26, 1.4, 0.6)


def pebble_pluggedIn():
    out = place(silence(), latch(0.5))
    out = place(out, wood("E4", 0.85), 0.045, pan=-0.1)
    return reverb(place(out, wood("B4", 0.78), 0.125, pan=0.1), 0.12, 0.6, 0.4)


def pebble_unplugged():
    out = place(silence(), release(0.42))
    out = place(out, wood("B4", 0.7), 0.03, pan=0.1)
    return reverb(place(out, wood("E4", 0.8), 0.115, pan=-0.1), 0.12, 0.6, 0.35)


def pebble_lowBattery():
    out = place(silence(), wood("G4", 0.8), 0.0, pan=0.08)
    out = place(out, wood("E4", 0.85), 0.15, pan=-0.08)
    out = place(out, wood("G4", 0.34), 0.5, pan=0.12)
    out = place(out, wood("E4", 0.36), 0.65, pan=-0.12)
    return reverb(out, 0.12, 0.6, 0.35)


def pebble_chargeLimit():
    out = chord(lambda n: wood(n), ["E4", "G#4", "B4", "E5"], 0.0, 1.3, 0.07, 0.3)
    out = place(out, wood("B5", 0.28), 0.3, pan=0.25)
    out = place(out, wood("E5", 0.34), 0.3, pan=-0.25)
    return reverb(out, 0.14, 0.8, 0.4)


def pulse_pluggedIn():
    out = place(silence(), glide(0.24, NOTE["E3"], NOTE["E4"], 0.3))
    out = place(out, swoosh(0.26, 500, 3800, 0.42))
    out = place(out, snap(1800, 90, 0.45, 2.2), 0.22)
    out = place(out, chord(lambda n: pluck(n), ["E4", "B4", "E5"], 0.0, 1.0, 0.012, 0.3), 0.22)
    return reverb(out, 0.18, 1.0, 0.5)


def pulse_unplugged():
    out = place(silence(), chord(lambda n: pluck(n, 1.0, 0.25, 0.6), ["E5", "B4"], 0.0, 0.8, 0.0, 0.25))
    out = place(out, glide(0.36, NOTE["E4"], NOTE["E3"], 0.28), 0.06)
    out = place(out, swoosh(0.32, 3200, 450, 0.28), 0.04)
    return reverb(out, 0.18, 1.0, 0.45)


def pulse_lowBattery():
    out = silence()
    for at, gain in ((0.0, 0.8), (0.5, 0.36)):
        out = place(out, pluck("G4", gain, 0.4, 0.55), at, pan=0.08)
        out = place(out, pluck("E4", gain, 0.45, 0.6), at + 0.17, pan=-0.08)
    return reverb(out, 0.16, 0.9, 0.4)


def pulse_chargeLimit():
    out = place(silence(), swoosh(0.4, 700, 4800, 0.3, 0.7))
    out = place(out, chord(lambda n: pluck(n, 1.0, 0.2, 1.1), ["E4", "G#4", "B4", "E5"], 0.0, 1.1, 0.08, 0.3), 0.05)
    out = place(out, pad(["E4", "G#4", "B4", "E5"], 0.5, 0.2, 1.0), 0.3)
    out = place(out, glass("E6", 0.07, FROST), 0.38, pan=0.35)
    return reverb(out, 0.22, 1.3, 0.55)


def bubble_pluggedIn():
    out = place(silence(), bubble("E5", 0.85), 0.0, pan=-0.15)
    out = place(out, bubble("B5", 0.8), 0.085, pan=0.1)
    out = place(out, bubble("E6", 0.45), 0.165, pan=0.25)
    return reverb(out, 0.2, 0.7, 0.5)


def bubble_unplugged():
    out = place(silence(), bubble("B5", 0.75, False), 0.0, pan=0.12)
    out = place(out, bubble("E5", 0.85, False), 0.11, pan=-0.12)
    return reverb(out, 0.2, 0.7, 0.45)


def bubble_lowBattery():
    out = place(silence(), bubble("G5", 0.8, False), 0.0, pan=0.1)
    out = place(out, bubble("E5", 0.85, False), 0.15, pan=-0.1)
    out = place(out, bubble("G5", 0.34, False), 0.5, pan=0.15)
    out = place(out, bubble("E5", 0.36, False), 0.65, pan=-0.15)
    return reverb(out, 0.2, 0.7, 0.45)


def bubble_chargeLimit():
    out = chord(lambda n: bubble(n), ["E5", "G#5", "B5", "E6", "G#6"], 0.0, 1.5, 0.065, 0.35)
    out = place(out, glass("B5", 0.16, FROST), 0.3, pan=0.2)
    out = place(out, glass("E6", 0.1, FROST), 0.3, pan=-0.2)
    return reverb(out, 0.24, 1.0, 0.55)


def mist_pluggedIn():
    out = place(silence(), swoosh(0.34, 600, 4200, 0.4, 0.7))
    out = place(out, pad(["E4", "B4"], 0.75, 0.07, 0.8), 0.02)
    out = place(out, pad(["G#5", "E5"], 0.6, 0.08, 0.85), 0.13)
    return reverb(out, 0.3, 1.5, 0.5)


def mist_unplugged():
    out = place(silence(), swoosh(0.34, 3600, 500, 0.32, 0.7))
    out = place(out, pad(["E5", "B4"], 0.62, 0.07, 0.55), 0.0)
    out = place(out, pad(["B3", "E4"], 0.7, 0.08, 0.75), 0.13)
    return reverb(out, 0.28, 1.4, 0.4)


def mist_lowBattery():
    out = place(silence(), pad(["G4", "E5"], 0.7, 0.06, 0.45), 0.0)
    out = place(out, pad(["E4", "B4"], 0.75, 0.06, 0.5), 0.2)
    out = place(out, pad(["G4", "E5"], 0.3, 0.06, 0.4), 0.62)
    out = place(out, pad(["E4", "B4"], 0.32, 0.06, 0.45), 0.82)
    return reverb(out, 0.26, 1.3, 0.4)


def mist_chargeLimit():
    out = place(silence(), swoosh(0.5, 700, 5200, 0.3, 0.8))
    out = place(out, pad(["E4", "B4", "F#5", "G#5"], 0.95, 0.1, 1.0), 0.02)
    out = place(out, chord(lambda n: glass(n, 1.0, FROST), ["B5", "E6", "G#6"], 0.0, 0.22, 0.09, 0.4), 0.16)
    return reverb(out, 0.32, 1.6, 0.55)


def velvet_pluggedIn():
    out = chord(keys, ["E4", "B4"], 0.0, 0.85, 0.0, 0.2)
    out = place(out, chord(keys, ["G#4", "E5"], 0.0, 0.8, 0.0, 0.25), 0.12)
    return reverb(out, 0.2, 1.1, 0.45)


def velvet_unplugged():
    out = chord(keys, ["G#4", "E5"], 0.0, 0.72, 0.0, 0.25)
    out = place(out, chord(keys, ["E4", "B4"], 0.0, 0.8, 0.0, 0.2), 0.12)
    return reverb(out, 0.2, 1.1, 0.4)


def velvet_lowBattery():
    out = place(silence(), keys("G4", 0.8), 0.0, pan=0.08)
    out = place(out, keys("E4", 0.85), 0.18, pan=-0.08)
    out = place(out, keys("G4", 0.32), 0.56, pan=0.12)
    out = place(out, keys("E4", 0.34), 0.74, pan=-0.12)
    return reverb(out, 0.2, 1.1, 0.4)


def velvet_chargeLimit():
    out = chord(keys, ["E4", "G#4", "B4", "D#5", "F#5"], 0.0, 1.2, 0.05, 0.35)
    return reverb(out, 0.24, 1.3, 0.5)


THEMES = ("crystal", "pebble", "pulse", "bubble", "mist", "velvet")


def finish(signal, floor=-54):
    signal = band(signal, 70, None, 0.3)
    level = np.abs(signal).max(axis=1)
    above = np.where(level > level.max() * 10 ** (floor / 20))[0]
    signal = signal[: above[-1] + 1] if len(above) else signal
    signal = signal * taper(len(signal), 0.2)[:, None]
    signal[: frames(0.001)] *= np.linspace(0, 1, frames(0.001))[:, None]
    return signal


def loudness(signal, window=0.3):
    weighted = band(signal, 120, None, 0.5)
    weighted = weighted + band(weighted, 1500, None, 0.6) * 0.6
    size = min(frames(window), len(signal))
    power = np.convolve((weighted ** 2).mean(axis=1), np.ones(size) / size, mode="valid")
    return 10 * np.log10(power.max() + 1e-12)


def headroom(signal):
    return loudness(signal) + 20 * np.log10(CEILING / np.abs(signal).max())


def render(target=None):
    module = sys.modules[__name__]
    sounds = {theme: {event: finish(getattr(module, f"{theme}_{event}")()) for event in EVENTS} for theme in THEMES}
    level = min(headroom(signal) for group in sounds.values() for signal in group.values())
    level = min(level, target) if target is not None else level
    return {theme: {event: signal * 10 ** ((level - loudness(signal)) / 20) for event, signal in group.items()} for theme, group in sounds.items()}, level


def wav_bytes(signal):
    dither = (rng.random(signal.shape) - rng.random(signal.shape)) / 32768
    data = np.clip(np.round((signal + dither) * 32767), -32768, 32767).astype("<i2")
    buffer = io.BytesIO()
    with wave.open(buffer, "wb") as file:
        file.setnchannels(2)
        file.setsampwidth(2)
        file.setframerate(SR)
        file.writeframes(data.tobytes())
    return buffer.getvalue()


def read(path):
    with wave.open(str(path)) as file:
        raw = np.frombuffer(file.readframes(file.getnframes()), dtype="<i2").astype(float) / 32768
        channels, rate = file.getnchannels(), file.getframerate()
    raw = raw.reshape(-1, channels)
    raw = np.repeat(raw, 2, axis=1) if channels == 1 else raw
    if rate != SR:
        positions = np.arange(0, len(raw), rate / SR)
        raw = np.stack([np.interp(positions, np.arange(len(raw)), raw[:, c]) for c in range(2)], axis=1)
    return raw


def classic_level(directory):
    return float(np.median([loudness(read(path)) for path in directory.glob("*.wav")]))


def main():
    directory = Path(__file__).resolve().parent.parent / "Voltie" / "Resources" / "Sounds"
    sounds, level = render(classic_level(directory))
    with tempfile.TemporaryDirectory() as scratch:
        for theme, group in sounds.items():
            for event, signal in group.items():
                source = Path(scratch) / f"{theme}-{event}.wav"
                source.write_bytes(wav_bytes(signal))
                target = directory / f"{theme}-{event}.m4a"
                subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "192000", "-q", "127", str(source), str(target)], check=True)
                print(f"{target.name:28s} {len(signal) / SR:4.2f}s")
    print(f"loudness {level:.1f}")


if __name__ == "__main__":
    main()
