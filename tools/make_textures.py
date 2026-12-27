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

def courses(height, wmin, wmax, seed):
    # cut stone laid in courses: for each pixel, which block it is in and how far it is from that
    # block's four edges, on a wrapping tile (every course's widths add up to N)
    r = np.random.default_rng(seed)
    block = np.zeros((N, N), int)
    left = np.zeros((N, N)); right = np.zeros((N, N)); top = np.zeros((N, N)); bottom = np.zeros((N, N))
    y, x = np.mgrid[0:N, 0:N]
    k = 0
    for c in range(N // height):
        ws = []
        while sum(ws) < N - wmax:
            ws.append(int(r.integers(wmin, wmax)))
        ws.append(N - sum(ws))
        x0 = int(r.integers(0, N))
        for w in ws:
            rows = slice(c * height, (c + 1) * height)
            dx = (x[rows] - x0) % N
            inb = dx < w
            block[rows][inb] = k
            left[rows] = np.where(inb, dx, left[rows])
            right[rows] = np.where(inb, w - 1 - dx, right[rows])
            top[rows] = np.where(inb, y[rows] - c * height, top[rows])
            bottom[rows] = np.where(inb, (c + 1) * height - 1 - y[rows], bottom[rows])
            x0 = (x0 + w) % N
            k += 1
    return block, left, right, top, bottom, k

def stone():
    # dressed blocks, each a little lighter or darker than its neighbours, the top and left edge catching
    # the light and the lower edge in shadow, deep mortar between, worn corners, pits and a few cracks
    block, l, rt, t, b, count = courses(32, 44, 104, 11)
    tone = np.random.default_rng(12).normal(0, 0.22, count)[block]
    v = noise(6, 1) * 0.45 + noise(40, 2) * 0.55 + tone
    edge = np.minimum(np.minimum(l, rt), np.minimum(t, b))
    v = np.where((t < 3) | (l < 2), v + 0.55, v)
    v = np.where((b < 3) | (rt < 2), v - 0.55, v)
    corner = np.minimum(np.maximum(np.minimum(l, rt), 0), np.maximum(np.minimum(t, b), 0))
    worn = (corner < 4) & (np.minimum(l, rt) + np.minimum(t, b) < 6)
    v = np.where(worn, -0.8, v)
    v = np.where(edge < 1.5, -1.0, v)
    gap = cells(9, 3)
    crack = (gap < 1.1) & (noise(30, 14) > 0.12)
    v = np.where(crack, -0.95, v)
    pits = np.random.default_rng(4).random((N, N)) < 0.006
    v = np.where(pits, -0.9, v)
    return speck(v, 0.42)

def wood():
    # boards 32 high with dark seams, grain that waves round knots, a nail at each end of a board
    y, x = np.mgrid[0:N, 0:N].astype(float)
    block, l, rt, t, b, count = courses(32, 90, 200, 15)
    tone = np.random.default_rng(16).normal(0, 0.2, count)[block]
    warp = noise(5, 5) * 30
    v = np.sin((y + warp) * 2 * np.pi / 7.0) * 0.28 + noise(60, 6) * 0.5 + tone
    for kx, ky in np.random.default_rng(7).random((6, 2)) * N:
        dx = np.minimum(np.abs(x - kx), N - np.abs(x - kx)); dy = np.minimum(np.abs(y - ky), N - np.abs(y - ky))
        d = np.sqrt((dx / 2.2) ** 2 + dy ** 2)
        v = np.where(d < 4.5, v - 0.7 * (4.5 - d) / 4.5, v)
        v = np.where(np.abs(d - 6.5) < 0.8, v - 0.35, v)
    v = np.where(t < 2, v + 0.5, v)
    v = np.where((b < 2) | (np.minimum(l, rt) < 1.5), -1.0, v)
    end = np.minimum(l, rt)
    nail = (t - 15.5) ** 2 + (end - 7) ** 2 < 5.0
    v = np.where(nail, -1.0, v)
    v = np.where((t - 14.8) ** 2 + (end - 6.4) ** 2 < 1.0, 0.9, v)
    return speck(v, 0.38)

def paper():
    return speck(noise(80, 8) * 0.8 + noise(6, 9) * 0.9, 0.22)

for name, f in [("stone", stone), ("wood", wood), ("paper", paper)]:
    Image.fromarray(f(), "RGBA").save("resources/textures/%s.png" % name)
    print("saved", name)
