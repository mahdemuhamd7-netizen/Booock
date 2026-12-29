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

def _hall(secs, bright):
    """A stone hall's answer: a few clear reflections, then a tail whose highs die long before its lows."""
    key = (round(secs, 2), bright)
    if key not in _HALLS:
        L = n(secs)
        x = t(secs)
        ir = np.zeros(L)
        for lo, hi, d in [(180, 420, 0.20), (420, 1200, 0.22), (1200, 3500, 0.15), (3500, 9000, 0.07)]:
            if lo < bright:
                ir += band(rng.standard_normal(L), lo, min(hi, bright)) * np.exp(-x / (secs * d))
        ir *= np.clip(x / 0.018, 0, 1)
        for d, g in [(0.011, 0.9), (0.019, -0.7), (0.027, 0.6), (0.041, -0.45), (0.058, 0.35)]:
            if n(d) < L:
                ir[n(d)] += g * np.sqrt(np.sum(ir ** 2)) * 0.35
        _HALLS[key] = ir / np.sqrt(np.sum(ir ** 2))
    return _HALLS[key]
_HALLS = {}

def room(x, secs, mix, bright=5000, wrap=False):
    ir = _hall(secs, bright)
    if wrap:
        return x + np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir, len(x)), len(x)) * mix
    L = len(x) + len(ir)
    return np.pad(x, (0, len(ir))) + np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(ir, L), L) * mix

# ------------------------------------------------------------------ what things are made of
# Real objects ring with many uneven tones at once, each dying at its own rate, and they are set ringing
# by a rough little push, not a clean one. body() is that: a random set of tones of a material, driven by `push`.
MATERIAL = {       # lowest tone, highest, how many, seconds the lowest rings, how fast higher ones die
    "board": (95, 2600, 26, 0.060, 0.75),     # a floorboard or shelf
    "oak": (160, 3800, 28, 0.045, 0.70),      # a table, a book stand
    "stone": (240, 5200, 30, 0.020, 0.45),    # flagstone
    "chip": (900, 9000, 14, 0.012, 0.40),     # a chip of stone
    "iron": (260, 6800, 24, 0.30, 0.55),      # a latch, a gear
    "steel": (480, 9500, 26, 1.10, 0.60),     # a blade
    "cover": (120, 1700, 18, 0.022, 0.60),    # a book's boards
}
def body(kind, push, secs, size=1.0):
    lo, hi, count, ringing, tilt = MATERIAL[kind]
    x = t(secs)
    f = np.sort(np.exp(rng.uniform(np.log(lo), np.log(hi), count))) / size
    ir = np.zeros(len(x))
    for k in range(count):
        d = ringing * size * (lo / size / f[k]) ** tilt * rng.uniform(0.7, 1.3)
        ir += rng.uniform(0.3, 1) * (lo / size / f[k]) ** 0.12 * np.sin(2 * np.pi * f[k] * x + rng.uniform(0, 6.3)) * np.exp(-x / d)
    L = len(x) + len(push)
    y = np.fft.irfft(np.fft.rfft(ir, L) * np.fft.rfft(push, L), L)[:len(x)]
    return y / (np.max(np.abs(y)) + 1e-9)

def push(ms, rough=0.6):
    """A contact: a soft pulse with grit in it. Longer is softer."""
    L = max(8, n(ms / 1000))
    k = np.arange(L)
    p = np.minimum(1, k / 6) * np.exp(-k / (L / 5))
    return p * (1 + 2 * rough * rng.standard_normal(L))

def grains(s, rate, make, env=None, wrap=False):
    """Many small events at random moments; `rate` a second at full `env`."""
    out = silence(s)
    for _ in range(rng.poisson(rate * s)):
        u = rng.random()
        g = 1.0 if env is None else env(u)
        if rng.random() < g:
            add(out, make(), u * s, rng.pareto(2.2) * 0.4 + 0.15, wrap)
    return out

def click(lo, hi, ms):
    d = ms / 1000
    return noise(max(0.004, d * 5), lo, hi) * hit(max(0.004, d * 5), 0.0002, d)

def paper(s=0.4, stiff=1.0, env=None):
    """A leaf turning: friction that breathes, and the crackle of fibres giving way."""
    env = env or (lambda u: np.sin(np.pi * u) ** 1.3)
    e = env(np.linspace(0, 1, n(s)))
    drift = band(rng.standard_normal(n(s)), 3, 28)
    drift = np.clip(0.55 + drift / (np.std(drift) * 2.5), 0.05, 2)
    rub = (noise(s, 900 * stiff, 3800 * stiff) * 0.8 + noise(s, 3500 * stiff, 11000) * 0.5) * drift * e
    crack = grains(s, 420, lambda: click(1500 * stiff, 9500, rng.uniform(0.2, 1.1)), env)
    return rub * 0.5 + crack * 0.9

def creak(s, slow, fast, kind="board", size=1.0):
    """Wood under load: it sticks and slips, each slip a knock on the board, unevenly."""
    p, at = silence(s), 0.0
    while at < s:
        u = at / s
        rate = slow + (fast - slow) * np.sin(np.pi * u) ** 0.8
        i = n(at)
        if i < len(p):
            p[i] = rng.uniform(0.4, 1) * np.sin(np.pi * min(1, u + 0.05)) ** 0.7
        at += rng.normal(1, 0.16) / rate
    return body(kind, p, s, size)

def pluck(f, s, soft=0.5):
    """A gut string (Karplus and Strong's way): a harp somewhere in the stacks."""
    L = int(SR / f)
    y = np.zeros(n(s) + L)
    y[:L] = np.convolve(rng.uniform(-1, 1, L), np.ones(5) / 5, "same") * soft + band(rng.standard_normal(L), 100, 5000) * (1 - soft)
    frac = SR / f - L
    for i in range(L + 1, len(y)):
        y[i] = 0.4985 * ((1 - frac) * (y[i - L] + y[i - L - 1]) + frac * (y[i - L - 1] + y[i - L - 1]))
    y = y[L:]
    return y / (np.max(np.abs(y)) + 1e-9)

def bell(f, s, bright=1.0):
    """A small brass bell: uneven tones in close pairs that beat."""
    out = np.zeros(n(s))
    for r, d, a in [(0.5, 1.0, 0.35), (1.0, 0.9, 1.0), (1.19, 0.6, 0.6), (1.5, 0.45, 0.35), (2.0, 0.42, 0.5), (2.66, 0.25, 0.3 * bright), (3.76, 0.14, 0.22 * bright), (5.2, 0.07, 0.15 * bright)]:
        out += ring(s, [f * r, f * r * 1.0022], [d * s * 0.6] * 2, [a * 0.6, a * 0.4])
    return out

def rubble(s, rate, env):
    """Stone breaking up: chips of many sizes, thinning out."""
    small = grains(s, rate, lambda: body("chip", push(rng.uniform(0.3, 1.2)), 0.05, rng.uniform(0.6, 1.8)), env)
    big = grains(s, rate * 0.16, lambda: body("stone", push(rng.uniform(1, 4)), 0.12, rng.uniform(1, 2.6)), env)
    return small * 0.6 + big

def fade(x, a=0.002, b=0.03):
    x = x.copy()
    x[:n(a)] *= np.linspace(0, 1, n(a))
    x[-n(b):] *= np.linspace(1, 0, n(b))
    return x

HEAVY = {"land_hard", "gate", "seal_crack", "seal_break", "floor_break", "lift_stop", "book_open", "book_shut", "sword"}

def save(name, x, peak):
    """Small things are kept free of rumble, which only muddies a hall; the heavy ones keep their weight."""
    os.makedirs(SFX, exist_ok=True)
    x = band(np.pad(x, (0, 256)), 50 if name in HEAVY else 170, 15000, 0.18)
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
def step(kind, size, weight=1.0):
    """Heel, then the ball of the foot, a soft leather sole, the cloak brushing."""
    s = silence(0.32)
    add(s, body(kind, push(rng.uniform(3.5, 5)), 0.22, size), 0, weight)
    add(s, body(kind, push(rng.uniform(5, 8)), 0.18, size * 0.85), rng.uniform(0.045, 0.06), 0.45 * weight)
    add(s, thump(0.12, 150, 95, 0.018), 0, 0.3 * weight)
    add(s, noise(0.09, 900, 4200) * hit(0.09, 0.012, 0.02), rng.uniform(0.02, 0.05), 0.35)
    add(s, noise(0.16, 1500, 7000) * bump(0.16, 0.4), 0.06, 0.07)
    return s

def wanderer():
    for i in range(6):
        save(f"step_stone{i + 1}", room(step("stone", rng.uniform(1.1, 1.5)), 0.9, 0.35), -12)
        w = step("board", rng.uniform(0.85, 1.15))
        if i % 3 == 2:
            add(w, creak(0.26, 60, 130), 0.05, 0.16)
        save(f"step_wood{i + 1}", room(w, 0.7, 0.22), -11)
    for i in range(2):
        s = silence(0.4)
        add(s, noise(0.3, 350, 2600) * bump(0.3, 0.3) * (1 + 0.5 * np.sin(2 * np.pi * 17 * t(0.3))), 0.0, 0.6)     # the cloak
        add(s, step("stone", 1.2)[:n(0.2)], 0, 0.5)
        save(f"jump{i + 1}", room(s, 0.6, 0.2), -13)
        s = step("stone", 1.6, 1.3)
        add(s, thump(0.25, 105, 55, 0.05), 0, 0.9)
        add(s, noise(0.25, 300, 2200) * bump(0.25, 0.3), 0.03, 0.35)
        save(f"land{i + 1}", room(s, 1.0, 0.35), -9)
    s = silence(1.2)
    add(s, body("stone", push(6), 0.5, 2.6), 0, 1.0); add(s, thump(0.6, 90, 38, 0.12), 0, 1.3)
    add(s, body("board", push(9), 0.5, 1.8), 0.015, 0.6)
    add(s, rubble(0.9, 90, lambda u: (1 - u) ** 3), 0.05, 0.25)
    save("land_hard", room(s, 1.8, 0.5), -4)
    s = noise(0.3, 700, 5200) * hit(0.3, 0.015, 0.09)
    s = s * (0.6 + 0.4 * np.abs(band(rng.standard_normal(n(0.3)), 30, 160)) / 0.05).clip(0, 2) + grains(0.3, 160, lambda: click(1200, 6000, 0.6), lambda u: 1 - u) * 0.5
    save("skid", room(s, 0.6, 0.2), -16)
    for i in range(2):
        s = sweep(0.5, 260, 1500, 0.7) * bump(0.5, 0.22, 1.6) + 0.5 * sweep(0.5, 1800, 700) * bump(0.5, 0.35, 3)
        add(s, paper(0.42, 0.9), 0.05, 0.55)
        save(f"dash{i + 1}", room(s, 0.9, 0.25), -8)
    for i in range(4):
        k = rng.uniform(0.85, 1.15)
        s = sweep(0.3, 700 * k, 3200 * k, 0.5) * bump(0.3, 0.42, 3.2) + 0.7 * sweep(0.3, 300 * k, 1200 * k, 0.6) * bump(0.3, 0.45, 2.4)
        add(s, body("steel", push(1.5), 0.3, 1.1 * k) * bump(0.3, 0.45, 2), 0, 0.05)
        save(f"slash{i + 1}", room(s, 0.8, 0.2), -9)
    s = bell(620, 2.2)
    add(s, body("iron", push(1.2), 0.3, 1.0), 0, 0.5)
    save("pogo", room(s, 1.8, 0.35), -8)

# ------------------------------------------------------------------ the library's machinery and secrets
def world():
    s = silence(1.0)
    add(s, creak(0.42, 25, 70, "oak", 1.4), 0, 0.5)
    add(s, body("iron", push(2), 0.5, 1.3), 0.36, 0.8); add(s, body("oak", push(4), 0.3, 1.5), 0.36, 0.9)
    add(s, body("iron", push(1), 0.3, 0.7), 0.45, 0.25)
    save("lever", room(s, 1.4, 0.35), -6)
    s = silence(1.9)
    drag = noise(1.15, 70, 900) * (0.35 + np.abs(band(rng.standard_normal(n(1.15)), 6, 40)) * 9).clip(0, 1.6) * bump(1.15, 0.5, 0.6)
    add(s, drag, 0, 1.3); add(s, rubble(1.2, 130, lambda u: 0.7), 0, 0.35)
    add(s, body("stone", push(8), 0.5, 3.2), 1.12, 1.0); add(s, thump(0.5, 80, 38, 0.1), 1.12, 1.1)
    save("gate", room(s, 1.8, 0.4), -6)
    s = silence(2.2)
    add(s, paper(0.4, 1.1), 0, 0.8)
    for k, f in enumerate([523.3, 784, 1046.5]):
        add(s, pluck(f, 1.6), 0.12 + 0.085 * k, 0.45)
    save("pickup", room(s, 1.8, 0.45), -8)
    s = silence(3.4)
    add(s, creak(0.7, 18, 40, "oak", 2.0), 0, 0.35)              # a bookcase giving way, then the strings
    for k, f in enumerate([146.8, 220, 293.7, 440, 587.3, 880]):
        add(s, pluck(f, 2.4), 0.45 + 0.12 * k, 0.5)
    save("secret", room(s, 2.8, 0.55), -7)
    s = silence(1.5)
    add(s, rubble(1.25, 150, lambda u: 0.15 + 0.85 * u * u), 0, 0.8)
    for k in range(5):
        add(s, body("stone", push(rng.uniform(0.6, 2)), 0.3, rng.uniform(1.5, 3)), [0, 0.3, 0.62, 0.85, 1.02][k], 0.5 + 0.12 * k)
    save("seal_crack", room(s, 1.6, 0.45), -7)
    s = silence(3.0)
    add(s, thump(1.0, 85, 30, 0.24), 0, 1.5); add(s, body("stone", push(10), 0.8, 4), 0, 1.3)
    add(s, noise(0.6, 90, 2400) * hit(0.6, 0.004, 0.11), 0, 1.3)
    add(s, rubble(2.4, 260, lambda u: (1 - u) ** 2.6), 0.02, 1.0)
    add(s, noise(2.2, 1500, 7000) * hit(2.2, 0.1, 0.5), 0.1, 0.16)          # dust settling
    for k, f in enumerate([146.8, 293.7, 440, 587.3]):
        add(s, pluck(f, 2.2), 0.35 + 0.1 * k, 0.35)
    save("seal_break", room(s, 3.0, 0.5), -2.5)
    s = silence(2.2)
    add(s, thump(0.8, 95, 34, 0.18), 0, 1.4); add(s, body("board", push(7), 0.6, 2.2), 0, 1.0); add(s, body("stone", push(7), 0.6, 3), 0.02, 1.0)
    add(s, rubble(1.9, 230, lambda u: (1 - u) ** 2), 0.03, 0.9)
    for k in range(4):
        add(s, body("cover", push(6), 0.25, 1.4), 0.5 + 0.22 * k + rng.uniform(0, 0.1), 0.5)
    save("floor_break", room(s, 2.4, 0.45), -3)
    s = silence(2.2)
    for _ in range(34):
        add(s, paper(rng.uniform(0.15, 0.5), rng.uniform(0.7, 1.2)), rng.random() ** 1.9 * 1.7, rng.uniform(0.25, 1))
    add(s, sweep(0.5, 300, 1400) * bump(0.5, 0.2), 0, 1.0)
    for k in range(5):
        add(s, body("cover", push(5), 0.25, rng.uniform(1, 1.6)), 0.1 + rng.random() * 0.7, 0.55)
    save("pages_burst", room(s, 1.6, 0.3), -5)
    s = silence(1.0)
    add(s, body("iron", push(3), 0.8, 2.0), 0, 0.8); add(s, body("oak", push(6), 0.5, 2.4), 0.01, 1.0); add(s, thump(0.4, 85, 45, 0.09), 0.01, 0.9)
    add(s, body("iron", push(1), 0.4, 0.9), 0.12, 0.3); add(s, creak(0.4, 20, 50, "oak", 1.8), 0.2, 0.25)
    save("lift_stop", room(s, 2.0, 0.45), -6)
    L = 3.0
    s = noise(L, 50, 240) * 0.5 + noise(L, 400, 1500) * 0.05
    for k in range(20):
        add(s, body("iron", push(rng.uniform(0.8, 2)), 0.25, rng.uniform(0.7, 1.1)), k * L / 20 + rng.uniform(0, 0.02), rng.uniform(0.12, 0.3), True)
    add(s, creak(1.2, 9, 20, "oak", 2.2), 0.6, 0.35, True)
    loop("lift_loop", room(s, 1.2, 0.4, wrap=True), -23, SFX)

# ------------------------------------------------------------------ paper, books and panels
def paper_and_books():
    for i in range(5):
        s = silence(0.75)
        add(s, paper(rng.uniform(0.32, 0.5), rng.uniform(0.85, 1.1)), 0, 1.0)
        add(s, body("cover", push(9), 0.12, 0.7), rng.uniform(0.38, 0.46), 0.10)     # the leaf coming to rest
        save(f"page{i + 1}", room(s, 0.7, 0.18), -11)
    for i in range(4):
        d = rng.uniform(0.03, 0.055)
        save(f"ink{i + 1}", noise(d, 1800, 6800) * bump(d, 0.4, 1) + np.pad(click(2500, 8000, 0.5), (0, n(d)))[:n(d)] * 0.6, -25)
    s = silence(0.9)
    add(s, body("cover", push(7), 0.3, 1.1), 0, 0.6); add(s, creak(0.3, 30, 60, "cover", 0.8), 0.02, 0.2); add(s, paper(0.45), 0.12, 0.8)
    save("panel_open", room(s, 0.9, 0.25), -10)
    s = silence(0.6)
    add(s, paper(0.18), 0, 0.5); add(s, body("cover", push(6), 0.3, 1.3), 0.14, 1.0); add(s, thump(0.15, 130, 80, 0.03), 0.14, 0.5)
    save("panel_close", room(s, 0.9, 0.25), -10)
    # follows the picture: rises 0.7 s, opens 0.9 s, fills the screen 0.6 s
    s = silence(2.8)
    add(s, body("oak", push(8), 0.4, 1.2), 0, 0.3); add(s, sweep(0.8, 200, 700) * bump(0.8, 0.8), 0, 0.4)
    add(s, creak(0.75, 14, 44, "cover", 1.5), 0.72, 0.6)
    add(s, body("cover", push(8), 0.3, 1.8), 1.42, 0.7); add(s, thump(0.2, 110, 70, 0.04), 1.42, 0.5)
    for k in range(7):
        add(s, paper(rng.uniform(0.22, 0.36)), 1.35 + 0.11 * k, 0.55 + 0.07 * k)
    add(s, sweep(0.8, 300, 2200, 0.7) * bump(0.8, 0.8), 1.6, 0.8)
    for k, f in enumerate([146.8, 220, 293.7, 440]):
        add(s, pluck(f, 1.6), 1.15 + 0.09 * k, 0.28)
    save("book_open", room(s, 2.0, 0.35), -5)
    s = silence(1.8)
    add(s, sweep(0.7, 1800, 250, 0.6) * bump(0.7, 0.5), 0, 0.5)
    for k in range(4):
        add(s, paper(0.25), 0.5 + 0.09 * k, 0.6)
    add(s, body("cover", push(5), 0.5, 2.2), 1.0, 1.2); add(s, thump(0.5, 95, 45, 0.09), 1.0, 1.1); add(s, noise(0.5, 200, 1500) * hit(0.5, 0.002, 0.05), 1.0, 0.7)
    save("book_shut", room(s, 2.2, 0.5), -5)
    save("reveal", room(sweep(1.0, 220, 1100, 0.7) * bump(1.0, 0.4) + 0.4 * paper(1.0), 1.4, 0.3), -14)

# ------------------------------------------------------------------ the library's people
def people():
    for i in range(3):
        s = silence(1.6)
        at = 0.02
        while at < 1.35:     # words: runs of short strokes, then the pen lifts
            for _ in range(rng.integers(3, 7)):
                d = rng.uniform(0.045, 0.12)
                add(s, noise(d, 1900, 6500) * bump(d, rng.uniform(0.25, 0.6), 1) * (0.7 + 0.3 * np.sin(2 * np.pi * rng.uniform(90, 160) * t(d))), at, rng.uniform(0.4, 1))
                at += d * rng.uniform(0.9, 1.25)
            add(s, click(1200, 5000, 0.8), at, 0.35)
            at += rng.uniform(0.09, 0.2)
        save(f"quill{i + 1}", room(s, 0.6, 0.12), -18)
    save("tap", room(body("oak", push(3), 0.4, 1.3) + 0.6 * np.pad(body("stone", push(2), 0.2, 1.3), (0, n(0.4) - n(0.2))), 2.4, 0.5), -9)
    s = silence(2.0)
    add(s, body("steel", push(0.8), 2.0, 1.2), 0, 0.9); add(s, body("stone", push(3), 0.4, 2.2), 0, 1.0); add(s, thump(0.4, 100, 45, 0.08), 0, 1.0); add(s, rubble(0.7, 60, lambda u: (1 - u) ** 2), 0.02, 0.3)
    save("sword", room(s, 2.4, 0.45), -8)
    s = silence(0.9)
    add(s, creak(0.35, 30, 70, "cover", 1.0), 0, 0.3); add(s, noise(0.3, 250, 1800) * bump(0.3, 0.5), 0.1, 0.5)
    for k in range(3):
        add(s, body("cover", push(6), 0.25, rng.uniform(1.1, 1.7)), 0.3 + 0.06 * k, 0.7 - 0.15 * k)
    save("pack", room(s, 0.8, 0.2), -11)
    s = silence(1.2)
    add(s, creak(0.8, 9, 20, "iron", 0.45), 0, 0.5); add(s, body("iron", push(1), 0.5, 0.5), 0.72, 0.2)
    save("lantern", room(s, 1.2, 0.3), -16)
    s = noise(0.8, 80, 500) * bump(0.8, 0.2, 1.3) + grains(0.8, 60, lambda: click(900, 6000, rng.uniform(0.4, 1.5)), lambda u: 1 - u) * 0.8
    save("flame", room(s, 0.6, 0.15), -12)
    s = silence(1.2)
    for k in range(4):
        add(s, paper(0.24, 1.1), 0.17 * k, 0.9 - 0.18 * k)
    save("flutter", room(s, 1.0, 0.25), -14)
    s = silence(1.8)
    for k in range(9):
        add(s, paper(rng.uniform(0.12, 0.2), 1.05), k * 0.17 + rng.uniform(0, 0.03), rng.uniform(0.5, 1))
    save("shuffle", room(s, 0.7, 0.15), -15)
    s = silence(1.3)
    for k in range(6):
        add(s, body("iron", push(rng.uniform(0.6, 1.5)), 0.25, rng.uniform(0.45, 0.8)), 0.15 * k + rng.uniform(0, 0.06), rng.uniform(0.2, 0.7))
    add(s, noise(0.9, 400, 2200) * bump(0.9, 0.4), 0, 0.25)
    save("armour", room(s, 1.6, 0.35), -16)

# ------------------------------------------------------------------ the air of each place, long loops
# A great room at rest: the breath of the building, and now and then something a library really does.
S = 32.0
def swell(turns): return 0.65 + 0.35 * np.sin(2 * np.pi * turns * t(S) / S + rng.uniform(0, 6))
def air(lo, hi, a, turns): return noise(S, lo, hi) * swell(turns) * a

def scatter(make, count, gain, echo=2.6, mix=1.1, dry=0.35):
    """Events spread over the loop and heard from across the hall: more echo than sound."""
    out = np.zeros(n(S))
    for k in range(count):
        add(out, make(), (k + rng.uniform(0.1, 0.9)) * S / count, gain * rng.uniform(0.45, 1), True)
    return out * (dry - 1) + room(out, echo, mix, wrap=True)

def set_down():      # a book put on a table far away
    s = silence(0.5); add(s, body("cover", push(8), 0.3, 1.6), 0, 1); add(s, body("oak", push(10), 0.35, 1.5), 0.01, 0.8); return s
def chair():
    return creak(rng.uniform(0.5, 0.9), 14, 34, "oak", 1.5)
def boards():        # somebody crossing the floor above
    s = silence(2.6)
    for k in range(5):
        add(s, step("board", 1.4), 0.48 * k + rng.uniform(0, 0.04), 1 - 0.13 * k)
    return s
def hearth(a):       # candle and lamp flames
    return grains(S, 5, lambda: click(700, 5000, rng.uniform(0.3, 1.6)), wrap=True) * a

def ambience():
    room_tone = lambda a=1.0: (air(70, 260, 0.55, 1) + air(260, 900, 0.16, 2) + air(900, 3200, 0.05, 3)) * a
    leaf = lambda: paper(rng.uniform(0.35, 0.55))
    loop("hall", room_tone() + hearth(0.22) + scatter(leaf, 6, 0.8) + scatter(set_down, 3, 0.7) + scatter(chair, 2, 0.35) + scatter(boards, 1, 0.35), -36)
    pen = lambda: noise(0.5, 2000, 6000) * np.abs(np.sin(2 * np.pi * 4.5 * t(0.5))) * bump(0.5)
    loop("archive", room_tone(1.1) + hearth(0.12) + scatter(leaf, 7, 0.75, 2.2) + scatter(set_down, 2, 0.5, 2.2) + scatter(pen, 5, 0.2, 1.6) + scatter(chair, 2, 0.3), -37)
    def drop():
        x = t(0.12); return np.sin(2 * np.pi * (rng.uniform(700, 1100) * x + 2600 * x * x)) * np.exp(-x / 0.022)
    loop("deep", air(60, 170, 1.0, 1) + air(170, 600, 0.22, 3) + scatter(drop, 9, 0.8, 3.4, 1.5) + scatter(lambda: rubble(0.6, 25, lambda u: 1 - u), 3, 0.4) + scatter(lambda: creak(1.2, 5, 12, "board", 2.2), 2, 0.5), -36)
    # Time: a long-case clock near, a smaller one further off, and once a strike
    s = room_tone(0.8)
    for k in range(32):
        add(s, body("oak", push(0.7), 0.1, 0.55 if k % 2 else 0.7) + 0.5 * np.pad(body("iron", push(0.4), 0.05, 0.4), (0, n(0.1) - n(0.05))), k * 1.0, 0.32, True)
    far = np.zeros(n(S))
    for k in range(80):
        add(far, body("iron", push(0.4), 0.06, 0.5), k * 0.4 + 0.13, 0.2, True)
    for k in range(3):
        add(far, bell(262, 4.0, 0.6), 17.0 + 1.9 * k, 0.4, True)
    loop("wing1", room(s, 1.2, 0.35, wrap=True) + room(far, 2.4, 1.0, wrap=True) * 0.6 + scatter(leaf, 3, 0.5), -36)
    # Shadows: draughts, and voices too far off to follow
    def murmur():
        d = rng.uniform(0.9, 1.6); x = t(d); f = rng.uniform(95, 150)
        syl = np.clip(np.sin(2 * np.pi * rng.uniform(3, 4.5) * x + rng.uniform(0, 6)), 0, 1) ** 0.7 * bump(d, 0.4, 1)
        v = noise(d, 500, 1100) + 0.8 * noise(d, 1500, 2600) + 0.25 * noise(d, 3500, 6500) + 0.12 * np.sign(np.sin(2 * np.pi * f * x))
        return band(v, 250, 6000) * syl
    loop("wing2", air(90, 380, 0.7, 2) + air(300, 900, 0.25, 3) * swell(5) + scatter(murmur, 9, 0.45, 2.8, 1.4, 0.2) + scatter(chair, 3, 0.4), -36)
    # Memory: a harp half remembered in another room
    tune = iter([293.7, 440, 349.2, 392, 293.7, 523.3, 440, 349.2, 329.6, 293.7])
    loop("wing3", room_tone(0.9) + scatter(lambda: pluck(next(tune), 2.6), 10, 0.35, 3.2, 1.5, 0.25) + scatter(leaf, 5, 0.6), -36)
    # Matter: wheels turning behind the wall
    s = air(60, 240, 0.7, 1)
    for k in range(64):
        add(s, body("iron", push(0.8), 0.12, 1.3 if k % 8 == 0 else 0.6), k * 0.5, 0.4 if k % 8 == 0 else 0.13, True)
    for k in range(4):
        add(s, creak(2.0, 6, 13, "oak", 2.0), k * 8.0 + 1.0, 0.35, True)
    loop("wing4", room(s, 1.8, 0.8, wrap=True) + scatter(lambda: body("iron", push(3), 0.8, 2.2), 3, 0.4), -36)
    # Dreams: night air and wind bells
    loop("wing5", air(120, 500, 0.45, 2) + air(1500, 5000, 0.05, 3) + scatter(lambda: bell(rng.choice([1046.5, 1174.7, 1396.9, 1568, 1760]), 2.6, 0.5), 11, 0.13, 3.4, 1.5, 0.3), -37)
    # the Deleted wing: hollow wind, paper turning to dust, nobody
    loop("wing6", air(150, 420, 0.8, 2) * swell(3) + air(420, 1100, 0.18, 5) + scatter(lambda: grains(1.2, 90, lambda: click(2000, 8000, 0.4), lambda u: np.sin(np.pi * u)), 5, 0.5, 1.6, 0.8) + scatter(boards, 1, 0.3, 3.4, 1.6, 0.1), -36)

def tower_bells():
    """The five bells of the Stopped Clocks' tower, low to high, on a scale where any order sounds right."""
    for name, f in zip("abcde", [261.6, 311.1, 349.2, 392.0, 466.2]):
        save("bell_" + name, room(bell(f, 2.2, 0.8), 1.4, 0.3), -13)

def encounters():
    """The Severed Tale and the Keeper of the Index: every blow is heard gathering before it comes, each in its own voice."""
    global rng
    rng = np.random.default_rng(15)          # its own dice, so nothing above changes when this does
    def pull(f, s):                          # a thread drawn tight: the tone climbs, the fibre creaks
        x = t(s); g = f * (1 + 0.5 * (x / s) ** 2)
        y = np.sin(2 * np.pi * np.cumsum(g) / SR) + 0.4 * np.sin(4 * np.pi * np.cumsum(g) / SR) + 0.2 * np.sin(6 * np.pi * np.cumsum(g) / SR)
        return y * (x / s) ** 1.2 * np.minimum(1, (s - x) / 0.03) * (0.75 + 0.25 * np.sin(2 * np.pi * (14 + 22 * x / s) * x)) * 0.5 + creak(s, 18, 60, "oak", 0.8) * 0.35
    save("thread_low", room(pull(196, 0.6), 0.6, 0.25), -11)
    save("thread_high", room(pull(588, 0.6), 0.6, 0.25), -13)
    s = grains(1.0, 26, lambda: paper(rng.uniform(0.1, 0.22)), lambda u: 0.15 + 0.85 * u) * 0.8 + sweep(1.0, 500, 2600) * np.linspace(0, 1, n(1.0)) ** 2 * 0.5
    save("pages_gather", room(s, 0.8, 0.3), -12)
    s = sweep(1.0, 140, 700) * bump(1.0, 0.75) + creak(1.0, 8, 26, "cover", 1.6) * 0.5
    save("book_rise", room(s, 1.0, 0.35), -11)
    s = sum(bell(f, 1.1, 0.5) * a for f, a in [(392, 1), (587.3, 0.6), (784, 0.4)])[::-1]      # a bell run backwards
    save("yesterday", room(s, 1.4, 0.5), -12)
    s = silence(0.9); add(s, sweep(0.14, 900, 4200) * bump(0.14, 0.7), 0, 0.7); add(s, body("oak", push(3), 0.2, 0.7), 0.13, 0.8); add(s, pluck(587.3, 0.75), 0.13, 0.9); add(s, bell(880, 0.75, 0.6), 0.15, 0.3)
    save("stitch", room(s, 1.0, 0.3), -8)
    s = silence(3.4)
    for k, f in enumerate([293.7, 349.2, 440, 523.3, 587.3, 880]):
        add(s, bell(f, 2.4, 0.6), 0.17 * k, 0.6); add(s, pluck(f / 2, 2.4), 0.17 * k, 0.5)
    add(s, grains(2.0, 12, lambda: paper(rng.uniform(0.3, 0.5)), lambda u: 1 - u), 0.6, 0.35)
    save("mended", room(s, 2.4, 0.6), -7)
    s = creak(0.7, 16, 44, "oak", 1.3) * 0.7 + np.pad(body("iron", push(2), 0.3, 0.8) * 0.5, (0, n(0.7) - n(0.3)))
    save("drawer_slide", room(s, 0.8, 0.3), -11)
    s = thump(0.5, 130, 58, 0.09) * 0.9; add(s, body("oak", push(7), 0.4, 1.7), 0, 0.9); add(s, body("board", push(5), 0.3, 1.2), 0.02, 0.6); add(s, paper(0.3), 0.08, 0.3)
    save("drawer_land", room(s, 0.8, 0.3), -8)
    s = noise(0.8, 1800, 6500) * (0.35 + 0.65 * np.linspace(0, 1, n(0.8)) ** 2) * (0.7 + 0.3 * np.abs(np.sin(2 * np.pi * 9 * t(0.8)))) * np.minimum(1, (0.8 - t(0.8)) / 0.02)
    save("rule_draw", room(s, 0.6, 0.25), -13)
    # the air of each: a slow beat a body feels, low strings that lean on one another, never a tune to miss a warning under
    def drone(fs, a): return sum(np.sin(2 * np.pi * round(f * S) / S * t(S) + rng.uniform(0, 6)) * swell(k + 1) for k, f in enumerate(fs)) * a
    s = air(60, 200, 0.7, 1) + drone([73.4, 110, 146.8, 155.6, 220.5], 0.09)
    for k in range(20):
        add(s, thump(0.6, 95, 52, 0.12), k * 1.6, 0.5, True); add(s, thump(0.5, 85, 50, 0.1), k * 1.6 + 0.28, 0.3, True)
    loop("tale", room(s, 1.8, 0.5, wrap=True) + scatter(lambda: paper(rng.uniform(0.35, 0.6)), 9, 0.6) + scatter(lambda: creak(1.2, 6, 16, "cover", 2.0), 4, 0.4), -34)
    s = air(60, 220, 0.6, 1) + drone([98, 146.8, 196, 293.7, 294.6], 0.08)
    for k in range(32):
        add(s, body("iron", push(0.8), 0.14, 1.1 if k % 4 == 0 else 0.6), k * 1.0, 0.4 if k % 4 == 0 else 0.16, True)
    for k in range(4):
        add(s, bell(196, 4.0, 0.5), k * 8.0, 0.4, True)
    loop("keeper", room(s, 2.2, 0.7, wrap=True) + scatter(lambda: paper(rng.uniform(0.35, 0.55)), 5, 0.5), -34)

if "encounters" not in sys.argv:             # `make_sounds.py encounters` makes only the last ones
    wanderer(); world(); paper_and_books(); people(); ambience(); tower_bells()
encounters()
