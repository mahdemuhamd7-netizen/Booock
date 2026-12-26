"""Writes the seamless surface textures used by systems/art/textures.gd.
python3 tools/make_textures.py   (needs numpy and Pillow)
Each tile is light and dark specks with alpha, laid over the flat colours the game already draws."""
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(7)

def noise(scale, seed):
    # periodic noise: random phases kept only at low frequencies, so the tile wraps without a seam
    r = np.random.default_rng(seed)
    f = np.fft.fftfreq(N) * N
    fx, fy = np.meshgrid(f, f)
    k = np.sqrt(fx ** 2 + fy ** 2)
    amp = np.exp(-(k / scale) ** 2) * (k > 0)
    spec = amp * np.exp(2j * np.pi * r.random((N, N)))
    n = np.real(np.fft.ifft2(spec))
    return (n - n.min()) / (n.max() - n.min()) - 0.5

def cells(count, seed):
    # distance to the nearest of `count` points, on a wrapping tile: thin dark cracks where two meet
    r = np.random.default_rng(seed)
    pts = r.random((count, 2)) * N
    y, x = np.mgrid[0:N, 0:N]
    d = []
    for px, py in pts:
        dx = np.abs(x - px); dx = np.minimum(dx, N - dx)
        dy = np.abs(y - py); dy = np.minimum(dy, N - dy)
        d.append(np.sqrt(dx ** 2 + dy ** 2))
    d = np.sort(np.stack(d), axis=0)
    return d[1] - d[0]

def speck(v, most):
    a = np.clip(np.abs(v), 0, 1) * most
    out = np.zeros((N, N, 4), np.uint8)
    light = v > 0
    out[..., 0] = np.where(light, 255, 0)
    out[..., 1] = np.where(light, 242, 0)
    out[..., 2] = np.where(light, 217, 0)
    out[..., 3] = (np.where(light, a * 0.35, a) * 255).astype(np.uint8)
    return out

def stone():
    v = noise(6, 1) * 0.55 + noise(40, 2) * 0.8 + noise(110, 10) * 0.5
    gap = cells(14, 3)
    v = np.where(gap < 2.0, v - 0.9 * (2.0 - gap) / 2.0, v)
    pits = np.random.default_rng(4).random((N, N)) < 0.004
    v = np.where(pits, -0.9, v)
    return speck(v, 0.28)

def wood():
    y, x = np.mgrid[0:N, 0:N].astype(float)
    warp = noise(5, 5) * 30
    v = np.sin((y + warp) * 2 * np.pi / 9.0) * 0.25 + noise(60, 6) * 0.6
    v = np.where((y % 64) < 2, -1.0, v)
    knots = cells(5, 7)
    v = np.where(knots < 5, v - 0.5 * (5 - knots) / 5, v)
    return speck(v, 0.3)

def paper():
    return speck(noise(80, 8) * 0.8 + noise(6, 9) * 0.9, 0.22)

for name, f in [("stone", stone), ("wood", wood), ("paper", paper)]:
    Image.fromarray(f(), "RGBA").save("resources/textures/%s.png" % name)
    print("saved", name)
