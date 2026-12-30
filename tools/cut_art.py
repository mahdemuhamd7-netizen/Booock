#!/usr/bin/env python3
"""Cuts the painted sheets in art_src/ into the pictures the game uses. Run from the project root.

Sheets on magenta are keyed by colour; each object is found by its own outline. Needs numpy, scipy, OpenCV, Pillow.
"""
import os
import sys
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageOps
from scipy import ndimage as nd
from scipy.spatial import cKDTree

SRC = "art_src/"


def key(name, ink=True):
    """A sheet with its magenta made clear, and the pink fringe taken off the edges."""
    img = Image.open(SRC + name + ".webp").convert("RGB")
    if img.width < 2000:                              # clocks_props2 and 3 are small previews of their sheets
        img = img.resize((2304, 2304 * img.height // img.width), Image.LANCZOS)
    a = np.asarray(img).astype(np.float32) / 255
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = np.minimum(r, b) - g                       # 0.75+ on the backdrop, about 0 on the art
    back = np.median(pink[:40])                       # how pink this sheet's own backdrop came out
    alpha = 1 - np.clip((pink - 0.12) / (back * 0.8 - 0.12), 0, 1)
    spill = np.clip(pink, 0, None) * (alpha < 1)
    out = np.dstack([np.clip(r - spill, 0, 1), g, np.clip(b - spill, 0, 1), alpha])
    out[alpha < 0.02] = 0
    return inked(out) if ink else out


def flat(a):
    """Airbrushed shading settled into flat patches with their edges kept, the way a page is inked."""
    b = (a * 255).astype(np.uint8)
    for _ in range(3):
        b = cv2.bilateralFilter(b, 9, 26, 7)
    return b


def palette():
    """The one small set of inks everything is painted with, taken once from the sheets themselves."""
    if not os.path.exists(SRC + "inks.png"):
        some = []
        rng = np.random.default_rng(1)
        for n in ("clocks_sky", "clocks_houses", "clocks_tiles", "clocks_props", "ui"):
            a = np.asarray(Image.open(SRC + n + ".webp").convert("RGB")).reshape(-1, 3)
            a = a[rng.integers(0, len(a), 60000)].astype(int)
            some.append(a[np.minimum(a[:, 0], a[:, 2]) - a[:, 1] < 25][:20000])
        lab = cv2.cvtColor(np.concatenate(some).astype(np.uint8)[None], cv2.COLOR_RGB2LAB)[0].astype(np.float32)
        cv2.setRNGSeed(1)
        _, _, mid = cv2.kmeans(lab, 44, None, (3, 40, 0.5), 3, cv2.KMEANS_PP_CENTERS)
        Image.fromarray(cv2.cvtColor(mid.round().astype(np.uint8)[None], cv2.COLOR_LAB2RGB)).save(SRC + "inks.png")
    return np.asarray(Image.open(SRC + "inks.png").convert("RGB"))


def inked(a):
    """Flat patches of the shared inks. A little of the smooth picture is left in, so nothing bands harshly."""
    rgb = flat(a[..., :3])
    inks = palette()
    cube = np.stack(np.meshgrid(*[np.arange(0, 256, 4)] * 3, indexing="ij"), -1).reshape(1, -1, 3).astype(np.uint8)
    lab = cv2.cvtColor(cube, cv2.COLOR_RGB2LAB)[0].astype(np.float32)
    want = cv2.cvtColor(inks.astype(np.uint8), cv2.COLOR_RGB2LAB)[0].astype(np.float32)
    near = cKDTree(want).query(lab)[1].reshape(64, 64, 64)
    q = rgb >> 2
    out = inks[0][near[q[..., 0], q[..., 1], q[..., 2]]] * 0.8 + rgb * 0.2
    return np.dstack([out.astype(np.float32) / 255, a[..., 3:]])


def dusk(a):
    """The night painting in the city's own colours: umber dark, and an amber light low in it."""
    light = a[..., :3] @ np.array([0.3, 0.59, 0.11])
    at = [0.10, 0.17, 0.25, 0.33, 0.48, 0.63, 0.85]
    ramp = np.array([[0.05, 0.034, 0.042], [0.105, 0.062, 0.062], [0.19, 0.11, 0.092], [0.31, 0.18, 0.125], [0.60, 0.37, 0.2], [0.96, 0.71, 0.42], [1.0, 0.88, 0.64]])
    out = np.stack([np.interp(light, at, ramp[:, c]) for c in range(3)], -1)
    return np.dstack([out.astype(np.float32), a[..., 3:]])


def sand():
    """A square of heaped sand that meets itself on every side: settled drifts, each with a lit lip, and loose grains."""
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n * 2 * np.pi
    rng = np.random.default_rng(5)
    warp = 0.9 * np.sin(x + 0.7) + 0.5 * np.sin(2 * x + y) + 0.35 * np.sin(3 * x - y + 2)
    drift = ((6 * y + warp * 0.8) / (2 * np.pi)) % 1.0
    grain = nd.gaussian_filter(rng.standard_normal((n, n)), 1.1, mode="wrap")
    grain /= grain.std()
    level = 0.45 + 0.28 * (1 - drift) ** 2 + np.where(grain > 1.7, 0.16, 0) - np.where(grain < -1.7, 0.14, 0)
    level = np.where(drift > 0.97, 0.3, level)
    ramp = np.array([[0.2, 0.12, 0.08], [0.36, 0.22, 0.125], [0.5, 0.32, 0.17], [0.66, 0.44, 0.23], [0.86, 0.62, 0.35]])
    k = np.clip(np.round(level * 5) - 1, 0, 4).astype(int)
    return image(np.dstack([ramp[k], np.ones((n, n))]).astype(np.float32))


def beings(folk, props):
    """The city's own beings: the lantern-head as drawn, and two more put together from its made things."""
    out = {"lantern": [image(p[4]) for p in folk[:4]], "dial": [], "cog": []}
    turnkey = image(folk[8][4][0:105, 15:128])
    small = image(folk[9][4][55:170, 345:396])
    face = image(props[3][4]).resize((150, 152), Image.LANCZOS)
    gear = image(props[8][4]).resize((156, 158), Image.LANCZOS)
    for kind, head in (("dial", face), ("cog", gear)):
        for i, p in enumerate(folk[4:8]):
            body = p[4].copy()
            body[:140, : 196 if i == 2 else None] = 0            # the drawn head goes, a raised arm stays
            if kind == "cog":
                body[..., :3] *= np.array([1.12, 0.84, 0.68])
            c = Image.new("RGBA", (440, 520))
            at = (90, 100)
            if kind == "cog":
                c.alpha_composite(turnkey.resize((150, 140), Image.LANCZOS), (22, 205))
            b = image(body)
            c.alpha_composite(b, at)
            if kind == "cog" and i in (1, 2):
                c.alpha_composite(small, [(at[0] + 215, at[1] + 70), (at[0] + 200, at[1] - 48)][i - 1])
            h = Image.new("RGBA", (200, 200))
            d = ImageDraw.Draw(h)
            if kind == "cog":
                d.ellipse((62, 62, 138, 138), fill=(24, 17, 16, 255))
            h.alpha_composite(head, (100 - head.width // 2, 100 - head.height // 2))
            if kind == "cog":
                eyes = [(84, 100, 9, 12), (113, 100, 9, 12)]
            else:
                eyes = [(92, 98, 11, 16), (128, 98, 9, 15)]
            for x, y, rx, ry in eyes:
                if kind == "dial":
                    d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=(26, 18, 16, 255))
                    d.ellipse((x - 3, y - 7, x + 4, y + 1), fill=(255, 214, 128, 255))
                else:
                    d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=(255, 205, 110, 255))
            h = h.rotate(20 if i == 3 else 0, Image.BICUBIC)
            c.alpha_composite(h, (at[0] + 142 - 100, at[1] + 82 - 100))
            out[kind].append(c.crop(c.getbbox()))
    return out


def pieces(rgba, least=2500):
    """Every separate object, row by row and left to right, as (y0, y1, x0, x1, picture)."""
    lab, n = nd.label(nd.binary_dilation(rgba[..., 3] > 0.3, iterations=5))
    found = []
    for i, s in enumerate(nd.find_objects(lab)):
        mask = lab[s] == i + 1
        if (rgba[..., 3][s] * mask).sum() < least:
            continue
        cut = rgba[s].copy()
        cut[~mask] = 0
        ys, xs = np.where(cut[..., 3] > 0.3)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        found.append((s[0].start + y0, s[0].start + y1, s[1].start + x0, s[1].start + x1, cut[y0:y1, x0:x1]))
    rows = []
    for p in sorted(found, key=lambda p: (p[0] + p[1]) / 2):
        mid = (p[0] + p[1]) / 2
        if rows and mid - rows[-1][0] < rgba.shape[0] * 0.2:
            rows[-1][1].append(p)
        else:
            rows.append((mid, [p]))
    return [p for _, row in rows for p in sorted(row, key=lambda p: p[2])]


def image(arr):
    return Image.fromarray((np.clip(arr, 0, 1) * 255).round().astype(np.uint8), "RGBA")


def shrink(img, k):
    """Resized with its colour weighed by alpha, so no dark or pink rim appears."""
    return img.convert("RGBa").resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS).convert("RGBA")


# --- the city of stopped clocks -------------------------------------------------------------------

CITY = "worlds/books/stopped_clocks/art/"
STREET = 0.78              # sheet pixels to picture pixels: pictures are twice their size in the world


def save(img, path):
    if img.mode == "RGBA" and not np.asarray(img)[..., 3].min() > 250 and not path.endswith("ground.png"):
        img = ImageOps.expand(img, 2)                # a clear rim, so a repeating canvas never shows its far edge
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, **({"quality": 92} if path.endswith(".webp") else {}))


def seamless(a, edge=0.14):
    """A tile whose ends run into each other: its last part fades into what comes before its start."""
    for axis in (0, 1):
        n = int(a.shape[axis] * edge)
        w = np.linspace(0, 1, n).reshape((-1, 1, 1) if axis == 0 else (1, -1, 1))
        m = a.shape[axis] - n
        cut = lambda lo, hi: a[lo:hi] if axis == 0 else a[:, lo:hi]
        a = np.concatenate([cut(0, n) * w + cut(m, m + n) * (1 - w), cut(n, m)], axis=axis)
    return a


def clocks():
    sky = np.asarray(Image.open(SRC + "clocks_sky.webp").convert("RGB")) / 255.0
    save(image(dusk(inked(np.dstack([sky, np.ones(sky.shape[:2])])))).convert("RGB"), CITY + "sky.webp")
    save(sand(), CITY + "sand.png")
    houses = pieces(key("clocks_houses"))
    assert len(houses) == 6, len(houses)
    for n, p in zip(("house_wide", "house_tall", "shop", "arch", "lamp", "street_clock"), houses):
        save(shrink(image(p[4]), STREET), CITY + n + ".png")
    t = pieces(key("clocks_tiles"))
    assert len(t) == 7, len(t)
    for n, p in zip(("ground", "brick", "window", "stone", "plank", "roof", "balcony"), t):
        a = p[4]
        if n in ("brick", "stone"):
            a = seamless(a[8:-8, 8:-8])
        elif n == "ground":
            a = a[4:-6, 24:-24]
            e = 60                                       # only its two ends are matched, not top to bottom
            w = np.linspace(0, 1, e).reshape(1, -1, 1)
            a = np.concatenate([a[:, :e] * w + a[:, -e:] * (1 - w), a[:, e:-e]], axis=1)
        save(shrink(image(a), 0.75), CITY + n + ".png")
    props = pieces(key("clocks_props"))
    assert len(props) == 10, len(props)
    size = {"lever": 90, "handle": 90, "deck": 60, "face": 420, "bird": 110, "wheel": 110, "bench": 96, "fountain": 200, "gear": 260, "page": 130}
    for (n, h), p in zip(size.items(), props):
        save(shrink(image(p[4]), h / p[4].shape[0]), CITY + n + ".png")
    more = {"clocks_props2": {"book": 150, "board": 150, "note": 110, "glass": 150, "bell": 110, "bird_up": 90, "bird_down": 90, "watch": 150, "mirror": 150, "column": 170, "wheel_big": 330, "crate": 110},
            "clocks_props3": {"stall": 220, "sack": 100, "post": 80, "trough": 110, "horn": 160, "lens": 130, "crank": 150, "cloth": 150, "hand": 330, "dial_glass": 330, "lift": 180, "pulley": 150}}
    for sheet, names in more.items():
        found = pieces(key(sheet))
        assert len(found) == 12, (sheet, len(found))
        for (n, h), p in zip(names.items(), found):
            a = p[4]
            if n == "wheel_big":                         # without its teeth, so its holes come out near the rim
                yy, xx = np.ogrid[:a.shape[0], :a.shape[1]]
                a = a.copy()
                a[(yy - a.shape[0] / 2) ** 2 + (xx - a.shape[1] / 2) ** 2 > (a.shape[0] * 0.37) ** 2] = 0
                cut = round(a.shape[0] * 0.13)
                a = a[cut:-cut, cut:-cut]
            save(shrink(image(a), h / a.shape[0]), CITY + n + ".png")
    folk = pieces(key("clocks_people"))
    assert len(folk) == 12, len(folk)
    for n, four in beings(folk, props).items():
        k = 156.0 / four[0].height
        for i, img in enumerate(four):
            save(shrink(img, k), CITY + "%s_%d.png" % (n, i))


def effects():
    """The effects stand on black: how bright a point is becomes how solid it is."""
    a = np.asarray(Image.open(SRC + "fx.webp").convert("RGB")).astype(np.float32) / 255
    h, w = a.shape[:2]
    rows = [(0.02, 0.23), (0.26, 0.40), (0.47, 0.59), (0.61, 0.78), (0.80, 0.96)]
    lefts = [(0.0, 0.155), (0.155, 0.305), (0.305, 0.465), (0.465, 0.63), (0.63, 0.80), (0.80, 0.985)]
    for r, name in enumerate(("slash", "dust", "land", "burst", "bit")):
        cells = []
        for x0, x1 in lefts:
            c = a[int(rows[r][0] * h): int(rows[r][1] * h), int(x0 * w): int(x1 * w)]
            alpha = c.max(axis=2)
            alpha = np.where(alpha < 0.05, 0, alpha)
            if name in ("slash", "dust", "land"):
                alpha = np.clip(alpha * 1.6, 0, 1)       # paint, not light
            cells.append(np.dstack([c / np.maximum(alpha, 0.05)[..., None], alpha]))
        if name == "bit":
            for i, c in enumerate(cells):
                ys, xs = np.where(c[..., 3] > 0.03)
                cy, cx = (ys.min() + ys.max()) // 2, (xs.min() + xs.max()) // 2
                half = max(np.ptp(ys), np.ptp(xs)) // 2 + 3
                pad = np.pad(c, ((half, half), (half, half), (0, 0)))
                save(shrink(image(pad[cy: cy + 2 * half, cx: cx + 2 * half]), 64 / (2 * half)), "effects/art/%s.png" % ("glow", "spark", "mote", "scrap", "drop", "star")[i])
            continue
        wide = max(c.shape[1] for c in cells) + 40
        out = []
        for c in cells:
            xs = np.where(c[..., 3].max(axis=0) > 0.1)[0]
            mid = (xs.min() + xs.max()) // 2 if name != "slash" else xs.max() + 6 - wide // 2      # strokes share their outer edge
            pad = np.pad(c, ((0, 0), (wide, wide), (0, 0)))
            out.append(pad[:, mid + wide - wide // 2: mid + wide - wide // 2 + wide])
        save(shrink(image(np.concatenate(out, axis=1)), 0.5), "effects/art/%s.png" % name)



def interface():
    sheet = key("ui")
    h, w = sheet.shape[:2]
    top = pieces(sheet[: int(h * 0.36)])
    assert len(top) == 4, len(top)
    for (n, tall), p in zip({"button": 256, "ring": 340, "knob": 150, "panel": 240}.items(), top):
        save(shrink(image(p[4]), tall / p[4].shape[0]), "ui/art/%s.png" % n)
    rows = [(0.37, 0.64, ("jump", "slash", "dash", "watch", "hand", "talk")), (0.67, 0.93, ("book", "eye", "door", "gear", "swap", "ear"))]
    cuts = [0.0, 0.185, 0.335, 0.505, 0.66, 0.805, 1.0]
    for y0, y1, names in rows:
        for i, n in enumerate(names):
            c = sheet[int(y0 * h): int(y1 * h), int(cuts[i] * w): int(cuts[i + 1] * w)]
            ys, xs = np.where(c[..., 3] > 0.3)
            c = c[ys.min(): ys.max() + 1, xs.min(): xs.max() + 1]
            side = max(c.shape[:2])
            box = np.zeros((side, side, 4), np.float32)
            y, x = (side - c.shape[0]) // 2, (side - c.shape[1]) // 2
            box[y: y + c.shape[0], x: x + c.shape[1]] = c
            save(shrink(image(box), 144 / side), "ui/art/%s.png" % n)


if __name__ == "__main__":
    for what in sys.argv[1:] or ["clocks", "effects", "interface"]:
        globals()[what]()
