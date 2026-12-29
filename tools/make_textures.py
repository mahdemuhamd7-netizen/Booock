"""Writes the seamless paper used by systems/art/textures.gd.
python3 tools/make_textures.py   (needs numpy and Pillow)
Stone and wood come from tools/draw_art.py. The tile is light and dark specks with alpha, laid over the flat colours the game already draws."""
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

def speck(v, most):
    a = np.clip(np.abs(v), 0, 1) * most
    out = np.zeros((N, N, 4), np.uint8)
    light = v > 0
    out[..., 0] = np.where(light, 255, 0)
    out[..., 1] = np.where(light, 242, 0)
    out[..., 2] = np.where(light, 217, 0)
    out[..., 3] = (np.where(light, a * 0.35, a) * 255).astype(np.uint8)
    return out

def paper():
    return speck(noise(80, 8) * 0.8 + noise(6, 9) * 0.9, 0.22)

for name, f in [("paper", paper)]:
    Image.fromarray(f(), "RGBA").save("resources/textures/%s.png" % name)
    print("saved", name)
