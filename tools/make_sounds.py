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

# ------------------------------------------------------------------ what each book sounds like, and the music
def stereo(name, x, rms, folder, q="2"):
    """A seamless loop with left and right."""
    os.makedirs(folder, exist_ok=True)
    x = np.stack([band(c, 75, 14000) for c in x])
    x = x / np.sqrt(np.mean([np.var(band(c, 200, 9000)) for c in x])) * 10 ** (rms / 20)
    x = np.tanh(x * 1.2) / 1.2
    p = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
        "-c:a", "libvorbis", "-q:a", q, f"{folder}/{name}.ogg"], input=x.T.astype("<f4").tobytes())
    if p.returncode: sys.exit("ffmpeg failed on " + name)

def around(secs, make, count, gain, echo=2.6, mix=1.1, dry=0.35):
    """scatter(), with each event somewhere between left and right."""
    out = np.zeros((2, n(secs)))
    for k in range(count):
        x, a, g = make(), rng.uniform(0.12, 0.88) * np.pi / 2, gain * rng.uniform(0.45, 1)
        at = (k + rng.uniform(0.1, 0.9)) * secs / count
        add(out[0], x, at, g * np.cos(a), True); add(out[1], x, at, g * np.sin(a), True)
    return np.stack([c * (dry - 1) + room(c, echo, mix, wrap=True) for c in out])

def wide(secs, lo, hi, a, turns=2):
    """Air that is not the same in both ears."""
    x = t(secs) / secs
    return np.stack([noise(secs, lo, hi) * (0.65 + 0.35 * np.sin(2 * np.pi * turns * x + ph)) * a for ph in (0.0, 2.0)])

FOLK, MUSIC = "audio/books", "audio/music"
def books():
    """The sound of each book's own world, laid thinly over the air of its wing. No people and no beasts: none live there."""
    D = 24.0
    glass = lambda f: ring(1.6, [f, f * 2.76, f * 5.4], [0.7, 0.3, 0.12], [1, 0.4, 0.2])
    leaves = lambda: grains(1.6, 120, lambda: click(1800, 7000, rng.uniform(0.3, 1.2)), lambda u: np.sin(np.pi * u) ** 2)
    flap = lambda: paper(rng.uniform(0.15, 0.4), rng.uniform(0.8, 1.2))
    def drip():
        x = t(0.14); return np.sin(2 * np.pi * (rng.uniform(600, 1000) * x + 2400 * x * x)) * np.exp(-x / 0.025)
    def wave():
        return noise(4.5, 200, 2600) * bump(4.5, 0.6, 1.6) + noise(4.5, 2500, 8000) * bump(4.5, 0.68, 4) * 0.4
    def shut():
        s = silence(0.8); add(s, creak(0.4, 14, 30, "oak", 1.6), 0, 0.4); add(s, body("oak", push(7), 0.4, 1.9), 0.4, 1); add(s, body("iron", push(1.2), 0.3, 1), 0.42, 0.3); return s
    def steam():
        return noise(1.4, 1500, 8000) * hit(1.4, 0.05, 0.35)
    def cogs():
        s = silence(1.6)
        for k in range(12): add(s, body("iron", push(0.6), 0.1, rng.uniform(0.7, 0.9)), k * 0.125, 0.5)
        return s
    def back(x): return x[::-1].copy()
    a = lambda make, count, gain, *e: around(D, make, count, gain, *e)
    w = lambda lo, hi, g, turns=2: wide(D, lo, hi, g, turns)
    def ticks(every, size, g):
        out = np.zeros((2, n(D)))
        for k in range(int(D / every)): add(out[k % 2], body("oak", push(0.7), 0.1, size), k * every, g, True); add(out[1 - k % 2], body("oak", push(0.7), 0.1, size), k * every, g * 0.45, True)
        return out
    made = {
        "stopped_clocks": lambda: w(200, 900, 0.3) + ticks(2.0, 1.3, 0.35) + a(lambda: bell(196, 3.5, 0.5), 1, 0.3, 3.4, 1.6, 0.1) + a(lambda: creak(0.8, 8, 18, "iron", 0.7), 3, 0.25),
        "yesterday": lambda: w(150, 700, 0.35) + a(lambda: back(body("oak", push(6), 0.7, 1.5)), 5, 0.5) + a(lambda: back(step("stone", 1.3)), 4, 0.5) + a(lambda: back(bell(392, 1.6, 0.4)), 2, 0.2),
        "tomorrow": lambda: w(900, 5000, 0.12, 3) + a(lambda: glass(rng.choice([587.3, 880, 1174.7])), 6, 0.12, 3.2, 1.5, 0.3) + a(lambda: sweep(2.4, 300, 1500) * bump(2.4, 0.6), 4, 0.35),
        "living_shadow": lambda: w(90, 420, 0.6, 3) + a(lambda: creak(1.0, 7, 16, "iron", 0.5), 5, 0.35) + a(lambda: sweep(1.8, 900, 220) * bump(1.8, 0.4), 5, 0.4),
        "last_light": lambda: w(160, 900, 0.7, 3) + a(wave, 4, 0.5, 2.0, 0.8, 0.3) + a(lambda: creak(1.1, 6, 14, "board", 2.0), 3, 0.35),
        "black_mirrors": lambda: w(120, 380, 0.4) + a(lambda: glass(rng.choice([293.7, 349.2, 440])), 5, 0.22, 3.6, 1.8, 0.1) + a(lambda: back(glass(587.3)), 4, 0.12, 3.6, 1.8, 0.2),
        "lost_names": lambda: w(300, 1200, 0.3) + a(lambda: noise(0.4, 1900, 6000) * np.abs(np.sin(2 * np.pi * 5 * t(0.4))) * bump(0.4), 7, 0.35) + a(lambda: rubble(0.5, 30, lambda u: 1 - u), 4, 0.4),
        "sleeping_city": lambda: w(110, 420, 0.7, 6) + a(lambda: creak(1.3, 5, 11, "board", 1.8), 3, 0.3) + a(lambda: pluck(rng.choice([146.8, 220]), 2.4), 3, 0.2, 3.2, 1.5, 0.2),
        "last_letter": lambda: w(400, 1800, 0.25, 3) + a(flap, 11, 0.6) + a(lambda: body("oak", push(4), 0.25, 1.1), 4, 0.4),
        "glass_kingdom": lambda: w(1200, 5000, 0.08, 3) + a(lambda: glass(rng.choice([1046.5, 1318.5, 1568, 2093])), 10, 0.14, 3.2, 1.4, 0.35) + a(lambda: click(3000, 9000, 1.5), 6, 0.3),
        "mechanical_city": lambda: w(70, 260, 0.6) + a(cogs, 5, 0.4) + a(steam, 4, 0.3) + a(lambda: body("iron", push(4), 0.9, 2.6), 3, 0.5),
        "turned_sea": lambda: w(150, 700, 0.35) + a(wave, 6, 0.9, 1.6, 0.5, 0.7) + a(lambda: creak(1.4, 5, 12, "oak", 2.2), 4, 0.35),
        "last_garden": lambda: w(400, 2200, 0.2, 3) + a(leaves, 8, 0.5, 1.2, 0.5, 0.8) + a(drip, 6, 0.3, 1.8, 0.9) + a(lambda: bell(1568, 2.0, 0.4), 2, 0.07, 3.0, 1.4),
        "sleepless_child": lambda: w(100, 380, 0.4) + ticks(1.0, 0.6, 0.12) + a(lambda: ring(1.4, [1174.7 * 2 ** (rng.choice([0, 3, 5, 7]) / 12)] , [0.4], [1]), 7, 0.1, 2.2, 1.0, 0.4) + a(lambda: creak(0.9, 8, 18, "board", 1.4), 2, 0.3),
        "seven_doors": lambda: w(100, 500, 0.5, 3) + a(shut, 5, 0.6, 3.4, 1.7, 0.1) + a(lambda: creak(1.2, 6, 20, "oak", 1.5), 4, 0.3, 3.0, 1.4, 0.15),
        "unknown_writer": lambda: w(200, 600, 0.35) + a(lambda: noise(0.6, 1900, 6000) * np.abs(np.sin(2 * np.pi * 4 * t(0.6))) * bump(0.6), 6, 0.4, 2.8, 1.5, 0.15) + a(flap, 4, 0.5) + a(boards, 1, 0.3, 3.2, 1.6, 0.1),
        "white_page": lambda: w(2500, 9000, 0.05, 2) + w(180, 420, 0.25) + a(lambda: grains(1.6, 70, lambda: click(2500, 9000, 0.4), lambda u: np.sin(np.pi * u)), 5, 0.4) + a(lambda: back(pluck(440, 2.0)), 2, 0.12, 3.4, 1.6, 0.2),
        "ink_seed": lambda: w(150, 600, 0.35) + a(drip, 9, 0.4, 3.0, 1.4, 0.4) + a(lambda: pluck(rng.choice([293.7, 349.2, 440, 523.3]), 2.4), 5, 0.22, 3.2, 1.5, 0.25) + a(leaves, 4, 0.35),
    }
    for name, make in made.items():
        stereo(name, make(), -40, FOLK)

# The tune half remembered in the Memory wing is the library's own; whole, it is only heard where the story turns.
THEME = [293.7, 440, 349.2, 392, 293.7, 523.3, 440, 349.2, 329.6, 293.7]
def music():
    def note(out, f, at, g, side=0.5, long=3.4):
        x = pluck(f, long, 0.6)
        add(out[0], x, at, g * np.cos(side * np.pi / 2), True); add(out[1], x, at, g * np.sin(side * np.pi / 2), True)
    def strings(secs, chords, a):
        """Low strings, one chord leaning into the next; every chord fades out where the next fades in, so the loop has no end."""
        out, L = np.zeros((2, n(secs))), secs / len(chords)
        for k, chord in enumerate(chords):
            d = L * 1.5; x = t(d)
            env = np.minimum(1, x / (L * 0.5)) * np.minimum(1, (d - x) / (L * 0.5)); env = np.sin(env * np.pi / 2)
            for j, f in enumerate(chord):
                for c in range(2):
                    g = f * (1 + (c - 0.5) * 0.0025)
                    y = sum(np.sin(2 * np.pi * g * h * x + rng.uniform(0, 6)) / h ** 1.7 for h in range(1, 6))
                    add(out[c], y * env * (1 + 0.12 * np.sin(2 * np.pi * rng.uniform(0.15, 0.3) * x)), k * L, a, True)
        return out
    def hall(out, rms, name):
        stereo(name, np.stack([room(c, 3.0, 0.6, wrap=True) for c in out]), rms, MUSIC, "3")
    Dm, Bb, F, C, Gm, A, D, G, Bm = [146.8, 220, 349.2], [116.5, 233.1, 293.7], [174.6, 261.6, 440], [130.8, 196, 329.6], [98, 196, 233.1], [110, 220, 277.2], [146.8, 220, 370], [98, 196, 293.7], [123.5, 246.9, 370]
    s = strings(40, [Dm, Bb, F, C, Dm], 0.035)                       # the title: the tune once through, with room round it
    for k, f in enumerate(THEME): note(s, f, 2.0 + k * 2.4 + (1.2 if k > 4 else 0), 0.55, 0.3 + 0.4 * (k % 2)); note(s, f / 2, 2.0 + k * 2.4 + (1.2 if k > 4 else 0), 0.25)
    for at in (30.0, 34.0): add(s[0], bell(587.3, 4.0, 0.4), at, 0.10, True); add(s[1], bell(880, 4.0, 0.4), at + 1.0, 0.08, True)
    hall(s, -33, "title")
    s = strings(32, [D, G, Bm, G], 0.045)                             # the New Author: the same steps, in the light, and climbing
    up = [293.7, 440, 370, 392, 293.7, 587.3, 440, 370, 440, 587.3]
    for k, f in enumerate(up): note(s, f, 1.0 + k * 1.6, 0.55, 0.3 + 0.4 * (k % 2)); note(s, f * 2, 17.0 + k * 1.4, 0.32, 0.7 - 0.4 * (k % 2)); note(s, f / 2, 17.0 + k * 1.4, 0.3)
    hall(s, -32, "end_author")
    s = strings(32, [Dm, Gm, Dm, A], 0.045)                           # the Eternal Library: the tune held to a clock's beat, round and round
    for k in range(32): add(s[k % 2], body("oak", push(0.7), 0.1, 0.7), k * 1.0, 0.22, True)
    for r in range(2):
        for k in range(8): note(s, THEME[k % 5], r * 16.0 + k * 2.0, 0.5)
    for k in range(2): add(s[k], bell(293.7, 4.0, 0.4), 16.0 * k, 0.16, True)
    hall(s, -32, "end_library")
    s = strings(36, [Dm, F, Bb, Dm], 0.03) + wide(36, 200, 800, 0.10)   # the Last Page: the tune comes apart, a note missing here and there
    for k, f in enumerate(THEME):
        if k not in (3, 6, 8): note(s, f, 1.5 + k * 3.2 + rng.uniform(0, 0.5), 0.5 * (1 - 0.05 * k), rng.uniform(0.2, 0.8), 4.2)
    s = s + around(36, lambda: grains(1.4, 80, lambda: click(2000, 8000, 0.4), lambda u: np.sin(np.pi * u)), 6, 0.25)
    hall(s, -33, "end_page")
    s = strings(36, [Bb, F, C, Dm], 0.028)                             # the epilogue: five notes, and one left hanging
    for k, f in enumerate([293.7, 440, 349.2, 392, 440, 587.3]): note(s, f, 2.0 + k * 3.6, 0.5, 0.35 + 0.3 * (k % 2), 5.0)
    hall(s, -34, "epilogue")

def feedback():
    """What answers him: a puzzle settled, a book finished, a blow taken, and the ground under each world."""
    for i, notes in enumerate([[293.7, 440, 587.3], [349.2, 440, 698.5], [293.7, 392, 587.3]]):
        s = silence(2.0)
        add(s, sweep(0.9, 220, 1100, 0.7) * bump(0.9, 0.4), 0, 0.5)
        for k, f in enumerate(notes): add(s, pluck(f, 1.7), 0.10 + 0.13 * k, 0.6); add(s, bell(f * 2, 1.2, 0.3), 0.10 + 0.13 * k, 0.05)
        save(f"solve{i + 1}", room(s, 1.8, 0.4), -9)
    s = silence(4.4)
    for k, f in enumerate(THEME[:5]): add(s, pluck(f, 3.0), 0.42 * k, 0.6); add(s, pluck(f / 2, 3.0), 0.42 * k, 0.3)
    add(s, bell(587.3, 2.6, 0.4), 2.1, 0.12); add(s, body("cover", push(6), 0.4, 1.8), 0, 0.3)
    save("finished", room(s, 2.8, 0.5), -8)
    s = silence(0.8)
    add(s, thump(0.4, 170, 60, 0.07), 0, 1.0); add(s, body("cover", push(5), 0.3, 1.3), 0, 0.8); add(s, paper(0.4, 0.8), 0.01, 1.1); add(s, noise(0.2, 300, 1800) * hit(0.2, 0.002, 0.04), 0, 0.5)
    save("hurt", room(s, 0.9, 0.25), -6)
    def foot(make):
        s = silence(0.32); add(s, make(), 0, 1); add(s, make(), rng.uniform(0.05, 0.07), 0.5); add(s, thump(0.12, 140, 90, 0.018), 0, 0.3); return s
    def grass(): return grains(0.2, 260, lambda: click(1200, 6500, rng.uniform(0.3, 1.0)), lambda u: (1 - u) ** 1.5) + noise(0.2, 700, 3500) * bump(0.2, 0.25) * 0.5
    def metal(): return body("iron", push(rng.uniform(3, 5)), 0.25, rng.uniform(1.2, 1.6))
    def glassy(): return body("stone", push(2.5), 0.25, 0.8) * 0.7 + ring(0.25, [rng.uniform(1500, 1900), rng.uniform(3300, 3900)], [0.05, 0.02], [0.35, 0.2])
    def leaf(): return paper(0.16, 0.8, lambda u: (1 - u) ** 1.4) * 0.9 + body("cover", push(6), 0.16, 1.2) * 0.6
    for name, make, level in [("grass", grass, -15), ("metal", metal, -14), ("glass", glassy, -14), ("paper", leaf, -13)]:
        for i in range(5): save(f"step_{name}{i + 1}", room(foot(make), 0.7, 0.2), level)
    # things that go on sounding where they stand
    s = noise(6.0, 500, 5000) * 0.35 + noise(6.0, 200, 700) * 0.3
    x = silence(6.0)
    for _ in range(150):
        L = rng.uniform(0.03, 0.09); y = t(L)
        add(x, np.sin(2 * np.pi * (rng.uniform(400, 1500) * y + 1500 * y * y)) * np.exp(-y / 0.015), rng.uniform(0, 6), rng.uniform(0.05, 0.35), True)
    loop("water", s + x, -26, SFX)
    s = noise(5.0, 70, 420) * 0.5 * (1 + 0.3 * np.sin(2 * np.pi * 2 * t(5.0) / 5.0)) + grains(5.0, 26, lambda: click(700, 6000, rng.uniform(0.3, 1.8)), wrap=True) * 0.6
    loop("fire", s, -28, SFX)
    s = sum(np.sin(2 * np.pi * round(f * 8) / 8 * t(8.0) + rng.uniform(0, 6)) * (0.6 + 0.4 * np.sin(2 * np.pi * (k + 1) * t(8.0) / 8.0 + k)) / (k + 1) for k, f in enumerate([293.7, 440, 587.3, 880]))
    loop("index", s * 0.2 + noise(8.0, 1200, 4000) * 0.02, -30, SFX)

def heat():
    """What is laid over a boss's air as he comes nearer his end: the same beat, the same length, so it can come in at any moment."""
    s = np.zeros(n(S))
    for k in range(80):
        add(s, thump(0.25, 130, 62, 0.05), k * 0.4, [0.7, 0.25, 0.45, 0.25][k % 4], True)
        if k % 2: add(s, noise(0.1, 2200, 7000) * hit(0.1, 0.002, 0.02), k * 0.4, 0.25, True)
    for k in range(10):
        add(s, sum(np.sin(2 * np.pi * f * t(3.2)) for f in (146.8, 155.6, 220)) * bump(3.2, 0.7), k * 3.2, 0.10, True)
    loop("tale", room(s, 1.4, 0.35, wrap=True), -36, "audio/heat")
    s = np.zeros(n(S))
    for k in range(64):
        add(s, body("iron", push(0.7), 0.12, 0.55 if k % 4 else 1.2), k * 0.5, 0.5 if k % 4 == 0 else 0.25, True)
        if k % 2 == 0: add(s, thump(0.3, 110, 55, 0.07), k * 0.5, 0.6, True)
    for k in range(16):
        add(s, pluck([196, 233.1, 293.7, 277.2][k // 2 % 4], 1.8), k * 2.0, 0.35, True)
    loop("keeper", room(s, 1.8, 0.45, wrap=True), -36, "audio/heat")

def polish():
    global rng
    for seed, make in enumerate([feedback, books, music, heat]):
        rng = np.random.default_rng(40 + seed)
        make()

if "polish" in sys.argv:                     # `make_sounds.py polish` makes only these
    polish()
    sys.exit()
if "encounters" not in sys.argv:             # `make_sounds.py encounters` makes only the last ones
    wanderer(); world(); paper_and_books(); people(); ambience(); tower_bells()
encounters()
polish()
