#!/usr/bin/env python3
"""Makes every sound in audio/ from nothing (numpy only): no recordings, no samples, nothing to license.
Run from the project's root:  python3 tools/make_sounds.py   (needs numpy and ffmpeg)
Levels are set here, file by file, so the game plays everything at its own volume."""
import os, subprocess, sys, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(12)
SFX, AMB = "audio/sfx", "audio/ambience"

def n(s): return int(round(s * SR))
def t(s): return np.arange(n(s)) / SR
def silence(s): return np.zeros(n(s))

def band(x, lo, hi, soft=0.35):
    """Band-pass in the frequency domain; on noise the result wraps round, so loops have no seam."""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-9
    m = 1 / (1 + (lo / f) ** (2 / soft)) / (1 + (f / hi) ** (2 / soft))
    return np.fft.irfft(np.fft.rfft(x) * m, len(x))

def noise(s, lo, hi):
    x = band(rng.standard_normal(n(s)), lo, hi)
    return x / (np.std(x) + 1e-9) * 0.3

def hit(s, attack, decay):
    x = t(s)
    return np.minimum(1, x / max(attack, 1e-4)) * np.exp(-np.maximum(0, x - attack) / decay)

def bump(s, peak=0.5, power=2.0):
    """Rises and falls: for things that pass by."""
    x = np.linspace(0, 1, n(s))
    y = np.where(x < peak, x / peak, (1 - x) / (1 - peak))
    return np.sin(np.clip(y, 0, 1) * np.pi / 2) ** power

def ring(s, freqs, decays, amps):
    x = t(s)
    out = sum(a * np.sin(2 * np.pi * f * x + rng.uniform(0, 6)) * np.exp(-x / d) for f, d, a in zip(freqs, decays, amps))
    return out * np.minimum(1, x / 0.002)

def thump(s, f0, f1, decay):
    x = t(s)
    f = f1 + (f0 - f1) * np.exp(-x / (decay * 0.5))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-x / decay) * np.minimum(1, x / 0.003)

def sweep(s, f0, f1, width=0.5):
    """Air moving: noise whose band slides from f0 to f1."""
    out, steps, L = np.zeros(n(s)), 14, n(s)
    src = rng.standard_normal(L)
    for k in range(steps):
        c = f0 * (f1 / f0) ** (k / (steps - 1))
        w = np.clip(1 - np.abs(np.linspace(0, steps - 1, L) - k), 0, 1)
        y = band(src, c * (1 - width), c * (1 + width))
        out += y / (np.std(y) + 1e-9) * w
    return out * 0.3

def add(base, x, at, gain=1.0, wrap=False):
    i = n(at)
    if wrap:
        idx = (np.arange(len(x)) + i) % len(base)
        np.add.at(base, idx, x * gain)
    else:
        e = min(len(base), i + len(x))
        if e > i:
            base[i:e] += x[:e - i] * gain
    return base

def room(x, secs, mix, bright=3500, wrap=False):
    """Stone-hall echo."""
    ir = band(rng.standard_normal(n(secs)), 150, bright) * np.exp(-t(secs) / (secs / 5))
    ir /= np.sqrt(np.sum(ir ** 2))
    if wrap:
        wet = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir, len(x)), len(x))
        return x + wet * mix
    L = len(x) + len(ir)
    wet = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(ir, L), L)
    return np.pad(x, (0, len(ir))) + wet * mix

def ticks(s, count, lo, hi, when=lambda u: u, dec=0.004):
    out = silence(s)
    for _ in range(count):
        d = rng.uniform(0.5, 2) * dec
        add(out, noise(0.05, lo, hi) * hit(0.05, 0.0005, d), when(rng.random()) * (s - 0.06), rng.uniform(0.2, 1))
    return out

def page(s=0.28, lo=1400, hi=7500):
    """Paper: two soft strokes of rough noise with a crackle in it."""
    x = noise(s, lo, hi) * (0.6 * bump(s, 0.3) + 0.5 * np.roll(bump(s, 0.5, 4), n(s * 0.22)))
    grain = band(rng.standard_normal(n(s)), 20, 90)
    return x * (1 + 0.8 * grain / np.max(np.abs(grain))) + ticks(s, 14, 2500, 9000, dec=0.002) * 0.4 * bump(s, 0.4)

def creak(s, f0, f1):
    x = np.linspace(0, 1, n(s))
    f = f0 + (f1 - f0) * x + 12 * np.sin(2 * np.pi * 3.1 * x)
    pulse = np.maximum(0, np.sin(2 * np.pi * np.cumsum(f) / SR)) ** 12
    return band(pulse * (0.7 + 0.3 * rng.standard_normal(n(s))), 300, 2600) * bump(s, 0.4) * 3

def fade(x, a=0.003, b=0.02):
    x = x.copy()
    x[:n(a)] *= np.linspace(0, 1, n(a))
    x[-n(b):] *= np.linspace(1, 0, n(b))
    return x

def save(name, x, peak):
    os.makedirs(SFX, exist_ok=True)
    x = fade(x)
    x = x / np.max(np.abs(x)) * 10 ** (peak / 20)
    with wave.open(f"{SFX}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())

def loop(name, x, rms, folder=AMB):
    """A seamless loop, as ogg. Level by loudness above 200 Hz: a phone's speaker plays little below that."""
    os.makedirs(folder, exist_ok=True)
    x = band(x, 75, 14000)
    x = x / np.std(band(x, 200, 9000)) * 10 ** (rms / 20)
    x = np.tanh(x * 1.2) / 1.2
    p = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
        "-c:a", "libvorbis", "-q:a", "2", f"{folder}/{name}.ogg"], input=x.astype("<f4").tobytes())
    if p.returncode: sys.exit("ffmpeg failed on " + name)

# ------------------------------------------------------------------ the Wanderer
def wanderer():
    for i in range(4):
        s = noise(0.16, 800, 4200) * hit(0.16, 0.001, 0.012) + 0.7 * thump(0.16, 150, 85, 0.022)
        add(s, noise(0.06, 1800, 6000) * hit(0.06, 0.008, 0.012), 0.035, 0.25)
        save(f"step_stone{i + 1}", room(s * rng.uniform(0.85, 1), 0.35, 0.25), -17)
        f = rng.uniform(0.92, 1.1)
        w = ring(0.18, [165 * f, 298 * f, 505 * f, 890 * f], [0.045, 0.03, 0.018, 0.01], [1, 0.6, 0.35, 0.2])
        w += noise(0.18, 600, 3000) * hit(0.18, 0.001, 0.01) * 0.8
        save(f"step_wood{i + 1}", room(w, 0.25, 0.15), -16)
    s = sweep(0.24, 500, 1700) * bump(0.24, 0.35) + 0.5 * np.pad(thump(0.1, 170, 90, 0.03), (0, n(0.24) - n(0.1)))
    save("jump", s, -16)
    s = thump(0.3, 130, 60, 0.05) + noise(0.3, 500, 3500) * hit(0.3, 0.002, 0.025) * 0.7
    save("land", room(s, 0.4, 0.25), -13)
    s = thump(0.6, 120, 42, 0.12) * 1.3 + noise(0.6, 250, 3200) * hit(0.6, 0.002, 0.05) + ticks(0.6, 22, 1200, 6000, lambda u: 0.05 + u * u * 0.8) * 0.5
    save("land_hard", room(s, 0.8, 0.4), -8)
    s = noise(0.22, 1200, 5500) * hit(0.22, 0.01, 0.06) * (1 + 0.6 * np.sign(np.sin(2 * np.pi * 55 * t(0.22))))
    save("skid", s, -21)
    s = sweep(0.42, 600, 2600, 0.6) * bump(0.42, 0.2) + 0.6 * sweep(0.42, 2800, 1200) * bump(0.42, 0.35, 3)
    s *= 1 + 0.45 * np.sin(2 * np.pi * 31 * t(0.42))
    save("dash", room(s + 0.5 * np.pad(thump(0.2, 140, 60, 0.06), (0, n(0.42) - n(0.2))), 0.5, 0.25), -11)
    for i in range(3):
        k = 1 + 0.12 * (i - 1)
        s = sweep(0.26, 3400 * k, 900 * k, 0.45) * bump(0.26, 0.3, 2.5)
        s += ring(0.26, [2350 * k, 3720 * k], [0.05, 0.03], [0.05, 0.03]) * bump(0.26, 0.4)
        save(f"slash{i + 1}", room(s, 0.35, 0.18), -13)
    s = ring(1.3, [587, 1177, 1768, 2490, 3310], [0.5, 0.34, 0.2, 0.12, 0.07], [1, 0.5, 0.32, 0.2, 0.12]) + 0.8 * np.pad(thump(0.15, 220, 90, 0.04), (0, n(1.3) - n(0.15)))
    save("pogo", room(s, 1.2, 0.35), -10)

# ------------------------------------------------------------------ the library's machinery and secrets
def world():
    s = silence(0.7)
    add(s, creak(0.3, 90, 150), 0, 0.5)
    add(s, ring(0.3, [310, 620, 1130, 1890], [0.07, 0.05, 0.03, 0.02], [1, 0.6, 0.4, 0.3]) + thump(0.3, 160, 70, 0.05), 0.27)
    save("lever", room(s, 0.7, 0.3), -9)
    s = noise(1.0, 60, 420) * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 13 * t(1.0)))) * bump(1.0, 0.5, 0.7) + ticks(1.0, 40, 400, 2500) * 0.6
    s = np.pad(s, (0, n(0.4)))
    add(s, thump(0.4, 100, 40, 0.1) * 1.2, 0.95)
    save("gate", room(s, 0.8, 0.35), -10)
    s = silence(1.3)
    for k, f in enumerate([880, 1318.5, 1760]):
        add(s, ring(1.0, [f, f * 2.01, f * 3.02], [0.32, 0.16, 0.07], [1, 0.25, 0.1]), 0.075 * k, 0.8)
    add(s, page(0.25), 0, 0.5)
    save("pickup", room(s, 1.2, 0.4), -11)
    s = silence(2.4)
    for k, f in enumerate([293.7, 440, 587.3, 740, 880, 1174.7]):
        add(s, ring(1.8, [f, f * 2.003, f * 3.01], [0.7, 0.35, 0.15], [1, 0.3, 0.12]), 0.13 * k, 0.6)
    s += sweep(2.4, 2500, 7000) * bump(2.4, 0.35) * 0.05
    save("secret", room(s, 2.4, 0.6), -9)
    s = ticks(1.2, 60, 300, 4500, lambda u: u ** 0.6, 0.006) + noise(1.2, 50, 300) * np.linspace(0, 1, n(1.2)) ** 2 * 0.8
    s += ring(1.2, [1480, 2220, 2960], [9, 9, 9], [0.05, 0.04, 0.03]) * np.linspace(0, 1, n(1.2)) ** 2
    save("seal_crack", room(s, 0.7, 0.35), -10)
    s = np.pad(thump(0.9, 110, 32, 0.25) * 1.5 + noise(0.9, 120, 3500) * hit(0.9, 0.002, 0.12), (0, n(1.3)))
    s += ticks(2.2, 130, 500, 6000, lambda u: u * u * 0.85, 0.006) * 0.8
    for k, f in enumerate([440, 659.3, 880, 1318.5]):
        add(s, ring(1.6, [f, f * 2.01], [0.7, 0.3], [1, 0.25]), 0.12 + 0.07 * k, 0.22)
    save("seal_break", room(s, 2.0, 0.5), -5)
    s = np.pad(thump(0.7, 120, 36, 0.18) * 1.4 + noise(0.7, 150, 3000) * hit(0.7, 0.002, 0.09), (0, n(0.9)))
    s += ticks(1.6, 110, 400, 5000, lambda u: u * u, 0.007)
    save("floor_break", room(s, 1.2, 0.4), -6)
    s = silence(1.6)
    for _ in range(26):
        add(s, page(rng.uniform(0.12, 0.3)), rng.random() ** 1.7 * 1.25, rng.uniform(0.3, 1))
    add(s, sweep(0.5, 500, 2200) * bump(0.5, 0.2), 0, 1.2)
    save("pages_burst", room(s, 0.9, 0.25), -8)
    s = silence(0.8)
    add(s, ring(0.6, [240, 415, 770, 1420, 2210], [0.16, 0.12, 0.09, 0.05, 0.03], [1, 0.7, 0.5, 0.4, 0.25]), 0, 0.8)
    add(s, thump(0.4, 95, 45, 0.09), 0.01, 1.2)
    add(s, ring(0.3, [980, 1730], [0.05, 0.03], [0.5, 0.3]), 0.13, 0.5)
    save("lift_stop", room(s, 0.9, 0.4), -9)
    L = 2.0
    s = noise(L, 45, 160) * 0.9 + noise(L, 300, 900) * 0.12
    for k in range(16):
        add(s, ring(0.12, [820 + 70 * (k % 3), 1530, 2380], [0.02, 0.014, 0.01], [0.5, 0.35, 0.2]), k * L / 16, 0.5 + 0.2 * (k % 2), True)
    loop("lift_loop", s, -25, SFX)

# ------------------------------------------------------------------ paper, books and panels
def paper():
    for i in range(3):
        save(f"page{i + 1}", page(0.24 + 0.05 * i), -17)
        save(f"ink{i + 1}", noise(0.035, 2200 + 500 * i, 7000) * hit(0.035, 0.002, 0.008), -30)
    s = np.pad(page(0.3), (0, n(0.4))) * 0.7
    add(s, ring(0.6, [220, 330, 440], [0.2, 0.16, 0.1], [1, 0.6, 0.3]), 0.03, 0.35)
    save("panel_open", room(s, 0.6, 0.25), -15)
    s = np.pad(page(0.2, 1000, 5000), (0, n(0.25))) * 0.6
    add(s, thump(0.2, 180, 90, 0.04), 0.09, 0.7)
    save("panel_close", s, -17)
    # follows the picture: rises 0.7 s, opens 0.9 s, fills the screen 0.6 s
    s = silence(2.6)
    add(s, sweep(0.8, 250, 900) * bump(0.8, 0.8), 0, 0.5)
    add(s, creak(0.35, 60, 95), 0.75, 0.3)
    for k in range(5):
        add(s, page(0.3), 1.1 + 0.13 * k, 0.8)
    for k, f in enumerate([146.8, 220, 293.7, 440, 587.3]):
        x = t(1.5)
        add(s, np.sin(2 * np.pi * f * x) * np.sin(np.pi * np.clip(x / 1.5, 0, 1)) ** 1.5, 0.95 + 0.05 * k, 0.16)
    add(s, sweep(0.75, 500, 4200, 0.7) * bump(0.75, 0.8), 1.5, 0.9)
    save("book_open", room(s, 1.2, 0.35), -8)
    s = silence(1.6)
    add(s, sweep(0.7, 2600, 300, 0.6) * bump(0.7, 0.5), 0, 0.6)
    add(s, page(0.3), 0.6, 0.7)
    add(s, thump(0.5, 120, 48, 0.1) * 1.3 + noise(0.5, 200, 1800) * hit(0.5, 0.001, 0.03), 1.0)
    save("book_shut", room(s, 1.0, 0.4), -8)
    save("reveal", room(sweep(0.9, 350, 1800, 0.6) * bump(0.9, 0.4), 0.9, 0.3), -17)

# ------------------------------------------------------------------ the library's people
def people():
    s = silence(1.1)
    for k in range(9):
        d = rng.uniform(0.05, 0.11)
        add(s, noise(d, 2400, 7500) * bump(d, 0.4, 1), 0.03 + k * 0.115 + rng.uniform(0, 0.02), rng.uniform(0.5, 1))
    save("quill", s, -26)
    s = ring(0.3, [410, 905, 1650], [0.05, 0.03, 0.02], [1, 0.5, 0.3]) + thump(0.3, 170, 100, 0.04)
    save("tap", room(s, 1.6, 0.45), -14)
    s = ring(1.4, [523, 1291, 2083, 3170, 4420, 5310], [0.4, 0.42, 0.3, 0.22, 0.12, 0.08], [0.5, 1, 0.7, 0.5, 0.35, 0.2])
    s += np.pad(thump(0.4, 120, 50, 0.08) * 2 + noise(0.4, 800, 5000) * hit(0.4, 0.001, 0.02) * 2, (0, n(1.0)))
    save("sword", room(s, 1.8, 0.45), -13)
    s = silence(0.7)
    add(s, page(0.3, 700, 3500), 0, 0.6)
    add(s, thump(0.3, 140, 65, 0.06) + noise(0.3, 200, 1500) * hit(0.3, 0.002, 0.04), 0.3)
    save("pack", s, -17)
    s = creak(0.7, 38, 62) + np.pad(ring(0.4, [1740, 2610], [0.12, 0.07], [0.12, 0.08]), (0, n(0.3)))
    save("lantern", room(s, 0.8, 0.25), -21)
    s = noise(0.6, 90, 700) * bump(0.6, 0.25, 1.5) + ticks(0.6, 16, 1500, 7000) * 0.5
    save("flame", s, -18)
    s = silence(1.0)
    for k in range(6):
        add(s, page(0.14, 1800, 7000), 0.12 * k, 0.9 - 0.12 * k)
    save("flutter", s, -21)
    s = silence(1.6)
    for k in range(9):
        add(s, page(0.13, 1500, 6000), k * 0.16, 0.8)
    save("shuffle", s, -23)
    s = silence(1.2)
    for k in range(5):
        add(s, ring(0.2, [900 + 240 * k, 1900 + 310 * k], [0.03, 0.02], [0.5, 0.3]), 0.13 * k)
    save("armour", room(s, 0.8, 0.3), -22)

# ------------------------------------------------------------------ the air of each place, twenty-second loops
S = 20.0
def drone(freqs, amps, slow=(1, 2, 3)):
    x = t(S)
    out = np.zeros(n(S))
    for i, (f, a) in enumerate(zip(freqs, amps)):
        f = round(f * S) / S                     # a whole number of turns, so the ends meet
        for det in (-1, 0, 1):
            g = f + det / S * (1 + i % 2)
            out += a * np.sin(2 * np.pi * g * x + rng.uniform(0, 6)) * (0.65 + 0.35 * np.sin(2 * np.pi * slow[i % len(slow)] * x / S + rng.uniform(0, 6)))
    return out / 3

def swell(turns): return 0.6 + 0.4 * np.sin(2 * np.pi * turns * t(S) / S + rng.uniform(0, 6))

def scatter(make, count, gain, echo=1.8, mix=1.0):
    out = np.zeros(n(S))
    for k in range(count):
        add(out, make(), (k + rng.uniform(0.1, 0.9)) * S / count, gain * rng.uniform(0.4, 1), True)
    return room(out, echo, mix, wrap=True)

def ambience():
    air = lambda lo, hi, a, turns: noise(S, lo, hi) * swell(turns) * a
    loop("hall", air(40, 180, 1.0, 1) + air(500, 1800, 0.10, 3) + drone([73.4, 110, 146.8], [0.5, 0.3, 0.12])
        + scatter(lambda: page(0.3, 900, 4000), 4, 0.35) + scatter(lambda: creak(0.6, 45, 70), 2, 0.25), -43)
    loop("archive", air(50, 220, 0.9, 1) + air(900, 3200, 0.13, 2) + drone([82.4, 123.5, 185], [0.4, 0.28, 0.12])
        + scatter(lambda: page(0.25, 900, 4500), 3, 0.3) + scatter(lambda: ring(0.5, [1240, 2480], [0.1, 0.05], [0.4, 0.15]), 2, 0.3), -43)
    drop = lambda: ring(0.4, [rng.uniform(900, 1500)] * 2, [0.05, 0.02], [0.7, 0.4])
    loop("deep", air(28, 110, 1.5, 1) + air(250, 700, 0.12, 3) + drone([49, 73.4, 77.8], [0.7, 0.35, 0.18])
        + scatter(drop, 7, 0.6, 2.6, 1.3), -43)
    s = air(60, 260, 0.6, 1) + drone([98, 146.8], [0.3, 0.18])
    for k in range(40):   # one clock at a tick a half-second, another slower and further off
        f = 1900 if k % 2 else 1500
        add(s, ring(0.05, [f, f * 1.9], [0.008, 0.005], [1, 0.5]), k * 0.5, 0.5, True)
    for k in range(25):
        add(s, ring(0.07, [950, 1700], [0.014, 0.008], [1, 0.4]), k * 0.8 + 0.21, 0.35, True)
    add(s, ring(3.5, [196, 392, 588, 823], [1.6, 1.0, 0.6, 0.35], [1, 0.6, 0.4, 0.25]), 12.0, 0.35, True)
    loop("wing1", room(s, 1.4, 0.5, wrap=True), -43)
    s = air(60, 240, 0.8, 1) + drone([69.3, 103.8, 110], [0.45, 0.25, 0.14])
    whisper = lambda: noise(0.7, rng.uniform(1200, 1800), rng.uniform(3000, 5200)) * bump(0.7, 0.4) * (0.55 + 0.45 * np.sin(2 * np.pi * rng.uniform(4, 7) * t(0.7)))
    loop("wing2", s + scatter(whisper, 9, 0.32, 1.6, 0.9), -43)
    note = lambda: (lambda f: ring(1.6, [f, f * 2.0, f * 3.98], [0.55, 0.25, 0.08], [1, 0.25, 0.12]))(rng.choice([440, 523.3, 587.3, 659.3, 784, 880]))
    loop("wing3", air(60, 260, 0.7, 1) + drone([87.3, 130.8, 174.6], [0.35, 0.25, 0.12]) + scatter(note, 9, 0.28, 2.6, 1.2), -43)
    s = air(45, 200, 0.9, 1) + drone([61.7, 92.5], [0.5, 0.25])
    for k in range(80):
        add(s, ring(0.05, [700 + 90 * (k % 4), 1650], [0.01, 0.006], [1, 0.5]), k * 0.25, 0.32 if k % 4 else 0.6, True)
    loop("wing4", room(s + scatter(lambda: ring(1.2, [330, 742, 1290], [0.4, 0.25, 0.12], [1, 0.6, 0.3]), 3, 0.3, 1.8, 0.8), 1.0, 0.4, wrap=True), -43)
    star = lambda: (lambda f: ring(2.0, [f, f * 2.76], [0.8, 0.25], [1, 0.12]))(rng.choice([1046.5, 1174.7, 1318.5, 1568, 1760, 2093]))
    loop("wing5", air(80, 300, 0.45, 1) + air(1500, 4000, 0.05, 2) + drone([110, 164.8, 220, 277.2], [0.32, 0.26, 0.2, 0.1]) + scatter(star, 11, 0.16, 2.8, 1.3), -43)
    loop("wing6", air(180, 420, 0.7, 2) * swell(3) + air(30, 90, 1.0, 1) + drone([58.3, 61.7], [0.4, 0.3])
        + scatter(lambda: ticks(0.5, 20, 1500, 6000), 5, 0.4, 0.6, 0.3), -43)

wanderer(); world(); paper(); people(); ambience()
