#!/usr/bin/env python3
"""Draws the pictures of the places that have no painted sheet: the clay town, the town still being built, the
town of shadows, and the library's stone, wood and books. Ink line, flat colour, one hard shadow, a gold rim on
the lit side, the way the painted city looks. Run from the project root: python3 tools/draw_art.py [name ...]
"""
import os
import sys
import cv2
import numpy as np
from PIL import Image

S = 4                                    # drawn at four times the world, kept at two
INK = (0.085, 0.055, 0.055)
GOLD = (0.97, 0.74, 0.44)
GLOW = (1.0, 0.74, 0.4)


def noise(h, w, size, seed, wrap=False):
    """Smooth noise from -1 to 1, its lumps about `size` across."""
    rng = np.random.default_rng(seed)
    gh, gw = max(2, round(h / size)), max(2, round(w / size))
    g = rng.uniform(-1, 1, (gh, gw)).astype(np.float32)
    if wrap:
        g = np.pad(g, ((2, 2), (2, 2)), mode="wrap")
        a = cv2.resize(g, (round(w * (gw + 4) / gw), round(h * (gh + 4) / gh)), interpolation=cv2.INTER_CUBIC)
        y, x = round(h * 2 / gh), round(w * 2 / gw)
        return a[y:y + h, x:x + w]
    return cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC)


EDGE = cv2.BORDER_CONSTANT                 # a picture that runs on past its own edge has no lit rim there: opaque() sets it


def moved(m, dx, dy):
    return cv2.warpAffine(m, np.float32([[1, 0, dx * S], [0, 1, dy * S]]), (m.shape[1], m.shape[0]), borderMode=EDGE)


def c3(col, k=1.0):
    return np.clip(np.array(col[:3], np.float32) * k, 0, 1)


class Pic:
    """One picture. Points are in world units from its top left. The light comes from the left."""

    def __init__(self, w, h, seed=1, rim=GOLD, ink=INK):
        self.w, self.h, self.seed, self.rim, self.ink = w, h, seed, rim, ink
        self.rgb = np.zeros((round(h * S), round(w * S), 3), np.float32)
        self.a = np.zeros(self.rgb.shape[:2], np.float32)
        self.rng = np.random.default_rng(seed)
        H, W = self.a.shape
        self.blot = noise(H, W, 26 * S, seed) * 0.6 + noise(H, W, 9 * S, seed + 1) * 0.4
        self.grit = noise(H, W, 1.6 * S, seed + 2)

    def mask(self, pts):
        m = np.zeros(self.a.shape, np.uint8)
        cv2.fillPoly(m, [np.round(np.array(pts, np.float32) * S * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
        return m.astype(np.float32) / 255

    def lay(self, m, col, alpha=1.0):
        k = (m * alpha)[..., None]
        self.rgb = self.rgb * (1 - k) + c3(col) * k

    def ink_round(self, m, wide):
        k = max(3, int(wide * S) * 2 + 1)
        o = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k)))
        self.lay(o, self.ink)
        self.a = np.maximum(self.a, o)

    def shape(self, pts, col, side=0.0, under=0.0, rim=1.6, ink=1.6, rough=0.14, inside=None):
        """A filled shape: `side` is the width of its shadow on the right, `under` of the one below its top."""
        m = pts if isinstance(pts, np.ndarray) and pts.ndim == 2 and pts.shape == self.a.shape else self.mask(pts)
        if inside is not None:
            m = m * inside
        if ink:
            self.ink_round(m, ink)
        self.lay(m, col)
        self.a = np.maximum(self.a, m)
        if rough:
            self.lay(m * (self.blot > 0.24), c3(col, 1 + rough), 0.8)
            self.lay(m * (self.blot < -0.26), c3(col, 1 - rough), 0.8)
            self.lay(m * (self.grit < -0.62), c3(col, 1 - rough * 1.6), 0.7)
        if side:
            self.lay(m * (1 - moved(m, -side, 0)), c3(col, 0.62) * np.array([0.95, 0.92, 1.06]))
        if under:
            self.lay(m * (1 - moved(m, 0, under)), c3(col, 0.6))
        if rim:
            self.lay(m * (1 - moved(m, rim, rim * 0.5)), self.rim, 0.85)
        return m

    def box(self, x, y, w, h, col, **k):
        return self.shape([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], col, **k)

    def line(self, pts, col=None, wide=1.4, alpha=1.0, inside=None):
        m = np.zeros(self.a.shape, np.uint8)
        cv2.polylines(m, [np.round(np.array(pts, np.float32) * S * 16).astype(np.int32)], False, 255, max(1, round(wide * S)), cv2.LINE_AA, 4)
        m = m.astype(np.float32) / 255
        if inside is not None:
            m = m * inside
        self.lay(m, self.ink if col is None else col, alpha)
        self.a = np.maximum(self.a, m * alpha)

    def beam(self, a, b, wide, col, **k):
        a, b = np.array(a, float), np.array(b, float)
        n = b - a
        n = np.array([-n[1], n[0]]) / np.hypot(*n) * wide / 2
        return self.shape([a + n, b + n, b - n, a - n], col, **({"rough": 0.1, "rim": 1.0, "ink": 1.3} | k))

    def glow(self, x, y, r, col=GLOW, alpha=0.5):
        """Lamplight on what is already drawn, in two hard steps."""
        yy, xx = np.ogrid[:self.a.shape[0], :self.a.shape[1]]
        d = np.hypot(xx / S - x, yy / S - y) / r + self.blot * 0.08
        for step, k in ((1.0, 0.35), (0.62, 0.45)):
            self.lay((d < step).astype(np.float32) * (self.a > 0.5), np.array(col), alpha * k * 0.5)

    def blocks(self, m, col, bw, bh, gap=1.0, wild=0.16, wrap=None):
        """Courses of stones, each its own shade, each with its own lit edge."""
        ys, xs = np.where(m > 0.5)
        if not len(ys):
            return
        x0, x1, y0, y1 = xs.min() / S, xs.max() / S, ys.min() / S, ys.max() / S
        self.lay(m, c3(col, 0.36))
        row = 0
        y = y0
        while y < y1:
            n = max(1, round((x1 - x0) / bw))
            edges = [x0 + (x1 - x0) * k / n + (0 if k in (0, n) and not wrap else ((row % 2) * 0.5 + self.rng.uniform(-0.14, 0.14)) * bw) for k in range(n + 1)]
            if wrap:
                edges[-1] = edges[0] + (x1 - x0)
            for a, b in zip(edges, edges[1:]):
                tone = c3(col, 1 + self.rng.uniform(-wild, wild))
                j = self.rng.uniform(-0.7, 0.7, 8)
                for off in ((0, x0 - x1, x1 - x0) if wrap else (0,)):
                    p = [(a + gap + off, y + gap + j[0]), (b - gap + off, y + gap + j[1]), (b - gap + j[2] + off, y + bh - gap + j[3]), (a + gap + j[4] + off, y + bh - gap + j[5])]
                    if b + off < x0 or a + off > x1:
                        continue
                    s = self.mask(p) * m
                    self.lay(s, tone)
                    self.lay(s * (1 - moved(s, 0.9, 0.9)), c3(tone, 1.38))
                    self.lay(s * (1 - moved(s, -1.6, -1.6)), c3(tone, 0.66))
            y += bh
            row += 1
        self.lay(m * (self.grit < -0.55), c3(col, 0.6), 0.5)
        self.lay(m * (self.blot < -0.3), c3(col, 0.5), 0.35)

    def bare(self, m, col, spots, seed):
        """Plaster fallen away in patches, with the bricks behind it showing."""
        n = noise(*self.a.shape, 30 * S, seed) + self.grit * 0.08
        cut = np.quantile(n[m > 0.5], 1 - spots)
        hole = ((n > cut) & (m > 0.5)).astype(np.float32)
        edge = cv2.dilate(hole, np.ones((S + 1, S + 1), np.uint8)) * m
        self.lay(edge, self.ink, 0.8)
        self.blocks(hole, col, 15, 7, gap=0.7)

    def arch(self, x, y, w, h, col, frame=None, thick=5, lit=None, bars=0, point=0.0):
        """An arched opening whose foot is at y. `point` draws the arch up to a tip."""
        def pts(g):
            r = w / 2 + g
            t = np.linspace(np.pi, 2 * np.pi, 25)
            top = [(x + np.cos(a) * r, y - h + w / 2 + np.sin(a) * r * (1 + point * abs(np.sin(a)) ** 5)) for a in t]
            return top + [(x + r, y), (x - r, y)]
        if frame is not None:
            f = self.shape(pts(thick), frame, rim=1.0, rough=0.08)
            for a in np.linspace(np.pi, 2 * np.pi, 8)[1:-1]:
                r0, r1 = w / 2, w / 2 + thick
                c = np.array([x, y - h + w / 2])
                d = np.array([np.cos(a), np.sin(a) * (1 + point * abs(np.sin(a)) ** 5)])
                self.line([c + d * r0, c + d * r1], wide=0.8, alpha=0.8)
        m = self.shape(pts(0), lit or col, rim=0, ink=1.0, rough=0.06)
        if lit:
            self.lay(m * (1 - moved(m, 0, -h * 0.35)), c3(lit, 1.18), 0.7)
            self.lay(m * (1 - moved(m, 2.2, 2.2)), c3(lit, 0.62), 0.9)
        else:
            self.lay(m * (1 - moved(m, w * 0.22, 3)), c3(col, 0.5))
        for k in range(bars):
            bx = x - w / 2 + w * (k + 1) / (bars + 1)
            self.line([(bx, y - h - 6), (bx, y)], wide=1.2, inside=m)
        if bars:
            self.line([(x - w, y - h * 0.5), (x + w, y - h * 0.5)], wide=1.2, inside=m)
        return m

    def planks(self, x, y, w, h, col, n, **k):
        m = self.box(x, y, w, h, col, **({"rough": 0.1} | k))
        for i in range(1, n):
            self.line([(x + w * i / n, y), (x + w * i / n, y + h)], wide=0.9, inside=m, alpha=0.85)
            self.line([(x + w * i / n + 1.1, y), (x + w * i / n + 1.1, y + h)], c3(col, 1.4), 0.6, 0.6, m)
        return m

    def done(self, path, wobble=0.55, by=S // 2):
        H, W = self.a.shape
        yy, xx = np.mgrid[:H, :W].astype(np.float32)
        dx = noise(H, W, 13 * S, self.seed + 7) * wobble * S
        dy = noise(H, W, 13 * S, self.seed + 8) * wobble * S
        pre = np.dstack([self.rgb * self.a[..., None], self.a])
        pre = cv2.remap(pre, xx + dx, yy + dy, cv2.INTER_LINEAR)
        write(pre, path, by)


def write(pre, path, by):
    """Colour weighed by alpha comes in, shrunk `by`; a clear rim goes round, so a repeating canvas shows no far edge."""
    h, w = pre.shape[:2]
    pre = cv2.resize(pre, (round(w / by), round(h / by)), interpolation=cv2.INTER_AREA)
    a = pre[..., 3:]
    out = np.where(a > 0.004, pre[..., :3] / np.maximum(a, 0.004), 0)
    img = np.clip(np.dstack([out, a]), 0, 1)
    if a.min() < 0.98:
        img = np.pad(img, ((2, 2), (2, 2), (0, 0)))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    pic = Image.fromarray((img * 255).round().astype(np.uint8), "RGBA")
    if a.min() > 0.98:
        pic = pic.convert("RGB")
    pic.save(path, **({"quality": 90} if path.endswith(".webp") else {}))


def tile(w, h, path, paint, seed=1):
    """A square of wall that meets itself on every side: painted by `paint`, its noise made to wrap."""
    p = Pic(w, h, seed)
    H, W = p.a.shape
    p.blot = noise(H, W, 30 * S, seed, True) * 0.6 + noise(H, W, 10 * S, seed + 1, True) * 0.4
    p.grit = noise(H, W, 1.7 * S, seed + 2, True)
    p.a[:] = 1
    paint(p)
    write(np.dstack([p.rgb, np.ones((H, W), np.float32)]), path, S // 2)


# --- skies ----------------------------------------------------------------------------------------

def sky(path, ramp, sun, disc, cloud, lit, seed, far, stars=0, hollow=None):
    """Hard bands of evening, heaped clouds lit from the sun's side, and the land far off. 2048 by 1152."""
    W, H = 2048, 1152
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[:H, :W].astype(np.float32)
    wob = noise(H, W, 260, seed) * 0.05 + noise(H, W, 70, seed + 1) * 0.02
    d = np.hypot((xx - sun[0]) / W, (yy - sun[1]) / H * 0.8)
    t = np.clip(yy / (H * 0.8) * 0.75 + np.clip(0.55 - d, 0, 1) * 0.75 + wob, 0, 1)
    t = np.round(t * 13) / 13
    at = np.linspace(0, 1, len(ramp))
    img = np.dstack([np.interp(t, at, [r[k] for r in ramp]) for k in range(3)]).astype(np.float32)

    def put(m, col, alpha=1.0):
        nonlocal img
        k = (m * alpha)[..., None]
        img = img * (1 - k) + np.array(col, np.float32) * k

    def fill(pts):
        m = np.zeros((H, W), np.uint8)
        cv2.fillPoly(m, [np.round(np.array(pts) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
        return m.astype(np.float32) / 255
    for _ in range(stars):
        x, y = int(rng.uniform(0, W)), int(rng.uniform(0, H * 0.45))
        cv2.circle(img, (x, y), int(rng.choice([1, 1, 2])), [float(v) for v in lit], -1, cv2.LINE_AA)
    r = sun[2]
    for k, al in ((1.7, 0.1), (1.35, 0.14)):
        put((np.hypot(xx - sun[0], yy - sun[1]) < r * k + noise(H, W, 60, seed + 3) * 8).astype(np.float32), disc, al)
    e = np.clip(r - np.hypot(xx - sun[0], yy - sun[1]) + 0.5, 0, 1)
    put(e, disc)
    if hollow is not None:                       # something stands before it: only a ring of it is left
        put(np.clip(r * 0.9 - np.hypot(xx - sun[0] - r * 0.04, yy - sun[1] - r * 0.02) + 0.5, 0, 1), hollow)
    # banks of cloud, far ones first: heaps of round heads, flat below
    for b in range(15):
        y = H * (0.12 + 0.052 * b) + rng.uniform(-20, 20)
        cx = rng.uniform(-100, W + 100)
        if abs(cx - sun[0]) < r * 1.6 and abs(y - sun[1]) < r * 1.2:
            y += r * 0.9
        wide = rng.uniform(260, 560)
        m = np.zeros((H, W), np.uint8)
        for k in range(22):
            u = rng.uniform(-1, 1)
            rr = (1 - u * u) * rng.uniform(24, 62) + 9
            cv2.circle(m, (int(cx + u * wide), int(y - rr * 0.55 * rng.uniform(0.3, 1.5))), int(rr), 255, -1, cv2.LINE_AA)
        flat = y + noise(1, W, 90, seed + 20 + b)[0] * 12
        m = m.astype(np.float32) / 255 * np.clip(flat[None] - yy, 0, 1)
        tone = np.array(cloud) * (0.8 + 0.035 * b)
        put(m, tone, 0.92)
        way = 1 if sun[0] > cx else -1
        sh = lambda n: cv2.warpAffine(m, np.float32([[1, 0, -way * n], [0, 1, n * 0.8]]), (W, H))
        put(m * (1 - sh(16)), tone * 1.22, 0.8)
        put(m * (1 - sh(4)), lit, 0.75)
    far(put, fill, rng, W, H)
    out = np.dstack([img, np.ones((H, W))]).astype(np.float32)
    write(out, path, 1)


def ridge(rng, W, y, high, step):
    x, pts = -20, []
    while x < W + 40 + step:
        pts.append((x, y + rng.uniform(-high, high)))
        x += step
    return pts


# --- book 2: the clay town of yesterday ----------------------------------------------------------------

B2 = "worlds/books/yesterday/art/"
CLAY = (0.60, 0.40, 0.29)
BRICK = (0.50, 0.29, 0.21)
WOOD = (0.33, 0.2, 0.14)
NIGHT = (0.12, 0.07, 0.07)


def clay_wall(p, x, y, w, h, seed, tone=1.0):
    m = p.box(x, y, w, h, c3(CLAY, tone), side=min(26, w * 0.16))
    p.bare(m, BRICK, 0.13, seed)
    for _ in range(int(w * h / 900)):            # straw in the clay
        a = p.rng.uniform([x + 6, y + 14], [x + w - 16, y + h - 6])
        p.line([a, a + (p.rng.uniform(4, 11), p.rng.uniform(-1, 1))], c3(CLAY, 0.68), 0.7, 0.8)
    p.box(x - 5, y - 9, w + 10, 11, c3(CLAY, 1.12 * tone), side=10)
    p.lay(p.mask([(x, y + 2), (x + w, y + 2), (x + w, y + 9), (x, y + 9)]), c3(CLAY, 0.55), 0.8)
    for bx in np.arange(x + 14, x + w - 12, 24):
        p.box(bx, y + 11, 7, 6, WOOD, rim=0.8, ink=1.0)
        p.lay(p.mask([(bx, y + 18), (bx + 8, y + 18), (bx + 14, y + 26), (bx + 6, y + 26)]), c3(CLAY, 0.55), 0.7)
    p.blocks(p.mask([(x, y + h - 20), (x + w, y + h - 20), (x + w, y + h), (x, y + h)]), BRICK, 17, 8, gap=0.7)
    p.line([(x, y + h - 20), (x + w, y + h - 20)], wide=1.2)
    return m


def door(p, x, y, w=30, h=62):
    p.arch(x, y, w, h, WOOD, frame=c3(CLAY, 1.2), thick=6, point=0.25)
    for k in range(1, 4):
        p.line([(x - w / 2 + w * k / 4, y - h + 8), (x - w / 2 + w * k / 4, y)], wide=0.9)
    for yy in (0.35, 0.7):
        for k in range(4):
            q = (x - w / 2 + w * (k + 0.5) / 4, y - h * yy)
            p.shape([(q[0] - 1, q[1] - 1), (q[0] + 1, q[1] - 1), (q[0] + 1, q[1] + 1), (q[0] - 1, q[1] + 1)], GOLD, rim=0, ink=0.4, rough=0)


def lattice(p, x, y, w, h):
    """A wooden bay that leans out over the street, its light coming through the lattice."""
    p.shape([(x, y + h), (x + w, y + h), (x + w - 12, y + h + 13), (x + 12, y + h + 13)], c3(WOOD, 0.7), rim=0)
    p.box(x, y, w, h, WOOD, side=9)
    p.box(x - 5, y - 7, w + 10, 8, c3(WOOD, 1.3), side=8)
    p.box(x - 3, y + h - 2, w + 6, 6, c3(WOOD, 1.2), side=8)
    n = max(2, round(w / 24))
    for k in range(n):
        a = x + 5 + k * (w - 6) / n
        m = p.box(a, y + 9, (w - 6) / n - 5, h - 19, GLOW, rim=0, ink=1.0, rough=0.1)
        for i in np.arange(-h, w + h, 7):
            p.line([(a + i, y), (a + i + h, y + h)], WOOD, 1.5, inside=m)
            p.line([(a + i + h, y), (a + i, y + h)], WOOD, 1.5, inside=m)


def dome(p, x, y, r, col):
    p.box(x - r * 0.96, y - 16, r * 1.92, 18, c3(col, 0.9), side=r * 0.4)
    t = np.linspace(np.pi, 2 * np.pi, 41)
    pts = [(x + np.cos(a) * r, y - 14 + np.sin(a) * r * (0.98 + 0.28 * abs(np.sin(a)) ** 6)) for a in t]
    m = p.shape(pts, col, side=r * 0.5, rough=0.1)
    for u in (-0.66, -0.3, 0.1, 0.48, 0.8):
        p.line([(x + r * u * np.sqrt(max(0, 1 - s * s)) , y - 14 - s * r * 1.25) for s in np.linspace(0, 1, 14)], c3(col, 0.6), 1.1, 0.8, m)
    p.line([(x - r, y - 24), (x + r, y - 24)], c3(col, 0.55), 1.3, 0.9, m)
    top = y - 14 - r * 1.26
    p.beam((x, top + 4), (x, top - 22), 2.4, WOOD)
    for k, s in ((-8, 4.2), (-17, 2.8)):
        a = np.linspace(0, 2 * np.pi, 14)
        p.shape([(x + np.cos(v) * s, top + k + np.sin(v) * s) for v in a], GOLD, rim=0, ink=1.0, rough=0)


def yesterday():
    p = Pic(250, 330, 21)
    dome(p, 112, 172, 66, c3(CLAY, 1.12))
    clay_wall(p, 14, 170, 222, 160, 31)
    door(p, 72, 330)
    for x, on in ((130, True), (168, False), (206, True)):
        p.arch(x, 262, 18, 38, NIGHT, frame=c3(CLAY, 1.15), thick=4, lit=GLOW if on else None, bars=1, point=0.25)
    p.glow(130, 250, 40)
    p.glow(206, 250, 40)
    p.done(B2 + "house_dome.png")

    p = Pic(230, 420, 22)
    p.box(120, 30, 62, 200, c3(CLAY, 1.06), side=17)
    p.box(113, 22, 76, 11, c3(CLAY, 1.2), side=12)
    for k in range(4):
        p.box(127 + k * 13.4, 44, 7.5, 58, NIGHT, rim=0, ink=1.1, rough=0)
    p.box(117, 108, 68, 6, c3(CLAY, 1.15), side=10)
    for y in (132, 162):
        for x in (106, 176):
            p.beam((x, y), (x + 20, y), 4, WOOD)
    clay_wall(p, 14, 214, 202, 206, 32, 0.95)
    lattice(p, 40, 250, 78, 58)
    door(p, 164, 420, 34, 72)
    for x in (46, 84):
        p.arch(x, 392, 18, 36, NIGHT, frame=c3(CLAY, 1.1), thick=4, point=0.25)
    p.glow(80, 280, 70)
    p.done(B2 + "house_wind.png")

    p = Pic(300, 300, 23)
    clay_wall(p, 134, 60, 150, 240, 33, 1.05)
    clay_wall(p, 14, 128, 168, 172, 34, 0.9)
    lattice(p, 186, 100, 76, 62)
    door(p, 50, 300)
    p.arch(232, 300, 44, 92, NIGHT, frame=c3(CLAY, 1.18), thick=7, point=0.25)
    p.box(92, 214, 84, 7, WOOD, side=6)
    for x in (98, 166):
        p.beam((x, 221), (x, 300), 4, WOOD)
    for k in range(6):                                # the shop's cloth, in faded stripes
        a, b = 88 + k * 15.5, 88 + (k + 1) * 15.5
        p.shape([(a + 4, 212), (b + 3, 212), (b, 238), ((a + b) / 2, 244), (a, 238)], (0.56, 0.24, 0.2) if k % 2 else (0.78, 0.63, 0.47), rim=0, ink=1.0)
    p.box(100, 272, 66, 28, WOOD, side=8)
    for k in range(3):
        jar(p, 112 + k * 21, 273, 0.45)
    p.glow(224, 130, 70)
    p.done(B2 + "house_shop.png")

    p = Pic(80, 90, 24)
    jar(p, 27, 88, 1.25)
    jar(p, 58, 88, 0.9)
    p.done(B2 + "jars.png")

    def wall(p):
        m = np.ones(p.a.shape, np.float32)
        p.lay(m, CLAY)
        p.lay(m * (p.blot > 0.22), c3(CLAY, 1.12), 0.8)
        p.lay(m * (p.blot < -0.24), c3(CLAY, 0.86), 0.8)
        p.lay(m * (p.grit < -0.6), c3(CLAY, 0.72), 0.6)
        n = noise(*p.a.shape, 44 * S, 77, True) + p.grit * 0.06
        hole = (n > np.quantile(n, 0.87)).astype(np.float32)
        p.lay(cv2.dilate(hole, np.ones((5, 5), np.uint8)), INK, 0.75)
        whole = p.rgb.copy()
        p.blocks(m, BRICK, 16, 8, gap=0.7, wrap=True)
        p.rgb = np.where(hole[..., None] > 0, p.rgb, whole)
        for _ in range(70):
            a = p.rng.uniform([4, 4], [240, 252])
            p.line([a, a + (p.rng.uniform(4, 11), p.rng.uniform(-1, 1))], c3(CLAY, 0.66), 0.7, 0.8)
    tile(256, 256, B2 + "clay.png", wall, 41)

    def earth(p):                                       # beds of old brick and earth, one town above another
        m = np.ones(p.a.shape, np.float32)
        p.blocks(m, BRICK, 32, 16, gap=1.0, wrap=True, wild=0.22)
        H, W = p.a.shape
        yy, xx = np.mgrid[:H, :W] / S
        wave = np.sin(xx / 256 * 2 * np.pi) * 7 + np.sin(xx / 256 * 6 * np.pi + 1) * 3
        for y, h, k in ((34, 34, 0.78), (150, 46, 0.62)):
            bed = ((yy > y + wave) & (yy < y + h + wave * 0.6)).astype(np.float32)
            p.lay(cv2.dilate(bed, np.ones((9, 9), np.uint8)), INK, 0.8)
            p.lay(bed, c3(CLAY, k))
            p.lay(bed * (p.blot > 0.15), c3(CLAY, k * 1.18), 0.7)
            p.lay(bed * (1 - moved(bed, 0, 1.6)), c3(CLAY, k * 1.7), 0.8)
            for _ in range(20):
                c = p.rng.uniform([8, y + 12], [246, y + h - 8])
                r = p.rng.uniform(1.5, 4)
                p.shape([(c[0] + np.cos(v) * r * 1.4, c[1] + np.sin(v) * r) for v in np.linspace(0, 6.3, 8)], c3(CLAY, p.rng.uniform(0.9, 1.3)), rim=0.6, ink=0.7, rough=0)
    tile(256, 256, B2 + "earth.png", earth, 42)
    curb(B2 + "ground.png", c3(CLAY, 1.0), 26, 43)

    def far(put, fill, rng, W, H):
        for y, high, col in ((800, 26, (0.36, 0.17, 0.15)), (880, 34, (0.26, 0.12, 0.12))):
            pts = ridge(rng, W, y, high, 150)
            put(fill(pts + [(W + 40, H), (-20, H)]), col)
            for _ in range(13):                         # domes and wind towers of far quarters
                x, s = rng.uniform(0, W), rng.uniform(26, 58)
                t = np.linspace(np.pi, 2 * np.pi, 20)
                if rng.random() < 0.5:
                    put(fill([(x + np.cos(a) * s, y - 14 + np.sin(a) * s * (1 + 0.3 * abs(np.sin(a)) ** 6)) for a in t] + [(x + s, y + 60), (x - s, y + 60)]), col)
                else:
                    put(fill([(x - s * 0.3, y - s * 2.4), (x + s * 0.3, y - s * 2.4), (x + s * 0.3, y + 60), (x - s * 0.3, y + 60)]), col)
                    put(fill([(x - s * 0.4, y - s * 2.5), (x + s * 0.4, y - s * 2.5), (x + s * 0.4, y - s * 2.35), (x - s * 0.4, y - s * 2.35)]), (0.8, 0.42, 0.26), 0.6)
        put((np.mgrid[:H, :W][0] > 960).astype(np.float32), (0.18, 0.085, 0.09))
    sky(B2 + "sky.webp", [(0.13, 0.065, 0.085), (0.25, 0.1, 0.1), (0.42, 0.17, 0.13), (0.64, 0.28, 0.17), (0.86, 0.47, 0.25), (0.98, 0.7, 0.4)],
        (860, 640, 128), (1.0, 0.82, 0.52), (0.36, 0.15, 0.14), (0.98, 0.62, 0.36), 5, far)


def jar(p, x, y, k):
    pts = [(-8, -50), (8, -50), (7, -42), (17, -30), (20, -18), (10, 0), (-10, 0), (-20, -18), (-17, -30), (-7, -42)]
    p.shape([(x + a * k, y + b * k) for a, b in pts], (0.58, 0.3, 0.2), side=9 * k, rim=1.2)
    p.box(x - 10 * k, y - 54 * k, 20 * k, 6 * k, (0.68, 0.38, 0.25), side=5 * k, rim=0.8, ink=1.1)
    p.line([(x - 18 * k, y - 26 * k), (x + 18 * k, y - 26 * k)], (0.85, 0.62, 0.4), 1.4 * k)


def curb(path, col, bw, seed, deep=16):
    """The walked top of the ground: one course of dressed stones, a lit face and a dark foot. Meets itself."""
    def paint(p):
        m = np.ones(p.a.shape, np.float32)
        p.blocks(m, col, bw, deep, gap=1.0, wrap=True, wild=0.12)
        yy = np.mgrid[:p.a.shape[0], :p.a.shape[1]][0] / S
        p.lay((yy > deep - 2).astype(np.float32), INK)
    tile(256, deep, path, paint, seed)


# --- book 3: the town of tomorrow, not finished ---------------------------------------------------------

B3 = "worlds/books/tomorrow/art/"
PLASTER = (0.50, 0.42, 0.46)
COPPER = (0.72, 0.44, 0.29)
PINE = (0.62, 0.43, 0.29)
GLASS = (0.98, 0.76, 0.56)
DIM = (0.27, 0.25, 0.36)


def scaffold(p, x, y, w, h, seed=0):
    n = max(1, round(h / 46))
    for k in range(n):
        a, b = y + h * k / n, y + h * (k + 1) / n
        p.beam((x, b) if (k + seed) % 2 else (x, a), (x + w, a) if (k + seed) % 2 else (x + w, b), 2.6, c3(PINE, 0.8))
    for k in range(n + 1):
        p.beam((x - 7, y + h * k / n), (x + w + 7, y + h * k / n), 4.5, PINE)
    for q in (x, x + w):
        p.beam((q, y - 12), (q, y + h), 4, c3(PINE, 1.08))


def storeys(p, x, y, w, h, n, seed):
    rng = np.random.default_rng(seed)
    p.box(x, y, w, h, PLASTER, side=w * 0.22)
    fh = h / n
    for k in range(n):
        fy = y + k * fh
        cols = max(2, round(w / 34))
        for i in range(cols):
            cx = x + w * (i + 0.5) / cols
            lit = rng.random() < 0.42
            p.arch(cx, fy + fh - 9, w / cols * 0.55, fh - 20, DIM, frame=c3(PLASTER, 1.18), thick=3, lit=GLASS if lit else None, bars=1)
            if lit:
                p.glow(cx, fy + fh * 0.5, 26, GLASS)
        p.box(x - 4, fy + fh - 6, w + 8, 6, c3(PLASTER, 1.2), side=w * 0.22, rim=1.2)


def tomorrow():
    p = Pic(210, 440, 51)
    # the storeys to come: bare posts, floors with nothing on them yet
    for k in range(2):
        for x in (34, 74, 114):
            p.beam((x, 60 + k * 62), (x, 120 + k * 62), 6, PINE)
        p.beam((22, 60 + k * 62), (126, 60 + k * 62), 7, c3(PINE, 1.1))
    p.beam((34, 120), (74, 62), 3, c3(PINE, 0.8))
    p.beam((74, 182), (114, 124), 3, c3(PINE, 0.8))
    storeys(p, 20, 184, 112, 256, 4, 3)
    scaffold(p, 146, 110, 42, 330)
    p.box(140, 200, 56, 5, PINE, side=6)
    p.done(B3 + "house_high.png")

    p = Pic(230, 360, 52)
    t = np.linspace(np.pi, 2 * np.pi, 41)
    m = p.shape([(112 + np.cos(a) * 74, 150 + np.sin(a) * 84) for a in t], COPPER, side=36)
    for u in (-0.7, -0.36, 0.0, 0.36, 0.7):
        p.line([(112 + 74 * u * np.cos(s), 150 - 84 * np.sin(s)) for s in np.linspace(0, np.pi / 2, 14)], c3(COPPER, 0.55), 1.4, 0.9, m)
    p.beam((112, 68), (112, 34), 3, COPPER)
    p.shape([(112, 26), (122, 40), (112, 50), (102, 40)], GOLD, rim=0, rough=0)
    p.box(30, 148, 164, 12, c3(PLASTER, 1.2), side=26)
    storeys(p, 38, 160, 148, 200, 3, 5)
    a = np.linspace(0, 2 * np.pi, 40)                   # the hour drawn on its face by the sun
    p.shape([(112 + np.cos(v) * 27, 196 + np.sin(v) * 27) for v in a], (0.88, 0.76, 0.62), rim=0, ink=1.8)
    for v in np.linspace(np.pi, 2 * np.pi, 9):
        p.line([(112 + np.cos(v) * 17, 196 + np.sin(v) * 17), (112 + np.cos(v) * 23, 196 + np.sin(v) * 23)], wide=1.3)
    p.line([(112, 196), (126, 184)], wide=2.4)
    p.arch(112, 360, 40, 74, DIM, frame=COPPER, thick=6)
    p.done(B3 + "house_dome.png")

    p = Pic(270, 260, 53)
    p.box(18, 96, 234, 164, PLASTER, side=36)
    for k in range(5):                                # a roof folded like paper, one leaf not laid yet
        x = 14 + k * 48
        if k == 3:
            p.beam((x, 96), (x + 24, 58), 4, PINE)
            p.beam((x + 24, 58), (x + 48, 96), 4, PINE)
            continue
        p.shape([(x, 98), (x + 24, 56), (x + 48, 98)], c3(COPPER, 0.95), rim=1.6)
        p.shape([(x + 24, 56), (x + 48, 98), (x + 24, 98)], c3(COPPER, 0.6), rim=0)
    p.box(12, 95, 246, 8, c3(PLASTER, 1.22), side=36)
    for k in range(4):
        p.arch(52 + k * 50, 222, 38, 98, DIM, frame=c3(PLASTER, 1.18), thick=4, lit=GLASS if k in (0, 1, 3) else None, bars=2)
    p.glow(76, 180, 60, GLASS)
    p.glow(202, 180, 44, GLASS)
    p.planks(18, 232, 234, 28, PINE, 14, side=30)
    p.beam((232, 260), (262, 120), 5, PINE)
    p.done(B3 + "house_glass.png")

    p = Pic(260, 330, 54)                             # a crane of timber and rope
    p.beam((70, 330), (70, 60), 9, PINE)
    for k in range(6):
        p.beam((70, 300 - k * 40), (92, 280 - k * 40), 3, c3(PINE, 0.8))
        p.beam((92, 280 - k * 40), (70, 260 - k * 40), 3, c3(PINE, 0.8))
    p.beam((92, 330), (92, 60), 7, c3(PINE, 0.9))
    p.beam((16, 62), (246, 50), 9, PINE)
    p.beam((81, 62), (81, 18), 6, PINE)
    for a, b in (((81, 20), (240, 50)), ((81, 20), (20, 62)), ((200, 54), (200, 140))):
        p.line([a, b], wide=1.8)
    p.box(8, 62, 34, 30, DIM, side=9)
    p.planks(170, 140, 60, 16, PINE, 5)
    p.line([(200, 118), (172, 140)], wide=1.4)
    p.line([(200, 118), (228, 140)], wide=1.4)
    p.done(B3 + "crane.png")

    def wall(p):                                        # panels, each shade its own, pinned to a frame
        m = np.ones(p.a.shape, np.float32)
        p.lay(m, PLASTER)
        for i in range(4):
            for j in range(4):
                q = p.mask([(i * 64, j * 64), (i * 64 + 64, j * 64), (i * 64 + 64, j * 64 + 64), (i * 64, j * 64 + 64)])
                p.lay(q, c3(PLASTER, p.rng.uniform(0.88, 1.1)))
        p.lay(m * (p.blot > 0.25), c3(PLASTER, 1.14), 0.6)
        p.lay(m * (p.blot < -0.28), c3(PLASTER, 0.84), 0.6)
        for i in range(4):
            for j in range(4):
                x, y = i * 64, j * 64
                p.line([(x + 2, y + 2), (x + 62, y + 2)], c3(PLASTER, 1.45), 1.0, 0.8)
                p.line([(x + 2, y + 2), (x + 2, y + 62)], c3(PLASTER, 1.45), 1.0, 0.8)
                p.line([(x, y), (x, y + 64)], wide=1.8)
                p.line([(x, y), (x + 64, y)], wide=1.8)
                for a, b in ((8, 8), (56, 8), (8, 56), (56, 56)):
                    p.shape([(x + a + np.cos(v) * 1.8, y + b + np.sin(v) * 1.8) for v in np.linspace(0, 6.3, 9)], COPPER, rim=0, ink=0.6, rough=0)
        for y in (0, 256):
            p.line([(0, y), (256, y)], wide=1.8)
        p.line([(256, 0), (256, 256)], wide=1.8)
    tile(256, 256, B3 + "panel.png", wall, 61)

    def timber(p):                                      # what carries the town: posts and braces over the dark
        p.lay(np.ones(p.a.shape, np.float32), (0.085, 0.075, 0.12))
        q = {"rim": 1.2, "ink": 1.8}
        for x in (0, 128):
            for y in (0, 128):
                far = c3(PINE, 0.3)
                a, b = ((x, y), (x + 128, y + 128)) if (x + y) % 256 == 0 else ((x, y + 128), (x + 128, y))
                p.beam(a, b, 7, c3(PINE, 0.5), **q)
                p.lay(p.mask([(x + 40, y), (x + 46, y), (x + 46, y + 128), (x + 40, y + 128)]), far, 0.7)
        for k in (0, 128, 256):
            p.beam((-9, k), (265, k), 11, c3(PINE, 0.62), **q)
        for k in (0, 128, 256):
            p.beam((k, -9), (k, 265), 13, c3(PINE, 0.74), **q)
        for x in (0, 128, 256):
            for y in (0, 128, 256):
                p.shape([(x + np.cos(v) * 3, y + np.sin(v) * 3) for v in np.linspace(0, 6.3, 9)], COPPER, rim=0, ink=0.8, rough=0)
    tile(256, 256, B3 + "timber.png", timber, 62)

    def deck(p):
        p.lay(np.ones(p.a.shape, np.float32), PINE)
        for k in range(8):
            x = k * 32
            q = p.mask([(x, 0), (x + 32, 0), (x + 32, 20), (x, 20)])
            col = c3(PINE, p.rng.uniform(0.8, 1.12))
            p.lay(q, col)
            for _ in range(4):
                y = p.rng.uniform(4, 16)
                p.line([(x + 3, y), (x + 29, y + p.rng.uniform(-1, 1))], c3(col, 0.7), 0.7, 0.7)
            p.line([(x + 1.6, 0), (x + 1.6, 20)], c3(col, 1.4), 0.9, 0.8)
            p.line([(x, 0), (x, 20)], wide=1.6)
            for a in (6, 26):
                p.shape([(x + a + np.cos(v) * 1.1, 6 + np.sin(v) * 1.1) for v in np.linspace(0, 6.3, 8)], INK, rim=0, ink=0, rough=0)
        p.line([(256, 0), (256, 20)], wide=1.6)
        p.line([(0, 19), (256, 19)], wide=2.6)
    tile(256, 20, B3 + "ground.png", deck, 63)

    def far(put, fill, rng, W, H):
        for y, high, col in ((830, 30, (0.42, 0.32, 0.42)), (900, 26, (0.3, 0.24, 0.35))):
            pts = ridge(rng, W, y, high, 170)
            put(fill(pts + [(W + 40, H), (-20, H)]), col)
            for _ in range(12):                         # frames of towers, still only posts
                x, s, t = rng.uniform(0, W), rng.uniform(16, 32), rng.uniform(70, 190)
                put(fill([(x - s, y - t * 0.55), (x + s, y - t * 0.55), (x + s, y + 60), (x - s, y + 60)]), col)
                for q in (-s, 0, s):
                    put(fill([(x + q - 2, y - t), (x + q + 2, y - t), (x + q + 2, y), (x + q - 2, y)]), col)
                for q in (1, 0.8):
                    put(fill([(x - s, y - t * q), (x + s, y - t * q), (x + s, y - t * q + 4), (x - s, y - t * q + 4)]), col)
        put((np.mgrid[:H, :W][0] > 980).astype(np.float32), (0.2, 0.165, 0.26))
    sky(B3 + "sky.webp", [(0.15, 0.13, 0.27), (0.27, 0.22, 0.37), (0.46, 0.34, 0.44), (0.7, 0.48, 0.46), (0.92, 0.67, 0.5), (1.0, 0.84, 0.62)],
        (1330, 730, 120), (1.0, 0.93, 0.72), (0.5, 0.37, 0.46), (1.0, 0.8, 0.6), 9, far, stars=50)


# --- book 4: the town of the living shadow ---------------------------------------------------------------

B4 = "worlds/books/living_shadow/art/"
SLATE = (0.26, 0.2, 0.36)
VIOLET = (0.66, 0.5, 0.92)
VOID = (0.05, 0.032, 0.085)


def eye(p, x, y, w, open_=False, col=None):
    """A window made like an eye. In this town they are shut."""
    u = np.linspace(-1, 1, 15)
    top = [(x + a * w, y - (1 - a * a) * w * 0.42) for a in u]
    low = [(x + a * w, y + (1 - a * a) * w * 0.42) for a in u[::-1]]
    if open_:
        p.shape(top + low, col or GLOW, rim=0, ink=2.0, rough=0.05)
        p.shape([(x + np.cos(v) * w * 0.12, y + np.sin(v) * w * 0.4) for v in np.linspace(0, 6.3, 12)], VOID, rim=0, ink=0, rough=0)
        return
    p.shape(top + low, c3(SLATE, 0.72), rim=0, ink=1.8, rough=0.05)
    p.line(low, wide=2.4)
    p.line([(a, b + 1.9) for a, b in low], VIOLET, 0.8, 0.6)
    for a in (-0.6, -0.2, 0.2, 0.6):
        b = y + (1 - a * a) * w * 0.42
        p.line([(x + a * w, b), (x + a * w * 1.25, b + w * 0.22)], wide=1.4)


def spire(p, x, y, w, steps, lean, tone=1.0):
    """Black stone narrowing by steps to a tip bent like a thorn. Its foot is at y."""
    col = c3(SLATE, tone)
    half = w / 2
    for k, h in enumerate(steps):
        up = half * 0.82
        m = p.shape([(x - half, y), (x - up, y - h), (x + up, y - h), (x + half, y)], col, side=half * 0.7)
        p.blocks(m * (noise(*p.a.shape, 34 * S, 90 + k) > 0.25), c3(col, 0.86), 20, 11, gap=0.8)
        yield_y = y - h
        for q in np.linspace(-up, up, 5):           # a collar of thorns where it narrows
            p.shape([(x + q - 6, yield_y + 5), (x + q * 1.3, yield_y - 17), (x + q + 6, yield_y + 5)], c3(col, 0.8), rim=1.2)
        p.box(x - up - 5, yield_y, up * 2 + 10, 8, c3(col, 1.15), side=half * 0.7)
        y = yield_y
        half = up * 0.74
    h = half * 5.2
    left = [(x - half + (half + lean) * u ** 1.6, y - h * u) for u in np.linspace(0, 1, 16)]
    right = [(x + half + (lean - half) * u ** 2.4, y - h * u) for u in np.linspace(1, 0, 16)]
    p.shape(left + right, c3(col, 0.9), side=half * 0.6)


def hooded(p, x, y, k=1.0):
    """A lamp with a cloth thrown over it: a thread of light is all that gets out."""
    p.line([(x, y - 34 * k), (x, y - 18 * k)], wide=1.6)
    p.box(x - 6 * k, y - 8 * k, 12 * k, 8 * k, GLOW, rim=0, ink=1.2, rough=0)
    p.shape([(x, y - 22 * k), (x + 13 * k, y - 4 * k), (x + 6 * k, y - 7 * k), (x, y - 3 * k), (x - 6 * k, y - 7 * k), (x - 13 * k, y - 4 * k)], (0.3, 0.16, 0.3), rim=1.0)


def living_shadow():
    v = {"rim": VIOLET, "ink": (0.035, 0.022, 0.06)}
    p = Pic(170, 470, 71, **v)
    spire(p, 84, 470, 128, (150, 96), 34)
    p.arch(78, 470, 34, 74, VOID, frame=c3(SLATE, 1.25), thick=6, point=0.5)
    eye(p, 80, 360, 20)
    eye(p, 82, 272, 14)
    eye(p, 84, 190, 8)
    p.done(B4 + "house_spire.png")

    p = Pic(230, 350, 72, **v)
    m = p.box(34, 150, 160, 200, SLATE, side=34)
    p.bare(m, c3(SLATE, 0.8), 0.2, 75)
    p.shape([(14, 156), (60, 86), (92, 20), (110, 78), (150, 40), (158, 96), (214, 156)], c3(SLATE, 0.62), side=26)
    for row in range(6):                              # a roof of thorns
        y = 146 - row * 17
        for x in np.arange(26 + row * 11 + (row % 2) * 8, 204 - row * 17, 16):
            p.shape([(x - 7, y), (x, y - 19), (x + 7, y)], c3(SLATE, 0.6 + 0.06 * (row % 3)), rim=0.8, ink=1.0, rough=0)
    p.box(24, 150, 180, 9, c3(SLATE, 1.2), side=34)
    for x in (74, 146):
        eye(p, x, 200, 25)
    p.arch(110, 350, 42, 88, VOID, frame=c3(SLATE, 1.25), thick=6, point=0.5)
    eye(p, 110, 302, 13, True)
    hooded(p, 172, 292)
    p.glow(172, 292, 30)
    p.done(B4 + "house_eyes.png")

    p = Pic(270, 270, 73, **v)
    m = p.box(20, 96, 230, 174, SLATE, side=40)
    p.bare(m, c3(SLATE, 0.8), 0.16, 76)
    for x, h in ((36, 60), (78, 34), (128, 74), (176, 40), (222, 62)):
        p.shape([(x - 17, 100), (x - 4 + h * 0.12, 100 - h), (x + 17, 100)], c3(SLATE, 0.75), side=9)
    p.box(10, 94, 250, 10, c3(SLATE, 1.2), side=40)
    p.beam((66, 134), (204, 134), 6, c3(SLATE, 0.7))
    for k in range(7):                                # a heavy curtain, never drawn
        a, b = 72 + k * 18, 72 + (k + 1) * 18
        p.shape([(a, 136), (b, 136), (b + 2, 262 - (k % 3) * 9), ((a + b) / 2, 270 - (k % 2) * 8), (a - 2, 262 - ((k + 1) % 3) * 9)], c3((0.38, 0.18, 0.36), 1.12 if k % 2 else 0.84), rim=0.8, ink=1.2)
    eye(p, 232, 176, 12)
    eye(p, 42, 176, 12)
    p.done(B4 + "house_veil.png")

    p = Pic(60, 150, 74, **v)
    p.beam((30, 150), (30, 26), 6, c3(SLATE, 0.8))
    p.shape([(16, 150), (24, 134), (36, 134), (44, 150)], c3(SLATE, 0.9), side=8)
    p.beam((30, 26), (46, 30), 4, c3(SLATE, 0.8))
    p.box(38, 46, 14, 16, GLOW, rim=0, ink=1.4, rough=0)
    p.shape([(45, 26), (58, 58), (52, 54), (46, 60), (39, 54), (32, 59)], (0.4, 0.2, 0.38), rim=1.2)
    p.done(B4 + "lamp.png")

    def slab(p):
        m = np.ones(p.a.shape, np.float32)
        p.ink = (0.035, 0.022, 0.06)
        p.blocks(m, SLATE, 85.3, 64, gap=0.8, wild=0.1, wrap=True)
        for k in range(9):                               # veins of violet
            q = p.rng.uniform([20, 10], [230, 200])
            pts = [q]
            for _ in range(5):
                pts.append(pts[-1] + (p.rng.uniform(-9, 9), p.rng.uniform(5, 12)))
            p.line([a for a in pts if a[1] < 250], wide=1.6)
            p.line([a + (1, 0) for a in pts if a[1] < 250], VIOLET, 0.7, 0.6)
        eye(p, 170, 96, 16)
        eye(p, 60, 224, 12)
    tile(256, 256, B4 + "slab.png", slab, 81)

    def mirror(p):                                       # the town again, hanging head down in polished dark
        p.lay(np.ones(p.a.shape, np.float32), (0.085, 0.06, 0.135))
        for x, w, h, k in ((20, 52, 190, 0.3), (92, 66, 240, 0.42), (150, 40, 150, 0.3), (214, 58, 215, 0.38)):
            c = c3(SLATE, k)
            for off in (0, -256, 256):
                q = p.mask([(x + off - w / 2, 0), (x + off + w / 2, 0), (x + off + w * 0.36, h * 0.55), (x + off + 14, h), (x + off - w * 0.36, h * 0.55)])
                p.lay(q, c)
                p.lay(q * (1 - moved(q, 1.4, 0)), VIOLET, 0.32)
                p.lay(q * (1 - moved(q, -w * 0.3, 0)), c3(c, 0.6))
        for y in range(16, 256, 40):
            p.line([(0, y), (256, y)], VIOLET, 0.8, 0.12)
    tile(256, 256, B4 + "mirror.png", mirror, 82)
    curb(B4 + "ground.png", c3(SLATE, 1.25), 42, 83)

    def far(put, fill, rng, W, H):
        for y, col, k in ((820, (0.23, 0.15, 0.36), 1.0), (900, (0.14, 0.09, 0.235), 1.4)):
            put(fill(ridge(rng, W, y, 14, 120) + [(W + 40, H), (-20, H)]), col)
            for _ in range(20):
                x, s, t, b = rng.uniform(0, W), rng.uniform(16, 34) * k, rng.uniform(90, 330) * k, rng.uniform(-40, 40)
                put(fill([(x - s, y + 40), (x - s * 0.6, y - t * 0.5), (x + b, y - t), (x + s * 0.6, y - t * 0.5), (x + s, y + 40)]), col)
        put((np.mgrid[:H, :W][0] > 980).astype(np.float32), (0.085, 0.055, 0.14))
    sky(B4 + "sky.webp", [(0.055, 0.036, 0.11), (0.1, 0.065, 0.18), (0.17, 0.11, 0.29), (0.26, 0.17, 0.42), (0.38, 0.27, 0.56), (0.5, 0.38, 0.68)],
        (1240, 420, 128), (0.98, 0.8, 0.56), (0.15, 0.095, 0.26), (0.5, 0.36, 0.74), 13, far, stars=30, hollow=(0.06, 0.036, 0.11))


# --- the library -------------------------------------------------------------------------------------------

LIB = "worlds/library_heart/art/"


def grain(path, paint, seed):
    """Light and dark alone, with alpha, to lie over any flat colour already drawn."""
    p = Pic(256, 256, seed)
    H, W = p.a.shape
    p.blot = noise(H, W, 30 * S, seed, True) * 0.6 + noise(H, W, 10 * S, seed + 1, True) * 0.4
    p.grit = noise(H, W, 1.7 * S, seed + 2, True)
    grey = (0.5, 0.5, 0.5)
    p.lay(np.ones((H, W), np.float32), grey)
    p.ink = (0, 0, 0)
    paint(p, grey)
    v = p.rgb.mean(2)
    v = cv2.resize(v, (W // 2, H // 2), interpolation=cv2.INTER_AREA)
    a = np.clip(np.abs(v - 0.5) * 2, 0, 1) * np.where(v > 0.5, 0.42, 0.95)
    out = np.dstack([np.where(v > 0.5, 1.0, 0.0), np.where(v > 0.5, 0.8, 0.0), np.where(v > 0.5, 0.56, 0.0), a])
    Image.fromarray((out * 255).round().astype(np.uint8), "RGBA").save(path)


def library():
    # the painted beam stood on its end, for everything upright
    Image.open("worlds/books/stopped_clocks/art/plank.png").rotate(-90, expand=True).save("worlds/books/stopped_clocks/art/pole.png")

    def stone(p, grey):
        p.blocks(np.ones(p.a.shape, np.float32), grey, 51.2, 32, gap=1.0, wrap=True, wild=0.2)
        for _ in range(7):
            q = p.rng.uniform([20, 20], [230, 210])
            pts = [q]
            for _ in range(4):
                pts.append(pts[-1] + (p.rng.uniform(-6, 6), p.rng.uniform(4, 9)))
            p.line(pts, wide=0.9, alpha=0.8)
    grain("resources/textures/stone.png", stone, 91)

    def wood(p, grey):
        H, W = p.a.shape
        yy, xx = np.mgrid[:H, :W] / S
        for k in range(8):
            y = k * 32
            band = ((yy >= y) & (yy < y + 32)).astype(np.float32)
            p.lay(band, c3(grey, p.rng.uniform(0.76, 1.12)))
            run = np.sin((yy - y) / 32 * 2 * np.pi * 3 + np.sin(xx / 256 * 2 * np.pi * (1 + k % 3) + k) * 1.7 + p.blot * 2.4)
            p.lay(band * (run > 0.86), c3(grey, 0.52), 0.8)
            p.lay(band * ((yy > y + 1) & (yy < y + 2.4)), c3(grey, 1.6))
            p.line([(0, y), (256, y)], wide=1.8)
            x = (k * 97) % 256
            p.line([(x, y), (x, y + 32)], wide=1.4)
            for q in (5, 27):
                p.shape([(x + 5 + np.cos(v) * 1.2, y + q + np.sin(v) * 1.2) for v in np.linspace(0, 6.3, 8)], (0, 0, 0), rim=0, ink=0, rough=0)
        p.line([(0, 256), (256, 256)], wide=1.8)
    grain("resources/textures/wood.png", wood, 92)

    furniture()

    # sixteen spines in a row, in greys, each cell 20 by 60: whoever lays one tints it
    p = Pic(320, 60, 93, rim=(1, 0.93, 0.8))
    for k in range(16):
        x = k * 20 + 2
        g = p.rng.uniform(0.62, 0.8)
        p.box(x, 2, 16, 56, (g, g, g), side=4.5, rim=1.6, ink=1.6, rough=0.12)
        band = (1.0, 0.86, 0.6)
        for y in ((9, 12), (8, 48), (7, 28, 49), (10, 14, 46))[k % 4]:
            p.box(x, y, 16, 2.4, band, rim=0, ink=0.6, rough=0, side=4.5)
        if k % 3 == 0:
            p.box(x + 4, 18, 8, 9, (0.97, 0.92, 0.82), rim=0, ink=0.7, rough=0)
        elif k % 3 == 1:
            p.shape([(x + 8, 19), (x + 11, 24), (x + 8, 29), (x + 5, 24)], band, rim=0, ink=0.6, rough=0)
    p.done(LIB + "spines.png", 0.3)


def lancet(cx, w, top, foot, sharp=0.95):
    t = np.linspace(0, 1, 20)
    left = [(cx - w / 2 + (1 - np.cos(a * np.pi / 2)) * w / 2, top + w * sharp * (1 - np.sin(a * np.pi / 2))) for a in t]
    return [(cx - w / 2, foot)] + left + [(2 * cx - x, y) for x, y in left[::-1]] + [(cx + w / 2, foot)]


def furniture():
    STONE = (0.42, 0.33, 0.27)
    p = Pic(220, 480, 101)                       # a great window: amber glass in lead, a rose at its head
    m = p.shape(lancet(110, 196, 8, 456), STONE, side=0)
    p.blocks(m, STONE, 30, 22, gap=0.9)
    m = p.shape(lancet(110, 158, 32, 452), (0.72, 0.4, 0.16), rim=0, ink=2.4, rough=0)
    for j, y in enumerate(range(40, 460, 42)):
        for k in range(5):
            tone = c3((0.92, 0.53, 0.2), p.rng.choice([0.72, 0.86, 1.0, 1.12]))
            q = p.mask([(31 + k * 31.6, y), (62.6 + k * 31.6, y), (62.6 + k * 31.6, y + 42), (31 + k * 31.6, y + 42)]) * m
            p.lay(q, tone)
            p.lay(q * (1 - moved(q, 3, 3)), c3(tone, 1.25), 0.7)
    yy, xx = np.mgrid[:p.a.shape[0], :p.a.shape[1]] / S
    p.lay(m * (np.hypot(xx - 110, (yy - 250) * 0.6) + p.blot * 6 < 66), (1.0, 0.76, 0.42), 0.4)
    for k in range(6):
        p.line([(31 + k * 31.6, 20), (31 + k * 31.6, 456)], wide=2.2, inside=m)
    for y in range(40, 460, 42):
        p.line([(20, y), (200, y)], wide=2.0, inside=m)
    ring = lambda r, n=40: [(110 + np.cos(v) * r, 122 + np.sin(v) * r) for v in np.linspace(0, 2 * np.pi, n)]
    p.shape(ring(46), STONE, side=6)
    r0 = p.shape(ring(38), (1.0, 0.68, 0.32), rim=0, ink=1.6, rough=0)
    for v in np.linspace(0, 2 * np.pi, 9)[:-1]:
        d = np.array([np.cos(v), np.sin(v)])
        c = np.array([110, 122]) + d * 24
        o = np.array([-d[1], d[0]])
        p.shape([c - d * 12, c + o * 8, c + d * 12, c - o * 8], (0.72, 0.26, 0.16), rim=0, ink=1.4, rough=0, inside=r0)
    p.shape(ring(9), GOLD, rim=0, ink=1.6, rough=0)
    p.box(2, 454, 216, 15, STONE, side=18, rim=2)
    p.done(LIB + "window.png", by=FINE)

    p = Pic(96, 160, 102)
    pts = [(12, 10), (84, 10), (84, 152), (72, 134), (60, 154), (48, 136), (36, 154), (24, 134), (12, 152)]
    m = p.shape(pts, (0.5, 0.13, 0.11), side=14, rim=1.4)
    for x in (30, 52, 68):
        p.line([(x, 14), (x + 2, 80), (x - 1, 150)], c3((0.5, 0.13, 0.11), 0.6), 2.2, 0.7, m)
    for x in (18, 78):
        p.line([(x, 12), (x, 142)], GOLD, 2.2, 0.9, m)
    a = np.linspace(0, 2 * np.pi, 40)
    p.line([(48 + np.cos(v) * 19, 66 + np.sin(v) * 19) for v in a], wide=6)
    p.line([(48 + np.cos(v) * 19, 66 + np.sin(v) * 19) for v in a], GOLD, 3.4)
    p.shape([(48, 56), (55, 66), (48, 76), (41, 66)], GOLD, rim=0, rough=0)
    p.beam((4, 10), (92, 10), 7, WOOD)
    for x in (4, 92):
        p.shape([(x + np.cos(v) * 4, 10 + np.sin(v) * 4) for v in a], GOLD, rim=0, ink=1.2, rough=0)
    p.done(LIB + "banner.png", by=FINE)

    def shaft(p):                                # the wall between the hall and a wing: 60 wide, repeating down
        m = np.ones(p.a.shape, np.float32)
        p.blocks(m, STONE, 60, 30, gap=1.0, wild=0.12)
        p.lay(m * (np.mgrid[:p.a.shape[0], :p.a.shape[1]][1] > 46 * S), c3(STONE, 0.55), 0.7)
        p.box(-4, 66, 68, 18, c3(STONE, 1.15), rim=0)
        p.box(-4, 63, 68, 4, GOLD, rim=0, rough=0.08)
        p.box(-4, 83, 68, 4, GOLD, rim=0, rough=0.08)
        p.shape([(30, 67), (37, 75), (30, 83), (23, 75)], GOLD, rim=0, rough=0)
        p.lay(m * (np.mgrid[:p.a.shape[0], :p.a.shape[1]][1] < 2 * S), GOLD, 0.7)
    tile(60, 150, LIB + "shaft.png", shaft, 103)

    p = Pic(180, 340, 104, rim=(1, 1, 1))        # a wing's door, in greys, lit in the wing's own colour
    g = (0.66, 0.66, 0.66)
    t = np.linspace(np.pi, 2 * np.pi, 40)
    out = [(90 + np.cos(v) * 84, 92 + np.sin(v) * 84) for v in t]
    inn = [(90 + np.cos(v) * 62, 92 + np.sin(v) * 62) for v in t]
    m = np.clip(p.mask(out + [(174, 338), (6, 338)]) - p.mask(inn + [(152, 340), (28, 340)]), 0, 1)
    p.shape(m, g, side=5, rim=2.2, ink=2.0)
    for v in np.linspace(np.pi, 2 * np.pi, 12)[1:-1]:
        d = np.array([np.cos(v), np.sin(v)])
        p.line([(90, 92) + d * 62, (90, 92) + d * 84], wide=1.6)
    for y in range(92, 340, 31):
        p.line([(6, y), (28, y)], wide=1.6)
        p.line([(152, y), (174, y)], wide=1.6)
    p.shape([(78, 2), (102, 2), (98, 36), (82, 36)], c3(g, 1.3), side=5)
    p.shape([(90, 8), (95, 18), (90, 28), (85, 18)], (1, 1, 1), rim=0, rough=0)
    for x in (0, 146):
        p.box(x + 2, 322, 30, 17, c3(g, 1.15), side=6)
        p.box(x + 2, 84, 30, 9, c3(g, 1.15), side=6)
    p.done(LIB + "door.png", by=FINE)

    p = Pic(350, 390, 106)                       # the stone index, its names left for the game to write
    p.box(5, 346, 340, 42, STONE, side=14, rim=2)
    p.blocks(p.mask([(6, 356), (344, 356), (344, 387), (6, 387)]), STONE, 58, 31)
    p.box(25, 334, 300, 14, c3(STONE, 1.2), side=12, rim=2)
    slab = [(45, 336), (53, 38), (70, 20), (112, 5), (238, 5), (280, 20), (297, 38), (305, 336)]
    m = p.shape(slab, c3(STONE, 0.95), side=16, rim=2.6, ink=2.4)
    inner = [(62, 326), (69, 48), (84, 32), (118, 20), (232, 20), (266, 32), (281, 48), (288, 326)]
    q = p.shape(inner, c3(STONE, 0.68), rim=0, ink=1.8, rough=0.1)
    p.lay(q * (1 - moved(q, 5, 5)), c3(STONE, 0.4))
    p.line(inner, GOLD, 1.8, 0.8, m)
    for c in ([(48, 232), (62, 224), (74, 236), (92, 230), (99, 246)], [(300, 120), (284, 128), (276, 118), (262, 131)], [(180, 6), (176, 18), (184, 30)]):
        p.line(c, wide=1.6, inside=m)
    for x in (175,):
        p.shape([(x, 26), (x + 8, 36), (x, 46), (x - 8, 36)], GOLD, rim=0, ink=1.6)
    p.done(LIB + "index.png", by=FINE)

    p = Pic(130, 140, 105)
    p.box(8, 14, 114, 122, WOOD, side=10)
    p.box(2, 6, 126, 10, c3(WOOD, 1.35), side=10)
    for r in range(5):
        for c in range(3):
            x, y = 15 + c * 34, 21 + r * 23
            p.box(x, y, 31, 19, c3(WOOD, p.rng.uniform(1.25, 1.6)), side=3, rim=1.0, ink=1.2)
            p.box(x + 9, y + 4, 13, 6, (0.88, 0.8, 0.64), rim=0, ink=0.8, rough=0)
            p.shape([(x + 15.5 + np.cos(v) * 2, y + 14 + np.sin(v) * 2) for v in np.linspace(0, 6.3, 10)], GOLD, rim=0, ink=0.8, rough=0)
    p.done(LIB + "drawers.png", by=FINE)


def beings():
    """The library's own, none of them a person: a pen, a walking heap of pages, a melting candle, an empty suit of
    armour and a piece of the stone index. Drawn at twice their size, facing left; points are theirs in the game."""
    D = "characters/people/art/"
    P = lambda *q: [(60 - x * 2, 200 + y * 2) for x, y in q]
    new = lambda n: Pic(120, 206, n)
    fold = lambda p, m, col, *lines: [p.line(P(*l), c3(col, 0.5), 3.4, 0.75, m) or p.line([(x - 2.6, y) for x, y in P(*l)], c3(col, 1.4), 1.3, 0.8, m) for l in lines]

    BLUE = (0.25, 0.3, 0.5)
    PAGE = (0.86, 0.8, 0.68)
    p = new(201)                                             # the scribe: a pen standing in a skirt of pages
    for k, (x, y) in enumerate([(-13, -20), (-7, -23), (0, -24), (7, -22), (11, -17)]):
        m = p.shape(P((x - 5, y), (x + 4, y - 2), (x + 5.5, -1 - k % 2 * 2), (x - 6, 0 - (k + 1) % 2 * 3)), c3(PAGE, 0.78 + 0.07 * (k % 3)), side=5)
        for j in range(5):
            yy = y + 6 + j * 3.4
            p.line(P((x - 3, yy), (x + 2.5, yy - 0.4)), (0.24, 0.26, 0.46), 1.2, 0.8, m)
    m = p.shape(P((2, -92), (6, -79), (10, -66), (8, -53), (11, -36), (14, -15), (6, -18), (0, -13), (-7, -18), (-15, -13), (-11, -32), (-8, -51), (-10, -63), (-6, -78)), BLUE, side=12, rim=2.2, ink=2.2)
    fold(p, m, BLUE, [(2, -48), (4, -16)], [(-4, -48), (-7, -16)])
    m = p.shape(P((2, -93), (6, -79), (9, -70), (4, -66), (-3, -67), (-8, -71), (-6, -78)), GOLD, side=8, rim=1.6, ink=2.0)
    p.line(P((2, -90), (1.4, -73)), wide=2.0, inside=m)
    p.shape([(60 - 1.3 * 2 + np.cos(v) * 3.2, 200 - 72 * 2 + np.sin(v) * 3.2) for v in np.linspace(0, 6.3, 16)], INK, rim=0, ink=0, rough=0)
    p.shape(P((10, -52), (-9, -50), (-9, -46), (10, -48)), GOLD, rim=0, ink=1.6, side=6)
    p.done(D + "scribe.png")

    BROWN = (0.46, 0.3, 0.2)
    p = new(202)                                             # the merchant: a heap of pages under a leather sack
    for r in range(4):
        y = -2 - r * 5
        w = 21 - r
        for k in range(6):
            x = -w + 2 + k * (2 * w - 4) / 5
            j = p.rng.uniform(-1.6, 1.6, 4)
            m = p.shape(P((x - 5, y - 7 + j[0]), (x + 5, y - 7 + j[1]), (x + 5.4, y + 1 + j[2]), (x - 5.4, y + 1 + j[3])), c3(PAGE, p.rng.uniform(0.62, 0.95)), side=3, rim=0.9, ink=1.3)
            p.line(P((x - 3, y - 3), (x + 3, y - 3)), (0.35, 0.24, 0.2), 1.0, 0.6, m)
    m = p.shape(P((4, -60), (11, -54), (17, -41), (21, -24), (20, -15), (13, -19), (6, -14), (-1, -19), (-8, -14), (-14, -19), (-19, -14), (-18, -28), (-12, -46), (-5, -57)), BROWN, side=13, rim=2.2, ink=2.2)
    fold(p, m, BROWN, [(6, -44), (9, -19)], [(-3, -46), (-5, -19)], [(-10, -40), (-14, -20)])
    p.shape(P((-10, -36), (-3, -37), (-3, -29), (-10, -28)), c3(BROWN, 1.3), side=3, rim=1, ink=1.4)
    p.shape(P((19, -27), (-17, -25), (-17.5, -21), (20, -23)), (0.28, 0.16, 0.12), rim=1, ink=1.4, side=6)
    p.shape(P((9, -27), (3, -27), (3, -21), (9, -21)), GOLD, rim=0, ink=1.4)
    p.done(D + "merchant.png")

    p = Pic(110, 50, 203)                                    # what shelters its head: a book, open face down
    p.shape([(8, 40), (54, 14), (102, 40), (92, 46), (54, 26), (16, 46)], PAGE, side=9, rim=0, ink=2.0)
    for k in range(3):
        p.line([(13 + k * 2.5, 42 - k * 1.5), (54, 19 + k * 2.4), (97 - k * 2.5, 42 - k * 1.5)], (0.4, 0.3, 0.24), 0.9, 0.7)
    m = p.shape([(3, 37), (54, 5), (107, 37), (101, 41), (54, 14), (9, 41)], (0.5, 0.17, 0.13), side=12, rim=1.8, ink=2.0)
    p.shape([(47, 9), (61, 9), (61, 17), (47, 17)], GOLD, rim=0, ink=1.2)
    p.done(D + "book_hat.png")

    WAX = (0.6, 0.45, 0.33)
    p = new(204)                                             # the bearer: a candle that has walked and run
    m = p.shape(P((9, -76), (14, -66), (12, -54), (14, -30), (18, -3), (14, 0), (11, -5), (8, -1), (4, -1), (1, -6), (-3, 0), (-8, 0), (-10, -5), (-14, 0), (-20, -1), (-18, -30), (-17, -58), (-11, -77), (-2, -83)), WAX, side=14, rim=2.4, ink=2.2)
    fold(p, m, WAX, [(-12, -54), (-14, -8)], [(5, -40), (7, -8)])
    for x, y0, y1 in ((9, -56, -34), (3, -50, -22), (-3, -56, -38), (-9, -50, -16), (-14, -60, -40), (12, -30, -14)):
        d = p.shape(P((x - 2.4, y0), (x + 2.4, y0), (x + 2, y1 + 3), (x, y1), (x - 2, y1 + 3)), c3(WAX, 1.16), rim=0.9, ink=0, inside=m)
        p.lay(np.clip(moved(d, 1.5, 2) - d, 0, 1) * m, c3(WAX, 0.55))
    p.shape(P((14, -58), (11, -52), (-2, -50), (-16, -55), (-17, -62), (-3, -57)), c3(WAX, 1.2), side=8, rim=1.4, ink=1.6)
    p.done(D + "bearer.png")

    STEEL = (0.36, 0.36, 0.4)
    p = new(205)                                             # the knight: armour kneeling, and nobody in it
    CAPE = (0.36, 0.14, 0.13)
    m = p.shape(P((-3, -54), (-14, -47), (-21, -22), (-29, -1), (-23, -4), (-18, 0), (-12, -5), (-5, 0), (3, -28)), CAPE, side=14, rim=0, ink=2.2)
    fold(p, m, CAPE, [(-10, -44), (-20, -4)], [(-6, -40), (-10, -6)])
    p.shape(P((-7, -23), (2, -21), (3, -5), (-20, 0), (-21, -5), (-4, -9)), c3(STEEL, 0.6), side=5, rim=0, ink=2.0)
    p.shape(P((-6, -28), (15, -29), (17, -19), (-4, -15)), STEEL, side=4, under=4, rim=1.6, ink=2.0)
    p.shape(P((19, -21), (18, -4), (23, 0), (8, 0), (10, -20)), STEEL, side=5, rim=1.8, ink=2.0)
    p.shape(P((9, -29), (15, -31), (21, -26), (20, -19), (13, -17), (9, -21)), c3(STEEL, 1.25), side=4, rim=1.6, ink=1.8)
    m = p.shape(P((9, -54), (13, -43), (9, -31), (7, -20), (-10, -20), (-11, -38), (-7, -54)), STEEL, side=11, rim=2.0, ink=2.2)
    for k in range(3):
        p.line(P((-10, -33 + k * 4.4), (9 - k, -32 + k * 4.4)), wide=1.8, inside=m)
    for q in ([(8, -48), (3, -43), (6, -39), (0, -34)], [(3, -43), (-3, -45)]):   # cracks, and the ember behind them
        p.line(P(*q), (0.95, 0.42, 0.14), 2.2, inside=m)
        p.line(P(*q), (1.0, 0.82, 0.45), 0.9, inside=m)
    p.shape(P((8, -51), (4, -55), (-4, -55), (-9, -49), (-8, -41), (0, -39), (7, -43)), c3(STEEL, 1.15), side=7, rim=1.8, ink=2.0)
    p.line(P((6, -45), (-8, -46)), wide=1.4)
    p.done(D + "knight.png")

    p = Pic(50, 50, 206)
    p.shape([(16, 6), (30, 4), (42, 14), (43, 32), (33, 42), (15, 43), (5, 33), (8, 16)], STEEL, side=9, rim=2.0, ink=2.0)
    p.shape([(6, 25), (28, 23), (28, 28), (6, 30)], (0.03, 0.02, 0.02), rim=0, ink=1, rough=0)
    for x in (10, 15, 20):
        p.line([(x, 33), (x + 0.5, 39)], wide=1.6)
    p.line([(30, 5), (33, 24), (31, 42)], wide=1.4)
    p.line([(17, 7), (15, 22)], GOLD, 1.6, 0.8)
    p.done(D + "helm.png")

    p = Pic(50, 130, 207)
    p.shape([(20, 32), (30, 32), (29, 118), (25, 127), (21, 118)], (0.6, 0.6, 0.64), side=5, rim=1.4, ink=1.8)
    p.line([(25, 36), (25, 104)], (0.25, 0.25, 0.3), 1.4)
    p.beam((4, 30), (46, 30), 7, GOLD, side=0, ink=1.8, rim=0)
    p.beam((25, 27), (25, 8), 6, (0.36, 0.2, 0.14), ink=1.6)
    p.shape([(25 + np.cos(v) * 5.5, 7 + np.sin(v) * 5.5) for v in np.linspace(0, 6.3, 20)], GOLD, rim=0, ink=1.6)
    p.done(D + "sword.png")

    ROCK = (0.47, 0.37, 0.3)
    p = new(208)                                             # the keeper: stones of the index, standing up
    out = P((3, -86), (11, -81), (16, -69), (15, -57), (18, -38), (21, -14), (22, 0), (-21, 0), (-20, -18), (-17, -46), (-16, -64), (-10, -79))
    m = p.shape(out, ROCK, rim=0, ink=2.4)
    p.blocks(m, ROCK, 22, 14, gap=0.8)
    p.lay(m * (1 - moved(m, -20, 0)), c3(ROCK, 0.42), 0.6)
    p.lay(m * (1 - moved(m, 2.4, 1.2)), GOLD, 0.85)
    b = p.shape(P((11, -56), (3, -56), (4, -2), (14, -2)), (0.2, 0.13, 0.12), rim=0, ink=1.4, side=3)
    for k in range(11):
        y = -52 + k * 4.6
        w = 1.6 + (k * 1.7) % 2.2
        x = 7 + k * 0.2
        p.line(P((x - w, y), (x + w, y)), GOLD, 1.8, 0.95, b)
        if k % 3 == 0:
            p.line(P((x, y), (x, y + 2.4)), GOLD, 1.5, 0.95, b)
    for q in (P((-12, -30), (-7, -30), (-7, -22), (-12, -22), (-12, -30)), P((-10, -56), (-5, -53), (-10, -50), (-10, -56))):
        p.line(q, GOLD, 1.5, 0.55, m)
    p.done(D + "keeper.png")


# --- the boss: a book cut through, its ending gone white ------------------------------------------------------

B15 = "worlds/books/severed_tale/art/"


def severed_tale():
    PAGE, RED, TEXT = (0.86, 0.79, 0.66), (0.46, 0.15, 0.13), (0.38, 0.27, 0.24)

    def blank(p, x0, wide):
        """from x0 on it is bare paper, and `wide` further on nothing, by torn steps"""
        H, W = p.a.shape
        yy, xx = np.mgrid[:H, :W] / S
        d = (xx + 0.18 * (yy - 150) + noise(H, W, 22 * S, 77) * 13 + noise(H, W, 7 * S, 78) * 5 - x0) / wide
        a = p.a.copy()
        p.lay((d > 0) * a, (0.93, 0.91, 0.87))
        p.lay(((d > 0) & (d < 0.07)) * a, INK, 0.8)
        p.lay(((d > 0.07) & (p.grit < -0.5)) * a, (0.75, 0.72, 0.68), 0.5)
        p.a = a * np.where(d > 1, 0, np.where(d > 0.45, (noise(H, W, 6 * S, 79) > (d - 0.45) * 3.2 - 0.9) * 1.0, 1))

    # it stands open on its hem at (150, 270); each picture is less written than the one before, the last is whole
    for n, (x0, wide) in enumerate(((236, 74), (204, 92), (166, 116), (0, 0))):
        p = Pic(300, 276, 303)
        r = p.rng
        p.shape([(150, 34), (26, 14), (10, 250), (60, 268), (150, 276)], RED, under=8, rim=2.6, ink=2.6)
        p.shape([(150, 34), (274, 14), (290, 250), (240, 268), (150, 276)], c3(RED, 0.75), side=20, rim=0, ink=2.6)
        for k in range(6):
            d = k * 5
            m = p.shape([(148, 42 + d * .5), (36 + d * 1.6, 26 + d), (24 + d * 1.7, 238 - d * .7), (66 + d, 250 - d), (148, 262 - d)], c3(PAGE, .72 + k * .055), rim=1.2, ink=1.5)
            q = p.shape([(152, 42 + d * .5), (264 - d * 1.6, 26 + d), (276 - d * 1.7, 238 - d * .7), (234 - d, 250 - d), (152, 262 - d)], c3(PAGE, .62 + k * .05), rim=.6, ink=1.5)
        for k in range(13):
            y = 66 + k * 13
            p.line([(68, y), (68 + r.uniform(45, 68), y + 3)], TEXT, 2, .8, m)
            p.line([(166, y + 3), (166 + r.uniform(30, 58), y)], TEXT, 2, .7, q)
        if wide:
            blank(p, x0, wide)
        else:
            p.line([(150, 40), (150, 262)], wide=2.4)
        p.done(B15 + "tale_%d.png" % n)

    p = Pic(300, 276, 304)                                     # the cut, and the dark it looks out of
    p.shape([(152, 40), (160, 80), (146, 112), (166, 142), (148, 176), (160, 214), (150, 262), (140, 214), (128, 178), (136, 140), (118, 112), (138, 78)], (0.05, 0.03, 0.05), rim=0, ink=2.6)
    p.shape([(74, 120), (136, 108), (150, 140), (132, 166), (82, 158)], (0.05, 0.03, 0.05), rim=0, ink=2.4)
    p.done(B15 + "cut.png")

    p = Pic(46, 50, 305)                                       # a leaf torn out of it
    m = p.shape([(6, 7), (39, 4), (41, 40), (34, 36), (28, 43), (21, 38), (13, 45), (7, 40)], PAGE, side=6, rim=1.4, ink=1.8)
    for k in range(5):
        p.line([(12, 12 + k * 5.5), (24 + (k * 7) % 11, 12 + k * 5.5)], TEXT, 1.4, 0.8, m)
    p.done(B15 + "leaf.png")

    def leaves(p):                                             # the ground is leaves, pressed by their own weight
        p.lay(np.ones(p.a.shape, np.float32), c3(PAGE, 0.5))
        for k in range(32):
            y = k * 8
            p.box(-2, y, 260, 8, c3(PAGE, p.rng.uniform(0.46, 0.72)), rim=0, ink=0.7, rough=0.1)
            if k % 9 == 4:
                p.box(-2, y, 260, 8, c3(RED, 0.8), rim=0, ink=1.2)
            x = p.rng.uniform(20, 230)
            p.line([(x, y + 1), (x + p.rng.uniform(-3, 3), y + 7)], wide=1.0)
    tile(256, 256, B15 + "leaves.png", leaves, 306)
    curb(B15 + "ground.png", c3(PAGE, 0.86), 42, 307)

    def spines(p):                                             # the walls are books, shelved to the roof
        p.lay(np.ones(p.a.shape, np.float32), (0.05, 0.03, 0.04))
        for row in range(2):
            x, k = 0, row * 3
            for w in (30, 38, 26, 34, 42, 28, 32, 26):
                col = [RED, (0.2, 0.25, 0.42), (0.18, 0.33, 0.28), (0.42, 0.27, 0.18)][(k * 7 + row) % 4]
                h = 104 + (k * 5) % 14
                p.box(x + 1, row * 128 + 122 - h, w - 2, h, c3(col, 0.8), side=w * 0.25, rim=1.4)
                for q in (16, h - 14):
                    p.line([(x + 4, row * 128 + 122 - h + q), (x + w - 5, row * 128 + 122 - h + q)], GOLD, 1.6, 0.7)
                x, k = x + w, k + 1
            p.box(-2, row * 128 + 121, 260, 8, (0.3, 0.18, 0.12), rim=1.0)
    tile(256, 256, B15 + "spines.png", spines, 308)

    def far(put, fill, rng, W, H):                             # stacks of books as high as towers, and lone leaves standing
        for y, col, k in ((860, (0.27, 0.12, 0.12), 1.0), (960, (0.17, 0.075, 0.085), 1.5)):
            put(fill([(-20, y), (W + 40, y), (W + 40, H), (-20, H)]), col)
            for _ in range(11):
                x, top = rng.uniform(0, W), y
                for _ in range(rng.integers(4, 11)):
                    w, h, dx = rng.uniform(70, 110) * k, rng.uniform(18, 30) * k, rng.uniform(-9, 9) * k
                    put(fill([(x + dx - w / 2, top - h), (x + dx + w / 2, top - h + rng.uniform(-4, 4)), (x + dx + w / 2, top), (x + dx - w / 2, top)]), c3(col, rng.uniform(0.86, 1.14)))
                    top -= h
    sky(B15 + "sky.webp", [(0.07, 0.028, 0.045), (0.12, 0.045, 0.06), (0.2, 0.075, 0.085), (0.31, 0.12, 0.11), (0.45, 0.2, 0.15), (0.6, 0.32, 0.2)],
        (1040, 400, 110), (0.98, 0.9, 0.76), (0.18, 0.07, 0.08), (0.62, 0.34, 0.24), 15, far, stars=0)


# --- book 5: inside the great lighthouse --------------------------------------------------------------

B5 = "worlds/books/last_light/art/"
WET = (0.17, 0.29, 0.33)
BRONZE = (0.52, 0.36, 0.2)
FOAM = (0.62, 0.82, 0.8)


def lancet_window(p, x, y, w, h):
    """A deep window in the tower's wall: the black sea, a line of dead lighthouses, one star."""
    m = p.arch(x, y, w, h, (0.035, 0.07, 0.1), frame=c3(WET, 1.3), thick=11, point=0.35)
    sea = p.mask([(x - w, y - h * 0.36), (x + w, y - h * 0.36), (x + w, y), (x - w, y)]) * m
    p.lay(sea, (0.05, 0.13, 0.17))
    for k in range(6):
        yy = y - h * 0.34 + k * h * 0.06
        p.line([(x - w * 0.45 + p.rng.uniform(0, w * 0.4), yy), (x + p.rng.uniform(0, w * 0.45), yy)], FOAM, 0.8, 0.35, m)
    for dx, k in ((-0.26, 0.24), (0.18, 0.34)):
        b = x + w * dx
        p.lay(p.mask([(b - 5 * k * 3, y - h * 0.35), (b - 3 * k * 3, y - h * (0.35 + k)), (b + 3 * k * 3, y - h * (0.35 + k)), (b + 5 * k * 3, y - h * 0.35)]) * m, (0.02, 0.04, 0.06))
    p.lay(m * (1 - moved(m, 7, 5)), c3(WET, 0.4))
    p.box(x - w / 2 - 15, y - 3, w + 30, 11, c3(WET, 1.35), side=10)


def last_light():
    v = {"rim": (0.98, 0.7, 0.4), "ink": (0.02, 0.04, 0.055)}

    def course(p):                                      # the tower's wall, dark and wet
        p.ink = (0.02, 0.04, 0.055)
        p.blocks(np.ones(p.a.shape, np.float32), c3(WET, 0.62), 85.3, 42.66, gap=0.9, wild=0.13, wrap=True)
        for _ in range(26):                             # salt that ran down it
            a = p.rng.uniform([6, 4], [250, 190])
            p.line([a, a + (p.rng.uniform(-1, 1), p.rng.uniform(14, 50))], FOAM, 0.7, 0.13)
    tile(256, 256, B5 + "course.png", course, 101)

    def mural(p):                                       # the same wall where a flame falls on it: drawings
        warm = (0.56, 0.38, 0.25)
        p.blocks(np.ones(p.a.shape, np.float32), warm, 85.3, 42.66, gap=0.9, wild=0.1, wrap=True)
        ink, red = (0.17, 0.08, 0.06), (0.62, 0.2, 0.11)
        for y, amp in ((214, 6), (228, 5), (242, 4)):
            p.line([(x, y + np.sin(x / 256 * 2 * np.pi * 6) * amp) for x in np.arange(0, 257, 4)], ink, 1.8, 0.75)
        for x, k in ((52, 1.0), (178, 0.72)):          # towers, and the lines that go out of them
            y = 206
            for a, b in (((-15, 0), (-9, -88)), ((15, 0), (9, -88)), ((-13, -88), (13, -88)), ((-8, -88), (-8, -106)), ((8, -88), (8, -106)), ((-12, -106), (0, -120)), ((12, -106), (0, -120)), ((-13, -30), (13, -30)), ((-11, -58), (11, -58))):
                p.line([(x + a[0] * k, y + a[1] * k), (x + b[0] * k, y + b[1] * k)], ink, 1.9, 0.75)
            for q in np.linspace(-2.7, -0.45, 7):
                c = np.array([x, y - 98 * k])
                d = np.array([np.cos(q), np.sin(q)])
                p.line([c + d * 22 * k, c + d * (38 + 9 * np.sin(q * 5)) * k], red, 2.0, 0.75)
        for x, y in ((116, 150), (232, 122)):          # boats
            p.line([(x - 20, y), (x - 12, y + 9), (x + 12, y + 9), (x + 20, y), (x - 20, y)], ink, 1.8, 0.7)
            p.line([(x, y), (x, y - 26), (x + 15, y - 6), (x, y - 6)], ink, 1.6, 0.7)
        for x, y in ((112, 52), (150, 30), (220, 58), (16, 40), (90, 24)):
            for q in np.arange(0, np.pi, np.pi / 3):
                p.line([(x - np.cos(q) * 5, y - np.sin(q) * 5), (x + np.cos(q) * 5, y + np.sin(q) * 5)], ink, 1.3, 0.65)
    tile(256, 256, B5 + "mural.png", mural, 102)

    def slab(p):
        p.ink = (0.02, 0.04, 0.055)
        p.blocks(np.ones(p.a.shape, np.float32), c3(WET, 0.95), 64, 32, gap=0.9, wild=0.15, wrap=True)
        for _ in range(30):                             # barnacles
            x, y = p.rng.uniform([8, 8], [248, 248])
            r = p.rng.uniform(1.6, 3.2)
            p.lay(p.mask([(x + np.cos(q) * r, y + np.sin(q) * r) for q in np.linspace(0, 6.3, 9)]), FOAM, 0.4)
            p.lay(p.mask([(x + np.cos(q) * r * 0.45, y + np.sin(q) * r * 0.45) for q in np.linspace(0, 6.3, 9)]), p.ink)
    tile(256, 256, B5 + "slab.png", slab, 103)

    def ice(p):
        p.lay(np.ones(p.a.shape, np.float32), (0.5, 0.72, 0.8))
        p.lay((p.blot > 0.2).astype(np.float32), (0.62, 0.82, 0.88), 0.8)
        p.lay((p.blot < -0.25).astype(np.float32), (0.36, 0.58, 0.68), 0.8)
        for _ in range(22):                             # cracks, each with its own glint
            q = p.rng.uniform([10, 10], [220, 200])
            d = p.rng.uniform([-26, 14], [26, 46])
            r = q + d * 0.5 + p.rng.uniform(-6, 6, 2)
            p.line([q, r, q + d], (0.2, 0.4, 0.5), 1.1, 0.7)
            p.line([q + (1.5, 0), r + (1.5, 0), q + d + (1.5, 0)], (0.93, 0.98, 1.0), 0.8, 0.8)
    tile(256, 256, B5 + "ice.png", ice, 108)
    curb(B5 + "ground.png", c3(WET, 1.5), 42, 104)

    p = Pic(150, 260, 105, **v)
    lancet_window(p, 75, 236, 84, 196)
    p.done(B5 + "window.png")

    p = Pic(62, 92, 106, **v)                           # a holder: three bronze feet and a bowl
    for a, b in (((31, 54), (12, 91)), ((31, 54), (50, 91)), ((31, 50), (31, 90))):
        p.beam(a, b, 5, c3(BRONZE, 0.85))
    p.box(17, 68, 28, 4, c3(BRONZE, 0.75), side=6)
    p.shape([(8, 32), (54, 32), (46, 48), (37, 56), (25, 56), (16, 48)], BRONZE, side=13)
    p.box(5, 27, 52, 7, c3(BRONZE, 1.25), side=12)
    for x in (18, 31, 44):
        p.line([(x, 38), (x, 46)], wide=1.8)
    p.done(B5 + "holder.png")

    p = Pic(96, 150, 107, **v)                          # the door's own lantern, a small lighthouse of bronze
    p.shape([(18, 150), (26, 104), (70, 104), (78, 150)], c3(WET, 1.2), side=20)
    p.box(14, 142, 68, 8, c3(WET, 1.5), side=16)
    p.box(18, 98, 60, 8, c3(BRONZE, 1.2), side=16)
    p.box(26, 46, 44, 52, (0.05, 0.09, 0.11), rim=0, rough=0.05)
    for x in (24, 39, 54, 69):
        p.beam((x, 46), (x, 98), 3.4, BRONZE)
    p.shape([(14, 46), (30, 24), (66, 24), (82, 46)], BRONZE, side=16)
    p.shape([(38, 24), (48, 6), (58, 24)], c3(BRONZE, 1.2), side=8)
    p.done(B5 + "lantern.png")

    p = Pic(96, 100, 109, **v)                          # a copper dish, facing right; its post is drawn by the code, as only the dish turns
    t = np.linspace(-1.25, 1.25, 17)
    back = [(58 - np.cos(a) * 34, 34 + np.sin(a) * 32) for a in t]
    p.shape(back + [(60, 34 + np.sin(1.25) * 32), (60, 34 - np.sin(1.25) * 32)], (0.72, 0.38, 0.22), side=0)
    p.shape([(60 + np.cos(a) * 9, 34 + np.sin(a) * 31) for a in np.linspace(0, 6.28, 25)], (0.98, 0.66, 0.4), rim=0, rough=0.05)
    p.shape([(60 + np.cos(a) * 4.5, 34 + np.sin(a) * 19) for a in np.linspace(0, 6.28, 21)], (0.8, 0.44, 0.26), rim=0, ink=0.8, rough=0.05)
    p.done(B5 + "dish.png")

    p = Pic(110, 150, 110, **v)                         # the statue: a small blind tower of stone
    m = p.shape([(20, 126), (30, 48), (80, 48), (90, 126)], c3(WET, 1.25), side=22)
    p.blocks(m * (p.blot > -0.1), c3(WET, 1.15), 20, 13, gap=0.8)
    p.box(24, 40, 62, 9, c3(WET, 1.6), side=16)
    p.box(36, 18, 38, 22, (0.05, 0.09, 0.11), rim=0, rough=0.05)
    for x in (34, 47, 60, 73):
        p.beam((x, 18), (x, 40), 3.4, c3(WET, 1.4))
    p.shape([(26, 18), (55, 2), (84, 18)], c3(WET, 1.5), side=16)
    p.arch(55, 104, 18, 34, INK, frame=c3(WET, 1.6), thick=4, point=0.4)
    p.done(B5 + "statue.png")

    p = Pic(30, 30, 111, **v)                           # one of its feet
    p.shape([(5, 29), (7, 8), (23, 8), (27, 29)], c3(WET, 1.1), side=7)
    p.done(B5 + "foot.png")

    ink, red = (0.13, 0.06, 0.05), (0.66, 0.2, 0.1)

    def tower(p, x, y, k, lit):
        for a, b in (((-15, 0), (-9, -70)), ((15, 0), (9, -70)), ((-13, -70), (13, -70)), ((-8, -70), (-8, -88)), ((8, -70), (8, -88)), ((-12, -88), (0, -102)), ((12, -88), (0, -102)), ((-13, -24), (13, -24)), ((-11, -48), (11, -48))):
            p.line([(x + a[0] * k, y + a[1] * k), (x + b[0] * k, y + b[1] * k)], ink, 2.2)
        if lit:
            for q in np.linspace(-2.9, -0.25, 9):
                c, d = np.array([x, y - 79 * k]), np.array([np.cos(q), np.sin(q)])
                p.line([c + d * 17 * k, c + d * (34 + 7 * np.sin(q * 5)) * k], red, 2.6)

    def rock(p, x, y, k, open_):
        p.line([(x - 24 * k, y), (x - 21 * k, y - 20 * k), (x - 9 * k, y - 36 * k), (x + 6 * k, y - 33 * k), (x + 19 * k, y - 19 * k), (x + 24 * k, y)], ink, 2.4)
        for e in (-7, 7):
            if open_:
                p.line([(x + e * k + np.cos(q) * 2.6 * k, y - 18 * k + np.sin(q) * 2.6 * k) for q in np.linspace(0, 6.3, 10)], red, 2.4)
            else:
                p.line([(x + e * k - 4 * k, y - 18 * k), (x + e * k + 4 * k, y - 18 * k)], ink, 2.2)

    def boat(p, x, y, k, way=1):
        p.line([(x - 13 * k, y), (x - 8 * k, y + 6 * k), (x + 8 * k, y + 6 * k), (x + 13 * k, y), (x - 13 * k, y)], ink, 2.0)
        p.line([(x, y), (x, y - 18 * k), (x + 11 * k * way, y - 4 * k), (x, y - 4 * k)], ink, 1.8)

    def sea(p, y, x0=10, x1=150):
        for j in range(3):
            p.line([(x, y + j * 8 + np.sin(x * 0.33 + j) * 2.6) for x in np.arange(x0, x1 + 1, 3)], ink, 1.9, 0.85)

    for n in range(4):                                  # the promise, in four drawings: lamp and rock and the boats
        p = Pic(160, 140, 112 + n, **v)
        t = np.linspace(0, 1, 9)                        # torn plaster it was drawn on
        edge = [(4 + 152 * a, 5 + p.rng.uniform(-3, 3)) for a in t] + [(155 + p.rng.uniform(-3, 3), 5 + 130 * a) for a in t[1:]] + [(155 - 151 * a, 135 + p.rng.uniform(-3, 3)) for a in t[1:]] + [(4 + p.rng.uniform(-3, 3), 135 - 130 * a) for a in t[1:-1]]
        p.shape(edge, (0.82, 0.66, 0.47), side=5, rough=0.09)
        sea(p, 110)
        if n == 0:                                      # the lamp burns, the rock beside it, the boats come to it
            tower(p, 48, 108, 0.9, True); rock(p, 88, 108, 0.75, True); boat(p, 130, 100, 0.9, -1)
        elif n == 1:                                    # the boats go out, each with a line back to the rock
            rock(p, 34, 108, 0.95, True)
            for x, y, k in ((82, 84, 0.95), (112, 62, 0.75), (138, 42, 0.55)):
                boat(p, x, y, k); p.line([(44, 78), (x - 12 * k, y + 2)], red, 1.4, 0.7)
        elif n == 2:                                    # the lamp is out; the rock stays under the stars
            tower(p, 52, 108, 0.9, False); rock(p, 100, 108, 1.0, True)
            for x, y in ((92, 30), (120, 44), (138, 22), (22, 34), (110, 18)):
                for q in np.arange(0, np.pi, np.pi / 3):
                    p.line([(x - np.cos(q) * 5, y - np.sin(q) * 5), (x + np.cos(q) * 5, y + np.sin(q) * 5)], ink, 1.5)
        else:                                           # shells and salt have grown on it, and its eyes are shut
            rock(p, 80, 108, 1.7, False)
            for x, y in ((56, 92), (102, 88), (70, 62), (92, 58), (80, 98)):
                p.line([(x + np.cos(q) * 4 * (1 - q / 14), y + np.sin(q) * 4 * (1 - q / 14)) for q in np.linspace(0, 11, 30)], ink, 1.3)
        p.done(B5 + "promise%d.png" % n)

    p = Pic(300, 336, 120, **v)                         # the keeper: a living rock of the sea
    out = [(14, 334), (8, 282), (26, 236), (22, 190), (48, 150), (52, 104), (84, 62), (112, 24), (150, 8), (186, 26), (212, 58), (240, 92), (246, 140), (272, 178), (270, 232), (292, 280), (288, 334)]
    m = p.shape(out, (0.085, 0.13, 0.155), side=40, rough=0.22, ink=2.2)
    for pts, k in (([(48, 150), (84, 62), (112, 24), (134, 60), (112, 116), (70, 168)], 1.7), ([(22, 190), (48, 150), (70, 168), (60, 232), (30, 262)], 1.45), ([(134, 60), (150, 8), (186, 26), (198, 78), (160, 96)], 1.35),
                   ([(60, 232), (112, 246), (128, 334), (40, 334), (30, 262)], 1.25), ([(176, 250), (230, 214), (262, 262), (250, 334), (170, 334)], 1.1)):
        p.shape(pts, c3((0.085, 0.13, 0.155), k), side=10, rim=1.0, ink=1.1, rough=0.2, inside=m)
    for _ in range(16):                                 # cracks
        q = p.rng.uniform([30, 60], [260, 310]); d = p.rng.uniform([-18, 10], [18, 34])
        p.line([q, q + d * 0.5 + p.rng.uniform(-6, 6, 2), q + d], p.ink, 1.2, 0.8, m)
    # one crooked cleft right across it, and nothing else that could be a face: its two lights move in there
    p.shape([(60, 146), (78, 118), (104, 122), (126, 98), (152, 112), (178, 94), (206, 106), (230, 92), (222, 124), (196, 138), (172, 130), (150, 150), (122, 138), (98, 154)], (0.012, 0.025, 0.035), rim=0, rough=0, ink=1.8)
    p.shape([(52, 138), (76, 106), (102, 110), (124, 84), (152, 98), (180, 80), (208, 92), (238, 74), (232, 90), (206, 106), (178, 94), (152, 112), (126, 98), (104, 122), (78, 118), (60, 146)], c3((0.085, 0.13, 0.155), 1.8), side=0, rim=1.3, inside=m)
    for x, y, n in ((92, 60, 9), (150, 14, 12), (208, 62, 8), (34, 234, 9), (250, 182, 8), (66, 300, 12), (232, 290, 12), (120, 250, 7)):       # salt
        for _ in range(n):
            q = np.array([x, y]) + p.rng.normal(0, 9, 2); a = p.rng.uniform(1.4, 3.8)
            p.lay(p.mask([(q[0] + np.cos(t) * a, q[1] + np.sin(t) * a) for t in np.linspace(0, 6.3, 7)]) * m, (0.74, 0.84, 0.84), 0.85)
        for _ in range(3):
            q = np.array([x, y]) + p.rng.uniform(-9, 9, 2)
            p.line([q, q + (p.rng.uniform(-2, 2), p.rng.uniform(12, 34))], (0.74, 0.84, 0.84), 1.3, 0.5, m)
    for x, y, a, col in ((62, 206, 13, (0.72, 0.5, 0.38)), (236, 236, 15, (0.62, 0.46, 0.44)), (98, 288, 11, (0.74, 0.62, 0.48)), (200, 300, 13, (0.7, 0.48, 0.36)), (214, 88, 9, (0.74, 0.62, 0.48))):       # shells
        fan = [(x + np.cos(q) * a, y + np.sin(q) * a) for q in np.linspace(np.pi, 2 * np.pi, 13)]
        p.shape(fan + [(x + a * 0.3, y + a * 0.6), (x - a * 0.3, y + a * 0.6)], col, side=3, rough=0.06)
        for q in np.linspace(np.pi * 1.12, np.pi * 1.88, 5):
            p.line([(x, y + a * 0.5), (x + np.cos(q) * a * 0.9, y + np.sin(q) * a * 0.9)], wide=0.9, alpha=0.8)
    for _ in range(60):                                 # barnacles
        x, y = p.rng.uniform([20, 210], [280, 330]); a = p.rng.uniform(2, 4.4)
        for r, col in ((1, (0.5, 0.58, 0.56)), (0.45, p.ink)):
            p.lay(p.mask([(x + np.cos(q) * a * r, y + np.sin(q) * a * r) for q in np.linspace(0, 6.3, 10)]) * m, col)
    for x, y in ((40, 318), (70, 326), (226, 322), (262, 316), (150, 328)):      # weed
        for j in range(3):
            p.line([(x + j * 5 + np.sin(t * 5 + j) * 4 * t, y - t * (30 + j * 9)) for t in np.linspace(0, 1, 9)], (0.16, 0.34, 0.27), 2.6, 0.95)
    p.done(B5 + "keeper.png")

    p = Pic(170, 300, 121, **v)                         # the great lamp: a bronze foot, and glass in rings
    p.shape([(30, 298), (48, 232), (122, 232), (140, 298)], c3(BRONZE, 0.8), side=26)
    p.box(18, 288, 134, 12, c3(BRONZE, 1.0), side=24)
    p.box(30, 222, 110, 13, c3(BRONZE, 1.25), side=22)
    t = np.linspace(0, 1, 15)
    p.shape([(85 - 38 - 26 * np.sin(np.pi * a), 222 - 172 * a) for a in t] + [(85 + 38 + 26 * np.sin(np.pi * a), 222 - 172 * a) for a in t[::-1]], (0.2, 0.33, 0.36), side=18, rough=0.05)
    for a in t[1:-1]:                                   # each ring a prism
        w = 38 + 26 * np.sin(np.pi * a); y = 222 - 172 * a
        p.line([(85 - w, y), (85, y + 5 * (0.5 - a) * 2), (85 + w, y)], (0.5, 0.68, 0.68), 1.8, 0.8)
        p.line([(85 - w, y + 2.4), (85, y + 2.4 + 5 * (0.5 - a) * 2), (85 + w, y + 2.4)], wide=1.0, alpha=0.8)
    for k in (-1, -0.4, 0.4, 1):
        p.line([(85 + k * (38 + 26 * np.sin(np.pi * a)), 222 - 172 * a) for a in t], c3(BRONZE, 1.1), 3.4)
    p.box(40, 38, 90, 13, c3(BRONZE, 1.25), side=20)
    p.shape([(46, 38), (62, 18), (108, 18), (124, 38)], BRONZE, side=18)
    p.shape([(76, 18), (85, 2), (94, 18)], c3(BRONZE, 1.2), side=6)
    p.done(B5 + "lamp.png")

    p = Pic(52, 46, 122, **v)                           # the scrap of ink
    p.shape([(5, 9), (18, 4), (31, 8), (47, 5), (44, 20), (48, 34), (36, 41), (24, 37), (9, 42), (3, 26)], (0.9, 0.82, 0.66), side=4, rough=0.06)
    for y in (15, 22, 29):
        p.line([(x, y + np.sin(x * 0.9 + y) * 1.6) for x in np.arange(12, 40, 2)], ink, 1.7, 0.9)
    p.done(B5 + "scrap.png")


# --- book 6: halls of black glass -----------------------------------------------------------------------

B6 = "worlds/books/black_mirrors/art/"
JET = (0.115, 0.105, 0.145)
SILVER = (0.72, 0.76, 0.84)
ROSE = (0.9, 0.36, 0.44)


def black_mirrors():
    v = {"rim": (0.86, 0.88, 0.96), "ink": (0.02, 0.017, 0.03)}

    def sheen(p, m, n, k=0.5):                          # light lying across polished glass, in slanting bands
        H, W = p.a.shape
        for _ in range(n):
            x, w = p.rng.uniform(0, W / S), p.rng.uniform(5, 20)
            p.lay(p.mask([(x, 0), (x + w, 0), (x + w - H / S * 0.45, H / S), (x - H / S * 0.45, H / S)]) * m, (0.3, 0.29, 0.38), k * p.rng.uniform(0.25, 0.7))

    def vein(p, m, n, col=SILVER):
        for _ in range(n):
            q = p.rng.uniform([10, 10], [p.w - 10, p.h - 10])
            pts = [q]
            d = p.rng.uniform(0, 6.3)
            for _ in range(5):
                d += p.rng.uniform(-0.7, 0.7)
                pts.append(pts[-1] + np.array([np.cos(d), np.sin(d)]) * p.rng.uniform(5, 13))
            p.line(np.clip(pts, 3, [p.w - 3, p.h - 3]), col, 0.8, 0.5, m)

    def pane(p):                                        # the ground: big panes of black glass set in silver
        one = np.ones(p.a.shape, np.float32)
        p.lay(one, JET)
        for y in (0, 128):
            for x in (0, 128):
                x0 = x + (64 if y else 0)
                for off in (0, -256):
                    k = p.rng.uniform(0.72, 1.1)
                    m = p.mask([(x0 + off + 2, y + 2), (x0 + off + 126, y + 2), (x0 + off + 126, y + 126), (x0 + off + 2, y + 126)])
                    p.lay(m, c3(JET, k))
                    p.lay(p.mask([(x0 + off + 14, y + 2), (x0 + off + 46, y + 2), (x0 + off + 4, y + 92), (x0 + off + 2, y + 40)]) * m, (0.25, 0.235, 0.32), 0.55)
                    p.lay(m * (1 - moved(m, 1.2, 1.2)), SILVER, 0.55)
        vein(p, one, 9)
    tile(256, 256, B6 + "pane.png", pane, 201)

    def slab(p):                                        # its walls: narrow upright strips
        one = np.ones(p.a.shape, np.float32)
        for k in range(8):
            m = p.mask([(k * 32 + 1, 0), (k * 32 + 31, 0), (k * 32 + 31, 256), (k * 32 + 1, 256)])
            p.lay(m, c3(JET, 1.5 + 0.35 * np.sin(k * 2.1)))
            p.lay(m * (1 - moved(m, 1.4, 0)), SILVER, 0.6)
            p.lay(p.mask([(k * 32 + 9, 0), (k * 32 + 15, 0), (k * 32 + 15, 256), (k * 32 + 9, 256)]), (0.36, 0.34, 0.45), 0.45)
        vein(p, one, 7)
    tile(256, 256, B6 + "slab.png", slab, 202)

    def back(p):                                        # the wall far behind: dark, quilted with thin silver
        p.lay(np.ones(p.a.shape, np.float32), (0.05, 0.045, 0.068))
        for y in range(-1, 3):
            for x in range(-1, 3):
                cx, cy = x * 128 + 64, y * 128 + 64
                m = p.mask([(cx, cy - 62), (cx + 62, cy), (cx, cy + 62), (cx - 62, cy)])
                p.lay(m, (0.066, 0.06, 0.09))
                p.lay(p.mask([(cx, cy - 62), (cx, cy + 62), (cx - 62, cy)]), (0.082, 0.075, 0.11))
        for x in range(-128, 385, 128):
            p.line([(x, 0), (x + 256, 256)], SILVER, 0.7, 0.22)
            p.line([(x, 256), (x + 256, 0)], SILVER, 0.7, 0.22)
    tile(256, 256, B6 + "back.png", back, 203)
    curb(B6 + "ground.png", c3(JET, 2.4), 64, 204)

    for n, (w, h, head) in enumerate(((120, 360, 0.5), (96, 300, 1.1), (140, 330, 0.3))):      # the great mirrors along the walls: no two alike
        p = Pic(w + 24, h + 80, 205 + n, **v)
        x, y = (w + 24) / 2, h + 72
        m = p.arch(x, y, w - 16, h - 16, (0.035, 0.03, 0.05), frame=c3(SILVER, 0.55), thick=8, point=head)
        sheen(p, m, 6)
        vein(p, m, 3)
        q = p.rng.uniform([x - 20, y - h * 0.6], [x + 20, y - h * 0.35])      # where it was struck
        for a in np.linspace(0, 6.28, 9)[:-1]:
            d = np.array([np.cos(a + n), np.sin(a + n)])
            p.line([q + d * 3, q + d * p.rng.uniform(22, 60) + p.rng.uniform(-5, 5, 2)], SILVER, 0.9, 0.7, m)
        p.done(B6 + "tall%d.png" % n)

    def leaf(p, x, y, k, way):                          # a thorn of silver on a frame
        p.shape([(x, y), (x + way * 11 * k, y - 7 * k), (x + way * 5 * k, y + 8 * k)], c3(SILVER, 0.75), rough=0.05, rim=0.8, ink=1.0)

    for name, glass, col in (("mirror", (0.05, 0.035, 0.06), SILVER), ("blank", (0.012, 0.01, 0.018), (0.4, 0.34, 0.36))):      # the mirrors he carries, seen a little from the side; they look right
        p = Pic(78, 150, 210, **v)
        p.shape([(39 + np.cos(a) * 25, 74 + np.sin(a) * 70) for a in np.linspace(0, 6.28, 41)], c3(col, 0.72), side=9, rough=0.08)
        m = p.shape([(42 + np.cos(a) * 17, 74 + np.sin(a) * 60) for a in np.linspace(0, 6.28, 41)], glass, rim=0, rough=0.03)
        if name == "mirror":
            p.lay(p.mask([(36, 10), (48, 10), (30, 130), (20, 130)]) * m, (0.62, 0.3, 0.4), 0.55)
            p.lay(p.mask([(53, 10), (57, 10), (39, 130), (35, 130)]) * m, (0.95, 0.7, 0.76), 0.6)
        else:
            for a in np.linspace(0, 6.28, 14)[:-1]:     # nothing in it: its own light goes inward
                p.line([(42 + np.cos(a) * 14, 74 + np.sin(a) * 52), (42 + np.cos(a) * 8, 74 + np.sin(a) * 32)], (0.2, 0.17, 0.22), 1.0, 0.8, m)
        for x, y, k, w in ((16, 40, 1, -1), (14, 74, 1.2, -1), (16, 108, 1, -1), (63, 40, 0.7, 1), (63, 108, 0.7, 1)):
            leaf(p, x, y, k, w)
        p.shape([(30, 8), (39, 0), (48, 8), (39, 14)], c3(col, 1.05), side=4, rough=0.05)
        p.done(B6 + name + ".png")

    p = Pic(74, 34, 212, **v)                           # what one stands in
    p.shape([(6, 33), (12, 20), (62, 20), (68, 33)], c3(SILVER, 0.5), side=12)
    p.box(14, 12, 46, 8, c3(SILVER, 0.75), side=10, rough=0.06)
    for x in (16, 52):
        p.shape([(x, 12), (x + 2, 1), (x + 6, 12)], c3(SILVER, 0.9), rough=0.05, ink=1.1)
    p.done(B6 + "stand.png")

    p = Pic(74, 34, 213, **v)                           # and what one lies on
    for x in (10, 32, 54):
        p.shape([(x, 33), (x + 3, 14), (x + 7, 14), (x + 10, 33)], c3(SILVER, 0.55), side=3)
    p.box(3, 8, 68, 7, c3(SILVER, 0.8), side=14, rough=0.06)
    p.done(B6 + "rest.png")

    def hall_glass(name, seed, paint, w=170, h=290):    # a great mirror with something in it
        p = Pic(w, h, seed, **v)
        m = p.arch(w / 2, h - 6, w - 34, h - 78, (0.05, 0.04, 0.065), frame=c3(SILVER, 0.8), thick=11, point=0.5)
        paint(p, m)
        p.box(8, h - 10, w - 16, 10, c3(SILVER, 0.6), side=14)
        p.done(B6 + name + ".png")

    def road(p, m):                                     # another way up to the library's door, and one cloak on it
        p.lay(p.mask([(0, 0), (170, 0), (170, 190), (0, 190)]) * m, (0.2, 0.09, 0.14))
        for k, y in enumerate((206, 186, 170, 158, 149)):
            x, w = 118 - k * 17, 66 - k * 9
            p.shape([(x - w / 2, y), (x + w / 2, y), (x + w / 2 - 5, y + 9), (x - w / 2 + 5, y + 9)], c3(ROSE, 0.75 - k * 0.06), rough=0.05, ink=1.0, inside=m)
        p.arch(48, 148, 26, 44, (0.98, 0.72, 0.62), frame=c3(ROSE, 0.7), thick=4, point=0.6)
        p.shape([(126, 206), (131, 176), (140, 164), (149, 176), (155, 206)], (0.03, 0.02, 0.04), rough=0, inside=m)
        for y in (226, 244, 262):
            p.line([(20, y), (150, y)], (0.36, 0.2, 0.28), 1.2, 0.5, m)

    def torn(p, m):                                     # a page, and what tears it: long fingers of ink, no hand of flesh
        for off, a in ((-15, -0.12), (17, 0.16)):
            j = [(0, -58), (5, -36), (-4, -14), (6, 8), (-3, 32), (3, 56)]
            side = -1 if off < 0 else 1
            q = [(85 + off + x, 170 + y) for x, y in j] + [(85 + off + side * 32, 170 + 52), (85 + off + side * 32 + side * 6, 170 - 54)]
            p.shape(q, (0.86, 0.76, 0.72), side=4, rough=0.06, inside=m)
            for y in range(-40, 48, 13):
                p.line([(85 + off + side * 9, 170 + y), (85 + off + side * 27, 170 + y)], (0.3, 0.14, 0.18), 1.6, 0.8, m)
        for k in range(5):
            x = 116 + k * 7
            p.shape([(x + 26, 60), (x + 34, 66), (x + 4 - k, 118 + k * 9), (x - 9, 134 + k * 11), (x - 1, 112 + k * 8)], (0.035, 0.02, 0.045), rough=0, rim=0.8, inside=m)

    hall_glass("road", 220, road)
    hall_glass("page", 221, torn)
    hall_glass("nothing", 222, lambda p, m: p.lay(m, (0.004, 0.003, 0.006)))

    p = Pic(236, 330, 223, **v)                         # the frame that waits for its picture
    p.box(8, 12, 220, 306, c3(SILVER, 0.7), side=16)
    p.box(24, 28, 188, 274, (0.012, 0.01, 0.018), rim=0, rough=0)
    for x in (30, 118, 206):
        for y in (0, 316):
            p.shape([(x - 14, y + 7), (x, y - 2 if y else 0), (x + 14, y + 7), (x, y + 14)], c3(SILVER, 1.0), side=5, rough=0.05)
    p.done(B6 + "frame.png")

    p = Pic(188, 274, 224, **v)                         # the picture: the three mirrors' sights grown into one
    m = p.box(1, 1, 186, 272, (0.13, 0.07, 0.11), rim=0, rough=0.05)
    for k in range(7):                                  # shelves going up into the dark
        y = 40 + k * 26
        for x0, x1 in ((4, 62 - k * 3), (126 + k * 3, 184)):
            p.box(x0, y, x1 - x0, 4, c3(ROSE, 0.4), rough=0.05, ink=0.9)
            for x in np.arange(x0 + 2, x1 - 6, 7):
                hh = p.rng.uniform(10, 19)
                p.box(x, y - hh, 5.4, hh, c3(ROSE if p.rng.uniform() < 0.4 else SILVER, p.rng.uniform(0.25, 0.6)), rough=0.05, ink=0.7, rim=0.6)
    p.arch(94, 214, 44, 110, (0.98, 0.76, 0.66), frame=c3(SILVER, 0.6), thick=6, point=0.7)
    for a in np.linspace(-0.5, 0.5, 5):
        p.lay(p.mask([(94, 170), (94 + np.sin(a) * 160 - 6, 170 + np.cos(a) * 160), (94 + np.sin(a) * 160 + 6, 170 + np.cos(a) * 160)]) * m, (0.98, 0.7, 0.6), 0.22)
    p.shape([(80, 236), (85, 204), (94, 190), (103, 204), (109, 236)], (0.03, 0.02, 0.04), rough=0)
    for q in ([(94, 2), (90, 60), (101, 120), (93, 190), (96, 272)], [(2, 137), (60, 141), (120, 132), (186, 138)]):
        p.line(q, SILVER, 1.6, 0.9)                     # where its pieces meet
    p.done(B6 + "picture.png")
    t = np.linspace(0, 1, 70)                           # the same with one thread through every part of it, to put it together by
    thread = [(94 + (18 + 74 * a) * np.cos(a * 11.2 - 1.2) * 0.98, 137 + (22 + 106 * a) * np.sin(a * 11.2 - 1.2)) for a in t]
    p.line(thread, p.ink, 7.5)
    p.line(thread, (0.97, 0.78, 0.46), 4.2)
    for k, r in ((0, 8), (-1, 5)):
        x, y = thread[k]
        p.shape([(x + np.cos(q) * r, y + np.sin(q) * r) for q in np.linspace(0, 6.3, 13)], (0.97, 0.78, 0.46), side=3, rough=0.05)
    p.done(B6 + "threaded.png")

    p = Pic(188, 274, 225, **v)                         # and its back: old boards, a name signed there and rubbed out
    m = p.box(1, 1, 186, 272, (0.3, 0.2, 0.2), rim=0, rough=0.12)
    for x in (47, 94, 141):
        p.line([(x, 1), (x + 1, 272)], wide=1.8)
    t = np.linspace(0, 1, 90)
    for x0, x1, y, amp in ((34, 150, 128, 12), (60, 138, 158, 7)):
        p.line([(x0 + (x1 - x0) * a + 7 * np.sin(a * 34), y + amp * np.sin(a * 41) * (0.5 + 0.5 * np.sin(a * 9))) for a in t], (0.92, 0.72, 0.62), 2.2, 0.9, m)
    for k in range(9):                                  # the rubbing
        y = 108 + k * 8
        p.line([(26 + p.rng.uniform(0, 30), y + 7), (166 - p.rng.uniform(0, 20), y - 6)], (0.3, 0.2, 0.2), 6.0, 0.62, m)
    p.done(B6 + "back_name.png")

    for n, pts in enumerate(([(20, 2), (38, 22), (30, 52), (8, 40), (4, 16)], [(8, 4), (36, 10), (40, 34), (20, 54), (4, 30)], [(22, 2), (42, 28), (26, 54), (6, 44), (12, 20)], [(6, 10), (30, 2), (40, 24), (32, 50), (10, 46)])):
        p = Pic(46, 58, 214 + n, **v)                   # shards
        m = p.shape(pts, (0.13, 0.1, 0.16), side=6, rough=0.05)
        c = np.mean(pts, 0)
        p.shape([pts[0], pts[1], c], (0.5, 0.42, 0.55), rough=0.04, ink=0.8, inside=m)
        p.shape([pts[3], pts[4], c], (0.62, 0.3, 0.4), rough=0.04, ink=0.8, inside=m)
        p.done(B6 + "shard%d.png" % n)


# --- book 7: the field of wiped tablets ---------------------------------------------------------------

B7 = "worlds/books/lost_names/art/"
BONE = (0.80, 0.70, 0.60)
ROSE = (0.62, 0.38, 0.36)
CHALK = (0.95, 0.91, 0.85)
DUSKY = (0.36, 0.25, 0.27)


def ring(x, y, r, n=25, ry=None, a0=0.0, a1=6.2832):
    return [(x + np.cos(a) * r, y + np.sin(a) * (ry or r)) for a in np.linspace(a0, a1, n)]


def tablet(p, x, y, w, h, col, wiped=0.6, lean=0.0, **k):
    """A standing tablet, its foot at y, its writing rubbed away."""
    top = [(x + np.cos(a) * w / 2 + lean * h, y - h + w * 0.32 + np.sin(a) * w * 0.32) for a in np.linspace(np.pi, 2 * np.pi, 13)]
    m = p.shape(top + [(x + w / 2, y), (x - w / 2, y)], col, **({"side": w * 0.13} | k))
    for i in range(int((h - w * 0.5) / 9)):
        yy = y - h + w * 0.5 + i * 9
        a, b = x - w * 0.32 + lean * h, x + w * p.rng.uniform(0.05, 0.3) + lean * h
        n = np.linspace(a, b, 14)
        p.line([(q, yy + np.sin(q * 1.9 + i) * 1.4) for q in n], c3(col, 0.6), 1.3, p.rng.uniform(0.25, 0.8), m)
        if p.rng.random() < wiped:
            c = p.rng.uniform(a, b)
            p.line([(c - w * 0.2, yy + 3), (c + w * 0.22, yy - 3)], c3(col, 1.18), 6.0, 0.75, m)
    return m


def thing(p, n):
    """What an owner keeps by him, on a square of 48."""
    B, D, L = (0.90, 0.68, 0.38), (0.45, 0.28, 0.24), (0.97, 0.86, 0.66)
    if n == 0:                                                          # a key
        p.shape(ring(16, 15, 9.5), B)
        p.shape(ring(16, 15, 4.2), D, rim=0)
        p.beam((22, 21), (41, 40), 5, B)
        p.beam((33, 37), (39, 31), 4, B)
        p.beam((38, 42), (43, 37), 4, B)
    elif n == 1:                                                        # a bell
        p.shape(ring(24, 40, 4), D)
        p.shape([(10, 37), (14, 30), (15, 18), (20, 10), (28, 10), (33, 18), (34, 30), (38, 37)], B, side=5)
        p.box(8, 35, 32, 4.5, B, rim=1.0)
        p.shape(ring(24, 7, 3.5), B)
    elif n == 2:                                                        # a cup
        p.shape(ring(36, 21, 8), B)
        p.shape(ring(36, 21, 4), D, rim=0)
        p.shape([(9, 11), (36, 11), (34, 28), (28, 35), (17, 35), (11, 28)], L, side=5)
        p.box(12, 36, 21, 5, B)
    elif n == 3:                                                        # a star of tin
        p.shape([(24 + np.cos(a) * (20 if k % 2 == 0 else 8), 25 + np.sin(a) * (20 if k % 2 == 0 else 8)) for k, a in enumerate(np.linspace(-np.pi / 2, 1.5 * np.pi, 11)[:-1])], B, side=3)
    elif n == 4:                                                        # an hourglass
        p.shape([(12, 9), (36, 9), (26, 24), (36, 40), (12, 40), (22, 24)], L, side=4)
        p.shape([(15, 38), (33, 38), (24, 28)], B, rim=0, ink=0.8)
        p.box(8, 4, 32, 5, D)
        p.box(8, 39, 32, 5, D)
    elif n == 5:                                                        # a ladder
        for y in (13, 23, 33):
            p.beam((14, y), (34, y), 4, L)
        p.beam((14, 4), (12, 44), 5, B)
        p.beam((34, 4), (36, 44), 5, B)
    elif n == 6:                                                        # an umbrella
        p.beam((24, 18), (24, 40), 3.5, D)
        p.line(ring(28.5, 39, 4.5, a0=0.0, a1=np.pi), D, 3.4)
        p.shape(ring(24, 24, 20, ry=18, a0=np.pi, a1=2 * np.pi) + [(37, 20), (30.5, 24.5), (24, 20), (17.5, 24.5), (11, 20)], B, side=6)
    else:                                                               # a sail boat
        p.beam((24, 4), (24, 34), 3, D)
        p.shape([(26, 6), (41, 29), (26, 29)], L, side=3)
        p.shape([(22, 11), (22, 29), (10, 29)], L)
        p.shape([(5, 32), (43, 32), (35, 43), (13, 43)], B, under=3)


def lost_names():
    def earth(p):                                                       # tablets laid flat, one on another, all the way down
        p.lay(np.ones(p.a.shape, np.float32), c3(DUSKY, 0.5))
        for k in range(8):
            y = k * 32
            for x in range(-1, 3):
                x0 = x * 96 + (k % 3) * 31 + p.rng.uniform(-6, 6)
                tone = c3(DUSKY, p.rng.uniform(0.72, 1.05))
                for off in (-256, 0, 256):
                    m = p.mask([(x0 + off, y + 3), (x0 + off + 88, y + 2), (x0 + off + 90, y + 28), (x0 + off + 2, y + 30)])
                    p.lay(m, tone)
                    p.lay(m * (1 - moved(m, 1.0, 1.4)), c3(tone, 1.5))
                    for i in range(6):
                        p.line([(x0 + off + 12 + i * 11, y + 11), (x0 + off + 12 + i * 11 + 5, y + 21)], c3(tone, 0.68), 1.2, 0.5, m)
    tile(256, 256, B7 + "earth.png", earth, 301)

    def slab(p):                                                        # the great shelves: pigeonholes for names, most of them empty
        p.lay(np.ones(p.a.shape, np.float32), c3(DUSKY, 0.62))
        for y in range(4):
            for x in range(4):
                a, b = x * 64, y * 64
                m = p.box(a + 6, b + 6, 52, 52, c3(DUSKY, 0.26), rim=0, ink=1.2, rough=0.08)
                p.lay(m * (1 - moved(m, 5, 7)), c3(DUSKY, 0.12))
                if p.rng.random() < 0.4:
                    tablet(p, a + 32 + p.rng.uniform(-6, 6), b + 57, 24, p.rng.uniform(28, 40), c3(BONE, p.rng.uniform(0.34, 0.5)), 1.0, rim=0.7, ink=1.0)
                p.lay(p.mask([(a + 2, b + 59), (a + 62, b + 59), (a + 62, b + 63), (a + 2, b + 63)]), c3(DUSKY, 0.95))
    tile(256, 256, B7 + "slab.png", slab, 302)
    curb(B7 + "ground.png", c3(BONE, 0.72), 54, 303)

    def far(put, fill, rng, W, H):                                      # shelves as tall as cliffs, tablets standing out of the mist
        for n, (y, tone, high) in enumerate(((0.86, 0.62, 0.5), (0.96, 0.40, 0.36))):
            x = -0.05
            while x < 1.05:
                w = rng.uniform(0.05, 0.11)
                h = high * rng.uniform(0.45, 1.0)
                col = np.array((0.80, 0.52, 0.47)) * tone
                a = np.linspace(np.pi, 2 * np.pi, 13)
                top = [((x + w / 2 + np.cos(q) * w / 2) * W, (y - h) * H + np.sin(q) * w * W * 0.3) for q in a]
                put(fill(top + [((x + w) * W, H * 1.1), (x * W, H * 1.1)]), col)
                for r in range(int(h * 12)):
                    for c in range(3):
                        cx, cy = x + w * (0.18 + 0.27 * c), y - h + 0.05 + r * 0.075
                        if cy > 1.0:
                            continue
                        put(fill([(cx * W, cy * H), ((cx + w * 0.17) * W, cy * H), ((cx + w * 0.17) * W, (cy + 0.045) * H), (cx * W, (cy + 0.045) * H)]), col * (0.72 if rng.random() < 0.75 else 1.25))
                x += w * rng.uniform(1.05, 2.0)
    sky(B7 + "sky.png", [(0.24, 0.15, 0.2), (0.52, 0.3, 0.3), (0.84, 0.56, 0.44)], (1430, 470, 120), (1.0, 0.86, 0.7), (0.7, 0.42, 0.38), (0.98, 0.78, 0.6), 304, far)

    for n in range(8):
        p = Pic(48, 48, 310 + n)
        thing(p, n)
        p.done(B7 + "thing%d.png" % n)

    # an owner: a knot of paper strips round a hollow, taller than he is, no face of a man or a beast: two slits, shut or lit
    for name, lit in (("asleep", False), ("awake", True)):
        p = Pic(120, 160, 330)
        for k, (x, y, r, ry) in enumerate(((60, 96, 40, 52), (60, 88, 33, 45))):
            p.shape(ring(x, y, r, ry=ry), c3(ROSE, (0.72, 0.95)[k] if lit else (0.55, 0.7)[k]), side=12, rough=0.1)
        for k in range(9):                                              # the strips, wound about it
            y = 50 + k * 10.5
            w = 40 * np.sqrt(max(0.05, 1 - ((y - 96) / 54) ** 2))
            pts = [(60 + np.cos(a) * w, y + np.sin(a) * 6 + (a - 1.5) * (3 if k % 2 else -3)) for a in np.linspace(0.05, 3.09, 15)]
            p.line(pts, INK, 6.4)
            p.line(pts, c3(BONE, (1.08 if k % 2 else 0.92) if lit else (0.66 if k % 2 else 0.56)), 4.2)
        for a, r in ((-2.2, 38), (-1.75, 50), (-1.25, 46), (-0.85, 34)):          # ends of them come loose at the top
            q = np.linspace(0, 1, 10)
            pts = [(60 + np.cos(a) * r * t + np.sin(t * 5 + r) * 5, 52 + np.sin(a) * r * t) for t in q]
            p.line(pts, INK, 6.0)
            p.line(pts, c3(BONE, 1.0 if lit else 0.6), 3.8)
        p.shape(ring(60, 84, 20, ry=15), (0.09, 0.05, 0.07), rim=0, ink=2.0)
        for x, tilt in ((52, 1.5), (68, -1.5)):
            if lit:
                p.shape([(x - 4, 80 + tilt), (x + 4, 80 - tilt), (x + 3, 90 - tilt), (x - 3, 90 + tilt)], (1.0, 0.84, 0.5), rim=0, ink=0, rough=0)
            else:
                p.line([(x - 4, 86 + tilt * 0.5), (x + 4, 86 - tilt * 0.5)], c3(BONE, 0.7), 1.6)
        p.done(B7 + "%s.png" % name)

    p = Pic(88, 150, 332)                                               # the niche it keeps
    m = p.arch(44, 146, 66, 134, c3(DUSKY, 0.3), frame=c3(BONE, 0.62), thick=8, point=0.35)
    p.done(B7 + "niche.png")
    p = Pic(52, 62, 333)                                                # a name's tablet, bare: its sign is drawn on it in the game
    tablet(p, 26, 58, 42, 54, BONE, 0.0, side=5)
    m = p.mask(ring(26, 34, 17, ry=19))
    p.lay(m, c3(BONE, 1.08))
    p.done(B7 + "tablet.png")
    for n, (w, h, lean) in enumerate(((70, 150, 0.03), (96, 210, -0.02), (54, 110, 0.06), (120, 260, 0.0))):      # those standing in the field
        p = Pic(w + 40, h + 20, 334 + n)
        tablet(p, w / 2 + 18, h + 14, w, h, c3(ROSE, 0.86), 0.9, lean, side=w * 0.16)
        p.done(B7 + "stone%d.png" % n)

    p = Pic(200, 250, 340)                                              # the page at the end: many names, each with its sign, none of them to be read
    m = p.shape([(6, 10), (190, 4), (196, 240), (150, 246), (12, 243)], CHALK, side=8, rough=0.05)
    for r in range(9):
        for c in range(3):
            x, y = 22 + c * 58, 30 + r * 23
            q = np.linspace(0, 1, 16)
            p.line([(x + t * p.rng.uniform(34, 44), y + np.sin(t * 17 + r * 2 + c) * 3.6) for t in q], (0.24, 0.16, 0.16), 1.7, 1.0 if (r * 3 + c) % 4 else 0.35, m)
    p.done(B7 + "page.png")


# --- book 8: the city asleep at noon ---------------------------------------------------------------------

B8 = "worlds/books/sleeping_city/art/"
LINEN = (0.93, 0.86, 0.74)
CLOTHS = [(0.86, 0.56, 0.42), (0.44, 0.62, 0.62), (0.80, 0.68, 0.46), (0.62, 0.50, 0.64)]


def drooped(x, y, w, h, sag=0.0, n=17):
    """A roof like a quilt thrown over: round at its top, hanging past the walls at both ends."""
    t = np.linspace(0, 1, n)
    top = [(x + (q - 0.5) * w * 1.16, y - h * np.sin(np.pi * q) ** 0.62 + sag * np.sin(q * 6.3)) for q in t]
    low = [(x + (0.5 - q) * w * 1.16, y + 9 + 6 * abs(np.sin(q * np.pi * 5))) for q in t]
    return top + low


def lid(p, x, y, r, open_=False):
    """A window like an eye: shut under its lid, or lit."""
    m = p.shape(ring(x, y, r, ry=r * 0.92), (1.0, 0.82, 0.46) if open_ else (0.30, 0.24, 0.30), rim=0, ink=2.0, rough=0.04)
    if open_:
        p.lay(m * p.mask(ring(x, y + r * 0.2, r * 0.5)), (1.0, 0.95, 0.74))
        p.line([(x, y - r), (x, y + r)], wide=1.6, inside=m)
    else:
        p.shape(ring(x, y, r, ry=r * 0.92), LINEN, rim=0, ink=0, rough=0.05, inside=p.mask([(x - r, y - r), (x + r, y - r), (x + r, y + r * 0.35), (x - r, y + r * 0.35)]))
        p.line([(x + np.cos(a) * r * 0.98, y + r * 0.3 + np.sin(a) * r * 0.24) for a in np.linspace(0, np.pi, 9)], wide=2.0)
        for a in (0.7, 1.57, 2.44):
            p.line([(x + np.cos(a) * r * 0.9, y + r * 0.52), (x + np.cos(a) * r * 1.15, y + r * 0.86)], wide=1.3)


def quilted(p, m, x, y, w, h, col, step=22):
    """Stitched squares over what `m` covers."""
    for i in range(-int(h / step) - 1, int(w / step) + 2):
        for way in (1, -1):
            a = x + i * step if way > 0 else x + w - i * step
            pts = [(a + way * t * h, y + t * h) for t in np.linspace(0, 1, 12)]
            p.line(pts, c3(col, 0.66), 1.2, 0.7, m)


def sleeping_city():
    def earth(p):                                                       # cushions packed one on another
        p.lay(np.ones(p.a.shape, np.float32), c3(LINEN, 0.24))
        for r in range(4):
            for c in range(-1, 4):
                x, y = c * 85.33 + (r % 2) * 42.7, r * 64
                col = c3(CLOTHS[(c % 3 + r * 2) % 4], 0.62)
                for off in (-256, 0, 256):
                    q = [(x + 42 + off + np.sign(np.cos(a)) * abs(np.cos(a)) ** 0.45 * 41, y + 32 + np.sign(np.sin(a)) * abs(np.sin(a)) ** 0.45 * 30) for a in np.linspace(0, 6.283, 33)]
                    m = p.mask(q)
                    p.lay(m, col)
                    p.lay(m * (1 - moved(m, 2, 2)), c3(col, 1.35))
                    p.lay(m * (1 - moved(m, -5, -6)), c3(col, 0.66))
                    p.line([(x + 42 + off - 16, y + 32), (x + 42 + off, y + 35), (x + 42 + off + 16, y + 32)], c3(col, 0.6), 1.6, 0.9, m)
                    p.line(ring(x + 42 + off, y + 32, 3), c3(col, 1.5), 2.2, 1, m)
    tile(256, 256, B8 + "earth.png", earth, 401)

    def slab(p):                                                        # inner walls: papered, with buttons of thread
        p.lay(np.ones(p.a.shape, np.float32), c3(LINEN, 0.42))
        for i in range(-4, 9):
            for way in (1, -1):
                p.line([(i * 64 + way * t * 256, t * 256) for t in np.linspace(0, 1, 9)], c3(LINEN, 0.32), 2.4)
                p.line([(i * 64 + way * t * 256 + 1.5, t * 256) for t in np.linspace(0, 1, 9)], c3(LINEN, 0.5), 1.0)
        for x in range(0, 257, 64):
            for y in range(0, 257, 64):
                p.line(ring(x, y, 3), (0.62, 0.46, 0.30), 3.0)
    tile(256, 256, B8 + "slab.png", slab, 402)
    curb(B8 + "ground.png", c3(LINEN, 0.92), 42, 403)

    def board(p):
        p.lay(np.ones(p.a.shape, np.float32), (0.60, 0.42, 0.30))
        for x in (0, 50, 100):
            p.line([(x, 0), (x, 16)], INK, 2.0)
        for y in (6, 11):
            p.line([(q, y + np.sin(q * 6.283 / 50) * 1.2) for q in np.linspace(0, 100, 40)], (0.44, 0.29, 0.22), 1.1)
        p.lay((np.mgrid[:p.a.shape[0], :p.a.shape[1]][0] / S > 13.4).astype(np.float32), INK)
    tile(100, 16, B8 + "board.png", board, 404)

    def far(put, fill, rng, W, H):
        for y, tone, high in ((0.84, 1.0, 0.34), (0.94, 0.84, 0.24)):
            x = -0.04
            while x < 1.04:
                w, h = rng.uniform(0.05, 0.10), high * rng.uniform(0.4, 1.0)
                col = np.array((0.62, 0.72, 0.72)) * tone
                put(fill([((x + w * 0.1) * W, (y - h) * H), ((x + w * 0.9) * W, (y - h) * H), ((x + w * 0.9) * W, H * 1.1), (x * W + w * 0.1 * W, H * 1.1)]), col)
                put(fill(drooped((x + w / 2) * W, (y - h) * H, w * W * 0.95, h * H * 0.3)), np.array((0.76, 0.70, 0.66)) * tone)
                for k in range(int(h * 14)):
                    cx, cy = (x + w * (0.34 if k % 2 else 0.64)) * W, (y - h + 0.06 + k * 0.05) * H
                    put(fill(ring(cx, cy, 10, ry=4)), col * 0.78)
                x += w * rng.uniform(0.9, 1.5)
    sky(B8 + "sky.png", [(0.40, 0.60, 0.68), (0.62, 0.76, 0.76), (0.96, 0.89, 0.72)], (1100, 210, 84), (1.0, 0.97, 0.84), (0.80, 0.84, 0.82), (1.0, 0.97, 0.88), 405, far)

    for n, (w, h, storeys_, lean) in enumerate(((150, 230, 2, 7), (190, 150, 1, -5), (120, 300, 3, -9), (170, 200, 2, 4))):    # the street's houses, leaning in their sleep
        p = Pic(w + 70, h + 90, 410 + n)
        x, foot = w / 2 + 35, h + 84
        wall = [(x - w / 2 + lean, foot - h), (x + w / 2 + lean, foot - h), (x + w / 2, foot), (x - w / 2, foot)]
        m = p.shape(wall, c3(LINEN, 0.95), side=w * 0.16, rough=0.08)
        p.bare(m, (0.66, 0.42, 0.34), 0.08, 420 + n)
        for r in range(storeys_):
            for c in range(2):
                q = lean * (1 - (r * 82 + 60) / h)
                lid(p, x + (c - 0.5) * w * 0.5 + q, foot - h + 52 + r * 82, 17)
        p.arch(x + (12 if n % 2 else -14), foot, 34, 58, (0.42, 0.28, 0.26), frame=c3(CLOTHS[n], 0.8), thick=5)
        roof = p.shape(drooped(x + lean, foot - h + 6, w, 62, sag=4), CLOTHS[n], under=0, side=w * 0.12, rough=0.08)
        quilted(p, roof, x - w * 0.6 + lean, foot - h - 62, w * 1.2, 84, CLOTHS[n])
        p.done(B8 + "house%d.png" % n)

    for name, up in (("asleep", False), ("awake", True)):               # the sign of one house: white, to be tinted in the game
        p = Pic(110, 104, 430)
        m = p.box(22, 40, 66, 60, LINEN, side=10, rough=0.05)
        lid(p, 40, 74, 12, up)
        lid(p, 70, 74, 12, up)
        p.shape(drooped(55, 44, 70, 34, sag=0 if up else 3), (0.96, 0.92, 0.86), side=9, rough=0.05)
        p.done(B8 + name + ".png")

    p = Pic(76, 96, 432)                                                # a bell hung on a crooked post
    p.beam((14, 94), (18, 10), 6, (0.52, 0.36, 0.28))
    p.beam((12, 14), (60, 10), 6, (0.52, 0.36, 0.28))
    p.line([(44, 12), (44, 26)], (0.3, 0.2, 0.2), 2.4)
    t = np.linspace(0, 1, 12)
    left = [(44 - 6 - 18 * q ** 2.2, 26 + 34 * q) for q in t]
    p.shape(left + [(88 - x, y) for x, y in reversed(left)], (0.90, 0.64, 0.26), side=9, rough=0.1)
    p.shape(ring(44, 64, 5), (0.62, 0.40, 0.2), rim=1, ink=1.4)
    p.done(B8 + "bell.png")

    p = Pic(84, 66, 433)                                                # the music box
    p.box(8, 30, 62, 32, (0.50, 0.36, 0.50), side=10)
    p.shape([(8, 30), (18, 8), (74, 8), (70, 30)], (0.64, 0.48, 0.62), side=6)
    for k in range(7):
        p.line([(20 + k * 7, 13), (18 + k * 7, 26)], GOLD, 2.0)
    p.line([(70, 46), (79, 46), (79, 36)], (0.86, 0.62, 0.3), 3.2)
    p.shape(ring(79, 34, 4), (0.86, 0.62, 0.3), rim=0)
    for k in range(3):
        p.line(ring(24 + k * 15, 46, 4), GOLD, 1.8)
    p.done(B8 + "musicbox.png")

    p = Pic(74, 96, 434)                                                # a window that opens on a moment
    p.arch(37, 84, 48, 72, (0.24, 0.30, 0.42), frame=(0.70, 0.50, 0.36), thick=7)
    p.box(6, 84, 62, 7, (0.80, 0.60, 0.42), rough=0.1)
    p.done(B8 + "window.png")
    for n in range(6):                                                  # and the moments: things only, nobody in them
        p = Pic(56, 64, 440 + n)
        p.shape(ring(28, 32, 25, ry=29), ((0.98, 0.84, 0.58), (0.66, 0.84, 0.84), (0.94, 0.70, 0.62), (0.80, 0.74, 0.90), (0.76, 0.86, 0.62), (0.98, 0.90, 0.72))[n], rim=0, ink=1.4, rough=0.06)
        B, R = (0.44, 0.26, 0.26), (0.82, 0.36, 0.3)
        if n == 0:                                                      # a table laid, its cup still warm
            p.beam((12, 44), (44, 44), 4, B)
            p.line([(18, 46), (16, 56)], B, 2.6)
            p.line([(38, 46), (40, 56)], B, 2.6)
            p.box(22, 32, 11, 10, R, rough=0)
            p.line([(27, 28), (25, 23), (29, 18), (27, 13)], (1, 1, 1), 2.0)
        elif n == 1:                                                    # a kite over a roof
            p.shape([(30, 10), (42, 22), (30, 38), (20, 22)], R, side=4)
            p.line([(30, 38), (26, 46), (32, 52), (27, 58)], B, 1.8)
        elif n == 2:                                                    # a swing at rest
            p.line([(18, 10), (18, 42)], B, 1.8)
            p.line([(38, 10), (38, 42)], B, 1.8)
            p.beam((13, 43), (43, 43), 5, (0.6, 0.4, 0.3))
        elif n == 3:                                                    # washing on a line
            p.line([(6, 20), (28, 25), (50, 20)], B, 1.6)
            for x, c in ((13, (1, 0.96, 0.88)), (25, R), (37, (0.4, 0.58, 0.62))):
                p.box(x, 24, 9, 18, c, rough=0, side=2)
        elif n == 4:                                                    # a paper boat in a gutter
            p.shape([(12, 38), (44, 38), (37, 48), (19, 48)], (1, 0.97, 0.9), side=4)
            p.shape([(28, 18), (39, 37), (17, 37)], (1, 0.97, 0.9), side=5)
            p.line([(8, 53), (20, 50), (32, 53), (46, 50)], (0.3, 0.5, 0.6), 2.2)
        else:                                                           # a door left open, light on the step
            p.box(20, 14, 18, 38, (0.36, 0.24, 0.28), rough=0)
            p.shape([(20, 14), (12, 18), (12, 56), (20, 52)], R)
            p.shape([(20, 52), (38, 52), (46, 60), (14, 60)], (1, 0.96, 0.7), rim=0, ink=0)
        p.done(B8 + "moment%d.png" % n)

    p = Pic(250, 330, 450)                                              # the city's gate
    m = p.box(16, 90, 218, 236, c3(LINEN, 0.8), rim=2)
    p.blocks(m, c3(LINEN, 0.8), 34, 19)
    p.arch(125, 326, 118, 200, (0.34, 0.24, 0.26), frame=(0.72, 0.50, 0.38), thick=12)
    for k in range(5):
        p.line([(76 + k * 24, 150), (76 + k * 24, 326)], (0.22, 0.15, 0.18), 2.6)
    roof = p.shape(drooped(125, 96, 214, 76, sag=5), CLOTHS[0], side=24)
    quilted(p, roof, -6, 16, 262, 98, CLOTHS[0], 26)
    lid(p, 125, 66, 19)
    p.done(B8 + "gate.png")
    p = Pic(110, 130, 451)                                              # the proof: worlds drawn as rings, a line ruled round each
    m = p.shape([(6, 8), (102, 4), (105, 124), (9, 126)], (0.96, 0.92, 0.84), side=5, rough=0.05)
    for k, (x, y) in enumerate(((32, 32), (78, 30), (55, 62), (30, 92), (80, 94))):
        p.line(ring(x, y, 10), (0.30, 0.22, 0.26), 2.0, 1, m)
        p.line([(x - 17, y - 16), (x + 17, y - 16), (x + 17, y + 16), (x - 17, y + 16), (x - 17, y - 16)], (0.72, 0.2, 0.18), 2.0, 1, m)
    p.done(B8 + "proof.png")


# --- book 9: the post office no messenger leaves -----------------------------------------------------------

B9 = "worlds/books/last_letter/art/"
VELLUM = (0.90, 0.78, 0.60)
POST = ((0.80, 0.46, 0.36), (0.90, 0.72, 0.48), (0.62, 0.50, 0.56), (0.86, 0.62, 0.52))
WAX = (0.72, 0.16, 0.16)


def seal(p, x, y, r, col=WAX):
    """Wax pressed on paper: an uneven ring, and a feather's stroke in its middle."""
    m = p.shape([(x + np.cos(a) * r * (1 + 0.09 * np.sin(a * 5 + x)), y + np.sin(a) * r * (1 + 0.09 * np.cos(a * 4 + y))) for a in np.linspace(0, 6.283, 40)], col, side=r * 0.35, rim=0.8, ink=1.2)
    p.line(ring(x, y, r * 0.66), c3(col, 0.62), max(1.0, r * 0.12), 1, m)
    p.line([(x - r * 0.3, y + r * 0.34), (x + r * 0.3, y - r * 0.36)], c3(col, 1.5), max(1.0, r * 0.14), 1, m)


def envelope(p, x, y, w, h, col, open_=0.0, flap=0.55, wax=True):
    """The back of an envelope; `open_` is how high its flap stands over it."""
    if open_:
        p.shape([(x, y), (x + w / 2, y - open_), (x + w, y)], c3(col, 0.86), side=w * 0.1, rough=0.06)
    m = p.box(x, y, w, h, col, side=w * 0.06, rough=0.08)
    mid = (x + w / 2, y + h * flap)
    for a in ((x, y + h), (x + w, y + h)):
        p.line([a, mid], c3(col, 0.55), 1.6, 0.9, m)
    if not open_:
        f = p.shape([(x, y), mid, (x + w, y)], c3(col, 1.08), under=0, rim=1.0, rough=0.06, inside=m)
        p.line([(x, y), mid, (x + w, y)], INK, 1.5, 0.9, m)
        if wax:
            seal(p, mid[0], mid[1] - 2, min(w, h) * 0.12)
    return m


def last_letter():
    def earth(p):                                                       # bundles of letters, edges out, each tied with string
        p.lay(np.ones(p.a.shape, np.float32), (0.20, 0.12, 0.12))
        rng = np.random.default_rng(5)
        for r in range(4):
            for c in range(-1, 4):
                x, y = c * 85.33 + (r % 2) * 42.7, r * 64
                col = c3(POST[(c % 3 + r * 2) % 4], 0.72)
                edges = [rng.uniform(0.86, 1.1) for _ in range(9)]
                for off in (-256, 0, 256):
                    m = p.mask([(x + off + 2, y + 2), (x + off + 83, y + 2), (x + off + 83, y + 62), (x + off + 2, y + 62)])
                    p.lay(m, col)
                    for k, e in enumerate(edges):
                        s = p.mask([(x + off + 2, y + 2 + k * 6.7), (x + off + 83, y + 2 + k * 6.7), (x + off + 83, y + 7.6 + k * 6.7), (x + off + 2, y + 7.6 + k * 6.7)])
                        p.lay(s, c3(col, e))
                        p.line([(x + off + 2, y + 2 + k * 6.7), (x + off + 83, y + 2 + k * 6.7)], c3(col, 0.55), 1.0, 0.9)
                    p.lay(m * (1 - moved(m, -5, -5)), c3(col, 0.6))
                    p.line([(x + off + 42, y + 2), (x + off + 42, y + 62)], (0.80, 0.60, 0.38), 3.0)
                    p.line([(x + off + 34, y + 24), (x + off + 42, y + 30), (x + off + 51, y + 23)], (0.80, 0.60, 0.38), 2.2)
    tile(256, 256, B9 + "earth.png", earth, 501)

    def slab(p):                                                        # a sorting rack, a letter leaning in some of its slots
        p.lay(np.ones(p.a.shape, np.float32), (0.34, 0.20, 0.19))
        rng = np.random.default_rng(8)
        for r in range(4):
            for c in range(4):
                x, y = c * 64, r * 64
                p.lay(p.mask([(x + 5, y + 5), (x + 59, y + 5), (x + 59, y + 59), (x + 5, y + 59)]), (0.17, 0.10, 0.12))
                if rng.random() < 0.6:
                    a = rng.uniform(-5, 5)
                    col = c3(POST[rng.integers(4)], 0.72)
                    m = p.mask([(x + 14 + a, y + 22), (x + 48 + a, y + 20), (x + 50, y + 59), (x + 14, y + 59)])
                    p.lay(m, col)
                    p.line([(x + 14 + a, y + 22), (x + 32 + a, y + 40), (x + 48 + a, y + 20)], c3(col, 0.6), 1.5, 1, m)
                p.line([(x + 5, y + 59), (x + 59, y + 59)], (0.56, 0.34, 0.26), 2.0)
    tile(256, 256, B9 + "slab.png", slab, 502)
    curb(B9 + "ground.png", (0.84, 0.62, 0.46), 52, 503)

    def board(p):                                                       # the airmail edge of a long envelope
        p.lay(np.ones(p.a.shape, np.float32), VELLUM)
        for k in range(-1, 11):
            for col, a in (((0.76, 0.28, 0.24), 0), ((0.26, 0.42, 0.52), 10)):
                x = k * 20 + a
                p.lay(p.mask([(x, 5), (x + 6, 5), (x + 1, 13), (x - 5, 13)]), col)
        p.lay((np.mgrid[:p.a.shape[0], :p.a.shape[1]][0] / S > 13.4).astype(np.float32), INK)
    tile(100, 16, B9 + "board.png", board, 504)

    def far(put, fill, rng, W, H):                                      # envelopes standing as hills and towers, and letters adrift over them
        for y, tone, high in ((0.84, 1.0, 0.30), (0.95, 0.80, 0.22)):
            x = -0.04
            while x < 1.04:
                w, h = rng.uniform(0.06, 0.13), high * rng.uniform(0.4, 1.0)
                col = np.array((0.74, 0.48, 0.46)) * tone
                put(fill([(x * W, (y - h) * H), ((x + w) * W, (y - h) * H), ((x + w) * W, H * 1.1), (x * W, H * 1.1)]), col)
                put(fill([(x * W, (y - h) * H), ((x + w / 2) * W, (y - h - w * 0.75) * H), ((x + w) * W, (y - h) * H)]), col * 0.9)
                put(fill([((x + w * 0.46) * W, (y - h + 0.045) * H), ((x + w * 0.54) * W, (y - h + 0.045) * H), ((x + w * 0.54) * W, (y - h + 0.045 + w * 0.13) * H), ((x + w * 0.46) * W, (y - h + 0.045 + w * 0.13) * H)]), (0.98, 0.80, 0.52))
                x += w * rng.uniform(0.95, 1.4)
        for k in range(16):
            x, y, r, a = rng.uniform(0, W), rng.uniform(0.12, 0.55) * H, rng.uniform(7, 16), rng.uniform(-0.6, 0.6)
            put(fill([(x + (u * np.cos(a) - v * np.sin(a)) * r, y + (u * np.sin(a) + v * np.cos(a)) * r) for u, v in ((-1.5, -1), (1.5, -1), (1.5, 1), (-1.5, 1))]), (0.99, 0.88, 0.70))
    sky(B9 + "sky.png", [(0.36, 0.24, 0.40), (0.72, 0.38, 0.40), (0.98, 0.70, 0.44)], (1450, 640, 96), (1.0, 0.86, 0.60), (0.66, 0.36, 0.42), (1.0, 0.72, 0.56), 505, far)

    for n, (w, h) in enumerate(((150, 210), (210, 130), (130, 270), (180, 180))):       # houses that are envelopes, their flaps for roofs
        top = w * (0.42 if n != 2 else 0.7)
        p = Pic(w + 40, h + top + 24, 510 + n)
        x, foot = 20, h + top + 18
        col = POST[n]
        envelope(p, x, foot - h, w, h, col, open_=top, flap=0.5 if h < 200 else 0.34)
        p.shape([(x - 7, foot - h + 4), (x + w / 2, foot - h - top - 6), (x + w + 7, foot - h + 4), (x + w / 2, foot - h - top + 14)], c3(col, 0.62), rough=0.08)
        for r in range(max(1, int(h // 95))):                            # stamps for windows, some lit
            for c in (0.24, 0.76):
                wx, wy = x + w * c, foot - h + 44 + r * 84
                lit = (r + n + (c > 0.5)) % 2
                p.box(wx - 15, wy - 18, 30, 36, (0.98, 0.93, 0.82), rough=0.04, ink=1.2)
                for k in range(5):
                    for q in (-18, 18):
                        p.line(ring(wx - 13 + k * 6.5, wy + q, 1.4), c3(col, 0.8), 1.8)
                p.box(wx - 10, wy - 13, 20, 26, (1.0, 0.78, 0.42) if lit else (0.32, 0.24, 0.36), rough=0.05, rim=0, ink=1.0)
        p.arch(x + w / 2, foot, 34, 56, (0.30, 0.17, 0.18), frame=c3(col, 1.2), thick=5)
        seal(p, x + w / 2, foot - h - top * 0.34, 13)
        p.done(B9 + "house%d.png" % n)

    p = Pic(60, 92, 520)                                                # the ribbon that folds the sheet
    p.beam((30, 90), (30, 24), 6, (0.50, 0.30, 0.24))
    p.shape([(30, 18), (54, 12), (47, 24), (56, 36), (30, 32)], (0.98, 0.95, 0.88), side=5)
    seal(p, 30, 24, 11, (0.80, 0.56, 0.26))
    p.shape([(14, 84), (46, 84), (50, 91), (10, 91)], (0.40, 0.24, 0.22))
    p.done(B9 + "ribbon.png")

    p = Pic(330, 330, 530)                                              # the post office
    m = p.box(18, 132, 294, 194, c3(POST[0], 0.96), side=26)
    p.blocks(m, c3(POST[0], 0.96), 36, 18)
    p.shape([(4, 136), (165, 22), (326, 136), (165, 92)], c3(POST[1], 0.95), side=30)
    p.shape([(4, 136), (165, 92), (326, 136), (316, 148), (14, 148)], c3(POST[1], 0.7), rough=0.08)
    seal(p, 165, 66, 24)
    for x in (62, 268):                                                 # slots for letters, stuffed
        p.box(x - 32, 190, 64, 42, (0.24, 0.13, 0.15), rough=0.05)
        for k in range(4):
            p.shape([(x - 24 + k * 11, 226), (x - 28 + k * 13, 196 + k % 2 * 6), (x - 12 + k * 13, 194 + k % 2 * 5), (x - 8 + k * 11, 226)], POST[(k + 1) % 4], rough=0.06, ink=1.1)
        p.box(x - 36, 230, 72, 9, (0.92, 0.70, 0.42), rough=0.06)
        p.box(x - 32, 258, 64, 42, (0.24, 0.13, 0.15), rough=0.05)
        p.box(x - 36, 298, 72, 9, (0.92, 0.70, 0.42), rough=0.06)
    p.arch(165, 326, 108, 172, (0.26, 0.14, 0.17), frame=(0.92, 0.72, 0.46), thick=11)
    p.done(B9 + "office.png")

    p = Pic(110, 140, 531)                                              # the last letter, whole again, no name on it
    m = p.box(10, 8, 90, 124, (0.98, 0.93, 0.80), side=8)
    for y in (48, 90):
        p.line([(10, y), (100, y)], (0.80, 0.70, 0.54), 2.0, 1, m)
    for k in range(6):
        y = 34 + k * 14
        p.line([(20 + q * 6, y + (q % 3 - 1) * 1.3) for q in range(12 - (k * 5) % 4)], (0.24, 0.15, 0.20), 1.9, 1, m)
    p.line([(20, 20), (58, 20)], (0.72, 0.60, 0.48), 1.5, 1, m)
    seal(p, 78, 118, 11)
    p.done(B9 + "letter.png")



# --- book 10: the glass kingdom ------------------------------------------------------------------------------

B10 = "worlds/books/glass_kingdom/art/"
AQUA = (0.36, 0.66, 0.68)
ICE = (0.80, 0.94, 0.92)
GLASSES = ((0.34, 0.62, 0.66), (0.44, 0.56, 0.72), (0.40, 0.70, 0.62), (0.56, 0.54, 0.72))
LEAD = (0.70, 0.76, 0.74)


def spire_of_glass(p, x, foot, w, h, col, seed, tip=1.1):
    """A tower like a cut crystal, a paler face to the light."""
    top = foot - h
    pts = [(x - w / 2, foot), (x - w / 2, top + w * tip), (x - w * 0.12, top), (x + w * 0.16, top + w * 0.1), (x + w / 2, top + w * tip * 0.9), (x + w / 2, foot)]
    m = p.shape(pts, col, rough=0.04, rim=2.0, ink=1.8)
    p.lay(p.mask([(x - w / 2, foot), (x - w / 2, top + w * tip), (x - w * 0.12, top), (x - w * 0.12, foot)]) * m, c3(col, 1.34))
    p.lay(p.mask([(x + w * 0.2, foot), (x + w * 0.16, top + w * 0.1), (x + w / 2, top + w * tip * 0.9), (x + w / 2, foot)]) * m, c3(col, 0.62))
    rng = np.random.default_rng(seed)
    for a, b in ((-0.12, -0.12), (0.18, 0.2)):
        p.line([(x + w * a, top + 6), (x + w * b, foot)], c3(LEAD, 0.95), 1.6, 0.8, m)
    y = top + w * tip + 14
    while y < foot - 20:
        p.line([(x - w / 2, y), (x - w * 0.12, y + 9), (x + w * 0.19, y + 5), (x + w / 2, y - 6)], c3(LEAD, 0.85), 1.4, 0.65, m)
        if rng.random() < 0.5:
            p.line([(x - w * 0.42, y + 16), (x - w * 0.24, y + 34)], (0.97, 1.0, 0.98), 2.4, 0.8, m)
        y += rng.uniform(36, 58)
    return m


def glass_kingdom():
    def earth(p):                                                       # thick blocks of sea glass, a bubble here and there
        p.lay(np.ones(p.a.shape, np.float32), (0.05, 0.13, 0.16))
        rng = np.random.default_rng(3)
        for r in range(4):
            for c in range(-1, 4):
                x, y = c * 85.33 + (r % 2) * 42.7, r * 64
                col = c3(GLASSES[(c % 3 + r * 2) % 4], 0.52)
                cut, bub = rng.uniform(18, 60), [(rng.uniform(8, 76), rng.uniform(8, 56), rng.uniform(1.5, 4)) for _ in range(4)]
                for off in (-256, 0, 256):
                    q = lambda a, b: (x + off + a, y + b)
                    m = p.mask([q(2, 2), q(83, 2), q(83, 62), q(2, 62)])
                    p.lay(m, col)
                    p.lay(p.mask([q(2, 2), q(cut, 2), q(cut - 14, 62), q(2, 62)]), c3(col, 1.3))
                    p.lay(p.mask([q(cut + 18, 2), q(83, 2), q(83, 62), q(cut + 2, 62)]), c3(col, 0.76))
                    p.lay(m * (1 - moved(m, 2, 2)), c3(col, 1.9))
                    p.lay(m * (1 - moved(m, -3, -3)), c3(col, 0.45))
                    for a, b, k in bub:
                        p.line(ring(x + off + a, y + b, k), c3(col, 1.8), 1.1, 0.8, m)
    tile(256, 256, B10 + "earth.png", earth, 601)

    def slab(p):                                                        # leaded diamonds, dark behind
        p.lay(np.ones(p.a.shape, np.float32), (0.10, 0.22, 0.26))
        rng = np.random.default_rng(6)
        for i in range(-1, 5):
            for j in range(-1, 5):
                for k in range(2):
                    x, y = i * 64 + k * 32, j * 64 + k * 32
                    t = np.random.default_rng((i % 4) * 7 + (j % 4) * 31 + k * 101).uniform(0.7, 1.35)
                    p.lay(p.mask([(x, y - 32), (x + 32, y), (x, y + 32), (x - 32, y)]), c3((0.16, 0.32, 0.36), t))
        for i in range(-4, 9):
            for way in (1, -1):
                p.line([(i * 64 + way * t * 256, t * 256 + 32) for t in np.linspace(-0.2, 1.1, 9)], (0.40, 0.52, 0.52), 2.2)
    tile(256, 256, B10 + "slab.png", slab, 602)
    curb(B10 + "ground.png", (0.66, 0.84, 0.82), 64, 603)

    def grate(p):                                                       # a silver grating: light falls through it
        p.lay(np.ones(p.a.shape, np.float32), (0.13, 0.20, 0.24))
        for k in range(0, 101, 10):
            p.line([(k, 3), (k, 14)], (0.66, 0.74, 0.74), 2.4)
        p.lay((np.mgrid[:p.a.shape[0], :p.a.shape[1]][0] / S < 5).astype(np.float32), (0.80, 0.88, 0.86))
        p.lay((np.mgrid[:p.a.shape[0], :p.a.shape[1]][0] / S > 13.0).astype(np.float32), (0.46, 0.56, 0.58))
    tile(100, 16, B10 + "grate.png", grate, 604)

    def far(put, fill, rng, W, H):                                      # crystals on the skyline, and the same head down in the sea
        for y, tone, high in ((0.80, 1.0, 0.42), (0.86, 0.72, 0.26)):
            x = -0.02
            while x < 1.03:
                w, h = rng.uniform(0.018, 0.045), high * rng.uniform(0.3, 1.0)
                col = np.array(((0.30, 0.52, 0.58), (0.36, 0.46, 0.60), (0.32, 0.58, 0.56))[int(rng.integers(3))]) * tone
                for way, k in ((-1, 1.0), (1, 0.5)):
                    q = lambda a, b: ((x + w * a) * W, (y + way * h * b) * H)
                    put(fill([q(0, 0), q(0, 0.8), q(0.42, 1), q(1, 0.78), q(1, 0)]), col * k)
                    put(fill([q(0, 0), q(0, 0.8), q(0.42, 1), q(0.42, 0)]), col * 1.3 * k)
                x += w * rng.uniform(0.9, 1.7)
    sky(B10 + "sky.png", [(0.07, 0.17, 0.26), (0.15, 0.38, 0.44), (0.62, 0.80, 0.72)], (700, 760, 60), (0.96, 1.0, 0.92), (0.20, 0.42, 0.48), (0.66, 0.88, 0.84), 605, far, stars=60)

    for n, parts in enumerate((((60, 40, 300), (105, 56, 220), (30, 34, 170)), ((90, 70, 200), (160, 46, 150), (40, 40, 120)), ((50, 46, 390), (90, 34, 250)), ((40, 40, 230), (92, 60, 290), (150, 50, 180)))):
        wide = max(x + w / 2 for x, w, h in parts) + 24                  # towers of cut glass, grown together
        tall = max(h for x, w, h in parts) + 14
        p = Pic(wide, tall, 610 + n)
        for k, (x, w, h) in enumerate(sorted(parts, key=lambda q: -q[2])):
            spire_of_glass(p, x + 8, tall - 4, w, h, GLASSES[(n + k) % 4], 620 + n * 5 + k)
        p.done(B10 + "house%d.png" % n)

    p = Pic(96, 70, 630)                                                # a lamp on its rail, white: tinted in the game
    p.box(30, 4, 36, 12, (0.62, 0.68, 0.68), rough=0.06)
    for x in (36, 60):
        p.shape(ring(x, 6, 5), (0.44, 0.50, 0.52), rim=0.8)
    p.shape([(26, 18), (70, 18), (86, 50), (10, 50)], (0.92, 0.95, 0.94), side=12, rough=0.06)
    p.shape(ring(48, 52, 36, ry=9), (1.0, 1.0, 1.0), rim=0, rough=0.02)
    p.done(B10 + "lamp.png")

    p = Pic(74, 88, 631)                                                # the crank that sends it on
    p.shape([(20, 86), (26, 34), (48, 34), (54, 86)], (0.50, 0.60, 0.62), side=7)
    p.shape(ring(37, 34, 17), (0.74, 0.82, 0.82), side=6)
    p.shape(ring(37, 34, 6), (0.40, 0.48, 0.50), rim=0)
    p.beam((37, 34), (58, 12), 5, (0.80, 0.62, 0.36))
    p.shape(ring(60, 10, 6), (0.86, 0.68, 0.40), rim=0.8)
    p.done(B10 + "crank.png")

    p = Pic(74, 84, 632)                                                # a record lying open on a stand of glass
    p.shape([(30, 82), (34, 46), (42, 46), (46, 82)], GLASSES[0], side=4)
    p.shape([(18, 82), (56, 82), (60, 78), (14, 78)], c3(GLASSES[0], 0.8))
    p.shape([(4, 34), (37, 46), (37, 54), (4, 44)], (0.46, 0.34, 0.30), rough=0.05)
    p.shape([(70, 34), (37, 46), (37, 54), (70, 44)], (0.36, 0.26, 0.24), rough=0.05)
    p.shape([(6, 24), (37, 38), (37, 48), (6, 36)], (0.97, 0.96, 0.90), rough=0.04)
    p.shape([(68, 24), (37, 38), (37, 48), (68, 36)], (0.88, 0.88, 0.84), rough=0.04)
    p.done(B10 + "record.png")

    p = Pic(430, 420, 640)                                              # the queen's palace
    for k, (x, w, h) in enumerate(((60, 62, 250), (370, 62, 262), (110, 60, 330), (322, 60, 318), (216, 120, 404))):
        spire_of_glass(p, x, 414, w, h, GLASSES[k % 4], 650 + k, tip=0.9)
    p.arch(216, 414, 112, 176, (0.08, 0.16, 0.20), frame=(0.82, 0.92, 0.90), thick=11, point=0.5)
    m = p.shape(ring(216, 150, 32), (0.10, 0.18, 0.22), rim=0)
    for k, col in enumerate(((0.86, 0.34, 0.34), (0.92, 0.78, 0.36), (0.40, 0.74, 0.44), (0.36, 0.72, 0.80), (0.40, 0.46, 0.84), (0.78, 0.42, 0.76))):
        a = k * np.pi / 3
        p.shape([(216 + np.cos(a) * 7, 150 + np.sin(a) * 7)] + [(216 + np.cos(a + t) * 27, 150 + np.sin(a + t) * 27) for t in np.linspace(-0.44, 0.44, 7)], col, rim=0, ink=1.0, rough=0.06)
    p.done(B10 + "palace.png")


# --- book 11: the mechanical city ----------------------------------------------------------------------------

B11 = "worlds/books/mechanical_city/art/"
BRASS = (0.78, 0.56, 0.28)
COPPER = (0.70, 0.40, 0.28)
IRON = (0.34, 0.40, 0.40)


def cog(x, y, r, n, deep=0.16, turn=0.0):
    """The outline of a toothed wheel."""
    pts = []
    for k in range(n):
        for t, q in ((0.0, 1 - deep), (0.18, 1 - deep), (0.30, 1.0), (0.62, 1.0), (0.74, 1 - deep)):
            a = turn + (k + t) * 2 * np.pi / n
            pts.append((x + np.cos(a) * r * q, y + np.sin(a) * r * q))
    return pts


def wheel(p, x, y, r, n, col, spokes=5, turn=0.0, hole=(0.10, 0.10, 0.10)):
    p.shape(cog(x, y, r, n, turn=turn), col, side=r * 0.12, rough=0.05, ink=1.8)
    for k in range(spokes):
        a, b = turn + (k + 0.16) * 2 * np.pi / spokes, turn + (k + 0.84) * 2 * np.pi / spokes
        arc = np.linspace(a, b, 7)
        p.shape([(x + np.cos(t) * r * 0.64, y + np.sin(t) * r * 0.64) for t in arc] + [(x + np.cos(t) * r * 0.30, y + np.sin(t) * r * 0.30) for t in arc[::-1]], hole, rim=0, ink=1.2, rough=0.04)
    p.shape(ring(x, y, r * 0.17), c3(col, 1.2), rim=0.8, ink=1.2)


def rivets(p, x0, x1, y, step=22, col=(0.86, 0.68, 0.42)):
    for x in np.arange(x0, x1 + 1, step):
        p.shape(ring(x, y, 2.6), col, rim=0.5, ink=0.8, rough=0.0)


def mechanical_city():
    def earth(p):                                                       # riveted plates, with old wheels showing between them
        p.lay(np.ones(p.a.shape, np.float32), (0.10, 0.11, 0.11))
        rng = np.random.default_rng(11)
        for x, y, r, n in ((64, 70, 52, 12), (196, 190, 60, 14), (190, 48, 30, 9), (56, 200, 34, 9)):
            for ox in (-256, 0, 256):
                for oy in (-256, 0, 256):
                    if -80 < x + ox < 336 and -80 < y + oy < 336:
                        m = p.mask(cog(x + ox, y + oy, r, n))
                        p.lay(m, (0.24, 0.21, 0.17))
                        p.lay(m * (1 - moved(m, 2, 2)), (0.44, 0.35, 0.24))
                        p.lay(p.mask(ring(x + ox, y + oy, r * 0.55)), (0.15, 0.14, 0.13))
                        p.lay(p.mask(ring(x + ox, y + oy, r * 0.22)), (0.30, 0.25, 0.19))
        for x, y, w, h, c in ((4, 4, 120, 44, IRON), (132, 90, 118, 60, (0.36, 0.30, 0.24)), (10, 128, 100, 40, (0.30, 0.36, 0.34)), (118, 226, 90, 28, IRON), (232, 8, 46, 70, (0.36, 0.30, 0.24))):
            for ox in (-256, 0):
                q = [(x + ox, y), (x + w + ox, y), (x + w + ox, y + h), (x + ox, y + h)]
                m = p.mask(q)
                p.lay(m, c3(c, 0.74))
                p.lay(m * (1 - moved(m, 2, 2)), c3(c, 1.3))
                p.lay(m * (1 - moved(m, -3, -3)), c3(c, 0.42))
                for a in (8, w - 8):
                    for b in (8, h - 8):
                        p.lay(p.mask(ring(x + ox + a, y + b, 3)), c3(c, 1.45))
    tile(256, 256, B11 + "earth.png", earth, 701)

    def slab(p):                                                        # tall dark plates, pipes running down them
        p.lay(np.ones(p.a.shape, np.float32), (0.17, 0.18, 0.17))
        for x, t in ((0, 1.0), (64, 0.86), (128, 1.1), (192, 0.92)):
            p.lay(p.mask([(x + 1, 0), (x + 62, 0), (x + 62, 256), (x + 1, 256)]), c3((0.19, 0.20, 0.19), t))
            for y in range(12, 256, 32):
                p.lay(p.mask(ring(x + 8, y, 2.4)), (0.30, 0.28, 0.24))
        for x in (44, 176):
            p.lay(p.mask([(x, 0), (x + 13, 0), (x + 13, 256), (x, 256)]), (0.36, 0.24, 0.18))
            p.lay(p.mask([(x + 2, 0), (x + 5, 0), (x + 5, 256), (x + 2, 256)]), (0.52, 0.36, 0.26))
            for y in (60, 188):
                p.lay(p.mask([(x - 3, y), (x + 16, y), (x + 16, y + 12), (x - 3, y + 12)]), (0.44, 0.31, 0.22))
    tile(256, 256, B11 + "slab.png", slab, 702)
    curb(B11 + "ground.png", (0.72, 0.56, 0.36), 64, 703)

    def grate(p):                                                       # an iron walk with holes in it
        p.lay(np.ones(p.a.shape, np.float32), (0.30, 0.31, 0.29))
        for k in range(5, 100, 10):
            p.lay(p.mask(ring(k, 9, 2.6)), (0.09, 0.10, 0.10))
        yy = np.mgrid[:p.a.shape[0], :p.a.shape[1]][0] / S
        p.lay((yy < 4).astype(np.float32), (0.80, 0.62, 0.38))
        p.lay((yy > 14).astype(np.float32), (0.16, 0.16, 0.15))
    tile(100, 16, B11 + "grate.png", grate, 704)

    def far(put, fill, rng, W, H):                                      # chimneys, tanks and one great wheel on the skyline
        for y, tone in ((0.86, 1.0), (0.93, 0.66)):
            for cx, cy, r in (((0.24, 0.62, 0.13), (0.78, 0.66, 0.10)) if tone == 1.0 else ((0.52, 0.80, 0.09),)):
                put(fill([(px, py) for px, py in cog(cx * W, cy * H, r * W, 18, 0.12)]), np.array((0.42, 0.34, 0.28)) * tone)
                put(fill([(cx * W + np.cos(t) * r * W * 0.62, cy * H + np.sin(t) * r * W * 0.62) for t in np.linspace(0, 6.3, 40)]), np.array((0.60, 0.46, 0.32)) * tone)
                for k in range(3):
                    a = k * np.pi / 3
                    d, e = np.array((np.cos(a), np.sin(a))) * r * W * 0.66, np.array((-np.sin(a), np.cos(a))) * r * W * 0.05
                    c = np.array((cx * W, cy * H))
                    put(fill([tuple(c + d + e), tuple(c - d + e), tuple(c - d - e), tuple(c + d - e)]), np.array((0.42, 0.34, 0.28)) * tone)
            x = -0.02
            while x < 1.02:
                w, h = rng.uniform(0.015, 0.06), rng.uniform(0.07, 0.34)
                col = np.array((0.34, 0.31, 0.29)) * tone * rng.uniform(0.85, 1.15)
                if w < 0.03:
                    h += 0.12
                    put(fill([(x * W, y * H), ((x + w * 0.16) * W, (y - h) * H), ((x + w * 0.84) * W, (y - h) * H), ((x + w) * W, y * H)]), col)
                    put(fill([(x * W, (y - h) * H), ((x + w) * W, (y - h) * H), ((x + w) * W, (y - h + 0.02) * H), (x * W, (y - h + 0.02) * H)]), col * 1.25)
                else:
                    put(fill([(x * W, y * H), (x * W, (y - h) * H), ((x + w * 0.5) * W, (y - h - 0.03) * H), ((x + w) * W, (y - h) * H), ((x + w) * W, y * H)]), col)
                x += w * rng.uniform(0.9, 1.5)
            put(fill([(0, y * H), (W, y * H), (W, H), (0, H)]), np.array((0.30, 0.27, 0.25)) * tone)
    sky(B11 + "sky.png", [(0.20, 0.20, 0.20), (0.44, 0.36, 0.28), (0.90, 0.70, 0.42)], (860, 640, 70), (1.0, 0.92, 0.70), (0.42, 0.36, 0.31), (0.86, 0.68, 0.48), 705, far)

    def works(n, w, h, body, col, seed):                                # a workhouse: plates, a wheel for a window, a chimney
        p = Pic(w + 60, h + 14, seed)
        body(p, w, h)
        p.done(B11 + "house%d.png" % n)
    def tower(p, w, h):
        p.shape([(34, h), (44, 92), (w + 16, 92), (w + 26, h)], IRON, side=16, rough=0.05)
        p.shape([(26, 92), (w / 2 + 30, 34), (w + 34, 92)], COPPER, side=14, rough=0.05)
        p.shape([(w / 2 + 22, 40), (w / 2 + 24, 6), (w / 2 + 36, 6), (w / 2 + 38, 40)], BRASS, side=4)
        wheel(p, w / 2 + 30, 156, 42, 12, BRASS, hole=(0.98, 0.80, 0.44))
        for y in (218, 262):
            p.shape([(w / 2 + 14, y), (w / 2 + 46, y), (w / 2 + 46, y + 26), (w / 2 + 14, y + 26)], (0.96, 0.76, 0.42), rim=0)
            p.line([(w / 2 + 30, y), (w / 2 + 30, y + 26)], (0.2, 0.16, 0.14), 2.4)
        for y in (108, 204, h - 14):
            rivets(p, 52, w + 8, y)
    def hall(p, w, h):
        for x, t in ((60, 6), (104, 34)):
            p.shape([(x, 130), (x + 4, t + 10), (x + 26, t + 10), (x + 30, 130)], COPPER, side=9, rough=0.05)
            p.shape([(x - 2, t), (x + 32, t), (x + 32, t + 14), (x - 2, t + 14)], c3(COPPER, 1.2), side=6)
        saw = [(20, h), (20, 122)]
        for k in range(4):
            x = 20 + k * (w + 20) / 4
            saw += [(x + (w + 20) / 4 * 0.75, 88), (x + (w + 20) / 4, 122)]
        p.shape(saw + [(w + 40, h)], (0.44, 0.36, 0.30), side=18, rough=0.03)
        for k in range(4):
            x = 38 + k * (w + 10) / 4
            p.arch(x + 14, 206, 30, 56, (0.95, 0.74, 0.40), frame=IRON, thick=4)
            p.line([(x + 14, 152), (x + 14, 206)], (0.2, 0.16, 0.14), 2)
        rivets(p, 34, w + 26, 136)
        p.shape([(28, 218), (w + 32, 218), (w + 32, 230), (28, 230)], BRASS, side=5)
        wheel(p, w - 6, 214, 30, 10, IRON)
    def tank(p, w, h):
        for x in (44, w + 4):
            p.shape([(x, h), (x + 4, 150), (x + 16, 150), (x + 20, h)], IRON, side=6)
        p.line([(54, 168), (w + 10, h - 10)], IRON, 5)
        p.line([(w + 10, 168), (54, h - 10)], IRON, 5)
        p.shape([(26, 160), (26, 56), (w / 2 + 30, 22), (w + 34, 56), (w + 34, 160)], (0.36, 0.50, 0.46), side=22, rough=0.04)
        for y in (62, 106, 150):
            p.shape([(24, y), (w + 36, y), (w + 36, y + 8), (24, y + 8)], BRASS, side=4)
        p.shape(ring(w / 2 + 30, 88, 15), (0.94, 0.90, 0.78))
        p.line([(w / 2 + 30, 88), (w / 2 + 39, 80)], (0.6, 0.2, 0.16), 2.6)
        p.shape([(w + 20, 110), (w + 48, 110), (w + 48, h), (w + 36, h), (w + 36, 122), (w + 20, 122)], COPPER, side=5)
    def stack(p, w, h):
        p.shape([(36, h), (50, 40), (w + 10, 40), (w + 24, h)], COPPER, side=18, rough=0.03)
        p.shape([(44, 26), (w + 16, 26), (w + 16, 44), (44, 44)], BRASS, side=8)
        for y in range(100, int(h) - 20, 70):
            p.shape([(48 - (y - 40) * 0.045 - 3, y), (w + 14 + (y - 40) * 0.045 + 3, y), (w + 14 + (y - 40) * 0.045 + 3, y + 10), (48 - (y - 40) * 0.045 - 3, y + 10)], IRON, side=5)
    works(0, 130, 320, tower, None, 710); works(1, 230, 250, hall, None, 711); works(2, 150, 270, tank, None, 712); works(3, 70, 420, stack, None, 713)

    p = Pic(80, 80, 720)                                                # the gear a machine hangs by, turned in the game
    wheel(p, 40, 40, 37, 12, BRASS)
    p.done(B11 + "gear.png")
    p = Pic(74, 88, 721)                                                # a handle: a wheel on a post, its grip out to one side
    p.shape([(26, 86), (30, 40), (44, 40), (48, 86)], IRON, side=6)
    p.shape([(16, 86), (22, 76), (52, 76), (58, 86)], c3(IRON, 0.8), side=6)
    wheel(p, 37, 36, 22, 9, COPPER, spokes=3)
    p.beam((37, 36), (62, 14), 5, BRASS)
    p.shape(ring(63, 12, 7), (0.86, 0.30, 0.22), rim=1)
    p.done(B11 + "handle.png")
    p = Pic(70, 80, 722)                                                # a clutch: a two-armed lever in a slot
    p.shape([(8, 78), (14, 54), (56, 54), (62, 78)], IRON, side=8)
    p.shape([(20, 58), (50, 58), (50, 63), (20, 63)], (0.10, 0.10, 0.10), rim=0)
    p.done(B11 + "clutch.png")
    p = Pic(46, 52, 723)                                                # a page of notes, pinned up, a drawing of a wheel on it
    p.shape([(4, 6), (42, 3), (43, 47), (5, 49)], (0.95, 0.90, 0.76), rough=0.05)
    for y in (32, 37, 42):
        p.line([(10, y), (36 - y % 3 * 4, y - 1)], (0.3, 0.22, 0.18), 1.3)
    p.line([(20 + np.cos(a) * 8, 18 + np.sin(a) * 8) for a in np.linspace(0, 6.3, 20)], (0.3, 0.22, 0.18), 1.6)
    for a in np.arange(0, 6.2, 0.785):
        p.line([(20 + np.cos(a) * 8, 18 + np.sin(a) * 8), (20 + np.cos(a) * 11, 18 + np.sin(a) * 11)], (0.3, 0.22, 0.18), 1.8)
    p.shape(ring(23, 6, 3), (0.80, 0.28, 0.22), rim=0.5)
    p.done(B11 + "note.png")

    p = Pic(460, 440, 730)                                              # the deepest workshop: a door in the middle of a wheel
    for x, h, w in ((40, 290, 44), (424, 320, 44)):
        p.shape([(x - w / 2, 436), (x - w / 2 + 5, 436 - h), (x + w / 2 - 5, 436 - h), (x + w / 2, 436)], COPPER, side=12, rough=0.03)
        p.shape([(x - w / 2 - 3, 430 - h), (x + w / 2 + 3, 430 - h), (x + w / 2 + 3, 446 - h), (x - w / 2 - 3, 446 - h)], BRASS, side=7)
    p.shape([(58, 436), (58, 250), (402, 250), (402, 436)], IRON, side=20, rough=0.03)
    wheel(p, 230, 214, 200, 22, BRASS, spokes=8, turn=0.14, hole=(0.20, 0.17, 0.15))
    p.shape(ring(230, 214, 118), IRON, side=12)
    for a in np.arange(0, 6.2, np.pi / 8):
        p.shape(ring(230 + np.cos(a) * 106, 214 + np.sin(a) * 106, 4), BRASS, rim=0.6)
    p.arch(230, 436, 116, 200, (0.09, 0.10, 0.10), frame=COPPER, thick=12)
    p.shape([(230, 116), (246, 146), (240, 166), (230, 172), (220, 166), (214, 146)], (0.10, 0.09, 0.14), ink=2.0)
    p.line([(224, 146), (222, 156), (227, 164)], (0.62, 0.60, 0.78), 2.4)
    for x in (92, 368):
        wheel(p, x, 372, 34, 10, COPPER)
    p.done(B11 + "workshop.png")


# --- book 12: the turned sea ---------------------------------------------------------------------------------

B12 = "worlds/books/turned_sea/art/"
CORAL = (0.86, 0.50, 0.46)
SHELL = (0.94, 0.80, 0.70)
SLATE = (0.30, 0.36, 0.52)
PLANK = (0.62, 0.42, 0.32)


def isle(p, x, top, w, h, seed, col=SLATE):
    """An island hung in the air: flat above, tapering to rock below."""
    rng = np.random.default_rng(seed)
    low = [(x + w / 2 - w * t, top + h * (0.25 + 0.75 * np.sin(np.pi * t) ** 1.4) * rng.uniform(0.86, 1.08)) for t in np.linspace(0.04, 0.96, 9)]
    m = p.shape([(x - w / 2, top + 6), (x - w * 0.3, top), (x + w * 0.3, top), (x + w / 2, top + 6)] + low, col, side=w * 0.10, rough=0.05)
    for k in range(4):
        a = x + rng.uniform(-0.3, 0.3) * w
        p.line([(a, top + 20), (a + rng.uniform(-8, 8), top + h * rng.uniform(0.35, 0.7))], c3(col, 0.66), 2.4, 0.8, m)
    p.shape([(x - w / 2 - 3, top + 9), (x - w / 2 + 6, top - 5), (x + w / 2 - 6, top - 5), (x + w / 2 + 3, top + 9), (x + w * 0.2, top + 14), (x - w * 0.2, top + 12)], (0.36, 0.62, 0.54), side=4, rough=0.06)


def turned_sea():
    def earth(p):                                                       # pale sandstone laid by water, shells shut up in it
        p.lay(np.ones(p.a.shape, np.float32), (0.42, 0.33, 0.38))
        rng = np.random.default_rng(12)
        yy, xx = np.mgrid[:p.a.shape[0], :p.a.shape[1]] / S
        for k in range(9):
            y = k * 28.4
            wave = y + 5 * np.sin(2 * np.pi * (xx / 256 * (1 + k % 2)) + k * 1.3)
            p.lay(((yy > wave) & (yy < wave + rng.uniform(8, 18))).astype(np.float32), c3((0.50, 0.39, 0.42), rng.uniform(0.82, 1.2)))
            p.lay(((yy > wave - 1.4) & (yy < wave)).astype(np.float32), (0.68, 0.54, 0.52))
        for x, y, r, t in ((40, 40, 20, 0), (190, 78, 25, 1), (110, 140, 18, 1), (216, 196, 22, 0), (60, 210, 24, 1)):
            if t:                                                       # a coiled shell
                pts = [(x + np.cos(a) * r * a / 14, y + np.sin(a) * r * a / 14) for a in np.linspace(0.5, 14, 60)]
                p.lay(p.mask(ring(x, y, r)), (0.66, 0.50, 0.48))
                p.line(pts, (0.36, 0.26, 0.30), 2.6)
                p.line(ring(x, y, r), (0.30, 0.22, 0.27), 2.2)
            else:                                                       # a fan
                fan = [(x, y + r * 0.8)] + [(x + np.cos(a) * r, y + np.sin(a) * r * 0.9) for a in np.linspace(np.pi, 2 * np.pi, 12)]
                p.lay(p.mask(fan), (0.76, 0.56, 0.50))
                for a in np.linspace(np.pi * 1.1, np.pi * 1.9, 6):
                    p.line([(x, y + r * 0.8), (x + np.cos(a) * r, y + np.sin(a) * r * 0.9)], (0.48, 0.33, 0.35), 1.6)
                p.line(fan + fan[:1], (0.30, 0.22, 0.27), 2.2)
    tile(256, 256, B12 + "earth.png", earth, 801)

    def slab(p):                                                        # the inside of a hull: long planks, ribs, pegs
        p.lay(np.ones(p.a.shape, np.float32), (0.13, 0.17, 0.24))
        for k in range(8):
            y = k * 32
            p.lay(p.mask([(0, y + 1), (256, y + 1), (256, y + 31), (0, y + 31)]), c3((0.17, 0.22, 0.30), (0.9, 1.08, 0.98, 1.16)[k % 4]))
            for x in ((k * 90) % 256,):
                p.line([(x, y + 1), (x, y + 31)], (0.09, 0.12, 0.17), 2)
                p.lay(p.mask(ring(x + 7, y + 9, 2)), (0.34, 0.38, 0.44))
                p.lay(p.mask(ring(x + 7, y + 23, 2)), (0.34, 0.38, 0.44))
        p.lay(p.mask([(120, 0), (138, 0), (138, 256), (120, 256)]), (0.24, 0.28, 0.36))
    tile(256, 256, B12 + "slab.png", slab, 802)
    curb(B12 + "ground.png", (0.90, 0.76, 0.66), 64, 803)

    def deck(p):
        p.lay(np.ones(p.a.shape, np.float32), PLANK)
        for x in (0, 34, 68):
            p.line([(x + 1, 0), (x + 1, 12)], (0.28, 0.18, 0.17), 2)
            p.lay(p.mask(ring(x + 8, 6, 1.6)), (0.26, 0.17, 0.16))
            p.line([(x + 13, 7), (x + 28, 6)], c3(PLANK, 0.76), 1.4)
    tile(100, 12, B12 + "deck.png", deck, 804)

    def bed(p):                                                         # the sea's bed, seen from under: sand and hanging coral
        yy, xx = np.mgrid[:p.a.shape[0], :p.a.shape[1]] / S
        p.lay(np.ones(p.a.shape, np.float32), (0.30, 0.32, 0.44))
        for k, c in enumerate(((0.36, 0.38, 0.49), (0.48, 0.45, 0.53), (0.66, 0.56, 0.57), (0.88, 0.76, 0.68))):
            p.lay((yy > 14 + k * 28 + 4 * np.sin(2 * np.pi * xx / 256 * (k + 1) + k)).astype(np.float32), c)
        p.lay((yy > 124).astype(np.float32), (0.24, 0.20, 0.26))
        rng = np.random.default_rng(5)
        for k in range(26):
            p.lay(p.mask(ring(rng.uniform(6, 250), rng.uniform(20, 112), rng.uniform(1.5, 4))), c3(SHELL, rng.uniform(0.6, 1.0)))
    tile(256, 128, B12 + "bed.png", bed, 805)

    def far(put, fill, rng, W, H):                                      # the sea overhead, isles hung under it, boats keel to keel with the sky
        for y, col, amp in ((0.30, (0.20, 0.50, 0.62), 0.016), (0.24, (0.16, 0.42, 0.56), 0.02), (0.16, (0.12, 0.33, 0.48), 0.018)):
            pts = [(x * W, (y + amp * np.sin(x * 26 + y * 40) + amp * 0.5 * np.sin(x * 61)) * H) for x in np.linspace(0, 1, 120)]
            put(fill([(0, 0)] + pts + [(W, 0)]), np.array(col))
            put(fill(pts + [(a, b - 0.008 * H) for a, b in pts[::-1]]), np.array((0.74, 0.93, 0.92)))
        for x, y, w in ((0.13, 0.62, 0.13), (0.42, 0.74, 0.18), (0.69, 0.55, 0.11), (0.88, 0.80, 0.16)):
            col = np.array((0.42, 0.42, 0.58))
            put(fill([((x - w / 2) * W, y * H), ((x + w / 2) * W, y * H), ((x + w * 0.2) * W, (y + w * 0.8) * H), (x * W, (y + w * 1.25) * H), ((x - w * 0.24) * W, (y + w * 0.7) * H)]), col)
            put(fill([((x - w / 2) * W, y * H), ((x + w / 2) * W, y * H), ((x + w * 0.44) * W, (y + 0.018) * H), ((x - w * 0.44) * W, (y + 0.018) * H)]), np.array((0.52, 0.70, 0.64)))
            put(fill([((x - 0.008) * W, y * H), ((x - 0.006) * W, (y - w * 0.9) * H), ((x + 0.006) * W, (y - w * 0.9) * H), ((x + 0.008) * W, y * H)]), np.array((0.80, 0.66, 0.64)))
            put(fill([((x - 0.012) * W, (y - w * 0.9) * H), (x * W, (y - w * 1.15) * H), ((x + 0.012) * W, (y - w * 0.9) * H)]), np.array((0.72, 0.42, 0.42)))
        for x, s in ((0.27, 1.0), (0.56, 0.7), (0.80, 0.9)):
            y = 0.31
            put(fill([((x - 0.045 * s) * W, y * H), ((x + 0.045 * s) * W, y * H), ((x + 0.03 * s) * W, (y - 0.03 * s) * H), ((x - 0.03 * s) * W, (y - 0.03 * s) * H)]), np.array((0.38, 0.27, 0.30)))
            put(fill([((x - 0.002) * W, y * H), ((x - 0.002) * W, (y + 0.12 * s) * H), ((x + 0.034 * s) * W, (y + 0.02) * H)]), np.array((0.94, 0.84, 0.74)))
    sky(B12 + "sky.png", [(0.12, 0.33, 0.48), (0.62, 0.62, 0.72), (0.98, 0.80, 0.66)], (512, 900, 90), (1.0, 0.95, 0.82), (0.80, 0.66, 0.70), (1.0, 0.90, 0.80), 806, far)

    p = Pic(250, 330, 810)                                              # an isle with a light on it
    isle(p, 125, 190, 210, 130, 1)
    p.shape([(102, 190), (109, 74), (141, 74), (148, 190)], SHELL, side=12, rough=0.04)
    for y in (100, 142):
        p.shape([(107 - (y - 74) * 0.06, y), (143 + (y - 74) * 0.06, y), (144 + (y - 74) * 0.06, y + 16), (106 - (y - 74) * 0.06, y + 16)], CORAL, side=8)
    p.shape([(100, 66), (150, 66), (150, 76), (100, 76)], PLANK, side=5)
    p.shape([(110, 40), (140, 40), (140, 66), (110, 66)], (1.0, 0.90, 0.62), rim=0)
    p.shape([(104, 42), (125, 14), (146, 42)], CORAL, side=8)
    p.done(B12 + "house0.png")
    p = Pic(260, 300, 811)                                              # a boat hung by its keel, its sail down
    p.line([(80, 0), (80, 64)], (0.44, 0.36, 0.34), 4)
    p.line([(180, 0), (180, 64)], (0.44, 0.36, 0.34), 4)
    p.shape([(20, 108), (52, 58), (208, 58), (240, 108)], PLANK, side=26, rough=0.03)
    for y in (76, 92):
        p.line([(40 - (y - 76) * 0.6, y), (222 + (y - 76) * 0.6, y)], c3(PLANK, 0.7), 2.4)
    p.shape([(14, 104), (246, 104), (240, 116), (20, 116)], SHELL, side=6)
    p.shape([(126, 116), (135, 116), (133, 288), (128, 288)], c3(PLANK, 0.8), side=3)
    p.shape([(140, 126), (228, 136), (142, 274)], (0.95, 0.86, 0.74), side=8, rough=0.05)
    p.shape([(122, 132), (52, 144), (122, 250)], CORAL, side=8, rough=0.05)
    p.done(B12 + "house1.png")
    p = Pic(200, 300, 812)                                              # an isle with a house of shells
    isle(p, 100, 160, 180, 130, 3, (0.40, 0.38, 0.54))
    p.shape([(52, 160), (56, 96), (144, 96), (148, 160)], SHELL, side=16, rough=0.05)
    fan = [(100 + np.cos(a) * 66, 100 + np.sin(a) * 62) for a in np.linspace(np.pi, 2 * np.pi, 14)]
    m = p.shape([(40, 102)] + fan + [(160, 102)], CORAL, side=14, rough=0.04)
    for a in np.linspace(np.pi * 1.12, np.pi * 1.88, 7):
        p.line([(100, 104), (100 + np.cos(a) * 66, 100 + np.sin(a) * 62)], c3(CORAL, 0.68), 2.4, 0.9, m)
    p.arch(100, 160, 32, 48, (0.20, 0.18, 0.28), frame=PLANK, thick=5)
    for x in (70, 131):
        p.shape(ring(x, 124, 8), (1.0, 0.88, 0.58), rim=0)
    p.done(B12 + "house2.png")
    p = Pic(70, 420, 813)                                               # an anchor's chain, up to the sea
    for k in range(13):
        y = k * 26
        p.line(ring(35, y + 14, 8 if k % 2 else 4, ry=15), (0.20, 0.20, 0.30), 9)
        p.line(ring(35, y + 14, 8 if k % 2 else 4, ry=15), (0.52, 0.56, 0.66), 5)
    p.shape([(31, 336), (39, 336), (40, 404), (30, 404)], (0.46, 0.50, 0.60), side=3)
    p.shape([(4, 374), (12, 366), (20, 392), (35, 400), (50, 392), (58, 366), (66, 374), (56, 404), (35, 416), (14, 404)], (0.46, 0.50, 0.60), side=6)
    p.shape([(16, 344), (54, 344), (54, 351), (16, 351)], PLANK, side=3)
    p.done(B12 + "house3.png")

    p = Pic(70, 74, 820)                                                # a tap: a shell-handled wheel on a bent pipe
    p.shape([(26, 72), (26, 40), (44, 40), (44, 72)], (0.40, 0.58, 0.62), side=6)
    p.shape([(26, 48), (12, 48), (8, 58), (16, 58), (19, 56), (26, 56)], (0.40, 0.58, 0.62), side=3)
    p.shape([(18, 72), (18, 65), (52, 65), (52, 72)], c3((0.40, 0.58, 0.62), 0.8), side=5)
    p.shape([(32, 40), (32, 26), (38, 26), (38, 40)], (0.80, 0.62, 0.40), side=2)
    for a in np.arange(0, 6.2, np.pi / 3):
        p.shape(ring(35 + np.cos(a) * 14, 18 + np.sin(a) * 11, 5.5), CORAL, rim=0.6)
    p.shape(ring(35, 18, 7), SHELL, rim=0.6)
    p.done(B12 + "tap.png")
    for name, glow in (("lamp", (0.30, 0.34, 0.44)), ("lamp_lit", (1.0, 0.86, 0.50))):
        p = Pic(60, 80, 821)                                            # a light in a shell
        p.shape([(26, 78), (28, 46), (34, 46), (36, 78)], PLANK, side=3)
        p.shape([(16, 78), (18, 71), (44, 71), (46, 78)], c3(PLANK, 0.8), side=4)
        fan = [(30 + np.cos(a) * 25, 30 + np.sin(a) * 26) for a in np.linspace(np.pi, 2 * np.pi, 12)]
        m = p.shape([(30, 52)] + fan, SHELL, side=7, rough=0.04)
        for a in np.linspace(np.pi * 1.15, np.pi * 1.85, 6):
            p.line([(30, 50), (30 + np.cos(a) * 25, 30 + np.sin(a) * 26)], c3(SHELL, 0.7), 1.8, 0.9, m)
        p.shape(ring(30, 34, 11), glow, rim=0.6 if name == "lamp" else 0)
        p.done(B12 + name + ".png")

    p = Pic(330, 470, 830)                                              # the turned lighthouse: hung from the sea, its light lowest
    p.shape([(40, 0), (290, 0), (262, 40), (204, 66), (126, 66), (68, 40)], SLATE, side=26, rough=0.05)
    p.shape([(112, 58), (218, 58), (200, 352), (130, 352)], SHELL, side=26, rough=0.03)
    for y in (96, 176, 256):
        t = (y - 58) * 0.0612
        p.shape([(112 + t, y), (218 - t, y), (215 - t, y + 40), (115 + t, y + 40)], CORAL, side=22)
    for y in (150, 232):
        p.shape(ring(165, y + 4, 10), (0.20, 0.18, 0.28), rim=0.6)
    p.shape([(108, 352), (222, 352), (222, 366), (108, 366)], PLANK, side=12)
    p.shape([(128, 366), (202, 366), (202, 422), (128, 422)], (1.0, 0.90, 0.58), rim=0)
    for x in (128, 152, 177, 202):
        p.line([(x, 366), (x, 422)], (0.22, 0.18, 0.24), 4)
    p.shape([(116, 420), (214, 420), (165, 466)], CORAL, side=16)
    p.done(B12 + "lighthouse.png")


# --- book 13: the last garden --------------------------------------------------------------------------------

B13 = "worlds/books/last_garden/art/"
LEAF = (0.36, 0.62, 0.40)
MOSS = (0.24, 0.44, 0.34)
PANE = (0.70, 0.88, 0.80)
BARK = (0.46, 0.34, 0.30)
STEP = (0.66, 0.70, 0.62)
PETAL = (0.94, 0.56, 0.62)


def crown_of(p, x, y, r, seed, col=LEAF):
    """A tree's head: round masses of leaf, one lit from the left."""
    rng = np.random.default_rng(seed)
    for k in range(7):
        a = k * 0.9 + rng.uniform(-0.2, 0.2)
        q = r * rng.uniform(0.42, 0.58)
        cx, cy = x + np.cos(a) * r * 0.6, y + np.sin(a) * r * 0.45
        m = p.shape(ring(cx, cy, q, n=14), c3(col, rng.uniform(0.86, 1.12)), side=q * 0.5, rough=0.07)
        for j in range(3):
            b = rng.uniform(2.4, 4.4)
            p.line([(cx + np.cos(b) * q * 0.6, cy + np.sin(b) * q * 0.6), (cx + np.cos(b + 0.5) * q * 0.62, cy + np.sin(b + 0.5) * q * 0.62)], c3(col, 0.7), 2.2, 0.9, m)


def last_garden():
    def earth(p):                                                       # dark soil laced with pale roots, seeds asleep in it
        p.lay(np.ones(p.a.shape, np.float32), (0.20, 0.22, 0.20))
        rng = np.random.default_rng(13)
        for k in range(46):
            p.lay(p.mask(ring(rng.uniform(6, 250), rng.uniform(6, 250), rng.uniform(2, 6))), c3((0.25, 0.27, 0.24), rng.uniform(0.8, 1.2)))
        xs = np.linspace(-6, 262, 40)
        for k in range(7):
            y0, a, f = 18 + k * 37, 7 + k % 3 * 4, 1 + k % 3
            pts = [(x, y0 + a * np.sin(2 * np.pi * f * x / 256 + k)) for x in xs]
            p.line(pts, (0.12, 0.13, 0.13), 8 - k % 3)
            p.line(pts, (0.50, 0.44, 0.36), 5 - k % 3)
            for j in range(5):
                x = 20 + j * 48 + k * 7 % 20
                y = y0 + a * np.sin(2 * np.pi * f * x / 256 + k)
                p.line([(x, y), (x + 6, y + 9), (x + 4, y + 17)], (0.44, 0.39, 0.33), 2)
        for x, y in ((60, 70), (180, 32), (120, 180), (220, 210)):      # a seed curled in the dark
            p.shape(ring(x, y, 9, ry=12), (0.74, 0.62, 0.42), rim=0.5)
            p.line([(x, y - 8), (x + 3, y), (x, y + 8)], (0.42, 0.32, 0.24), 2)
    tile(256, 256, B13 + "earth.png", earth, 901)

    def slab(p):                                                        # old wall under ivy
        p.lay(np.ones(p.a.shape, np.float32), (0.14, 0.21, 0.19))
        rng = np.random.default_rng(3)
        for r in range(8):
            for k in range(5):
                x = (k * 51.2 + (r % 2) * 25) % 256
                for d in (0, -256):
                    p.lay(p.mask([(x + d + 2, r * 32 + 2), (x + d + 49, r * 32 + 2), (x + d + 49, r * 32 + 30), (x + d + 2, r * 32 + 30)]), c3((0.17, 0.25, 0.23), rng.uniform(0.92, 1.08)))
        for x0 in (40, 168):
            pts = [(x0 + 12 * np.sin(2 * np.pi * y / 256 * 2 + x0), y) for y in np.linspace(-4, 260, 40)]
            p.line(pts, (0.14, 0.25, 0.20), 4)
            for j in range(16):
                y = 8 + j * 16
                x = x0 + 12 * np.sin(2 * np.pi * y / 256 * 2 + x0)
                s = 1 if j % 2 else -1
                p.lay(p.mask([(x, y), (x + s * 9, y - 8), (x + s * 20, y - 3), (x + s * 10, y + 5)]), (0.24, 0.40, 0.30))
    tile(256, 256, B13 + "slab.png", slab, 902)
    curb(B13 + "ground.png", (0.52, 0.68, 0.48), 64, 903)

    def deck(p):                                                        # a step of pale stone with moss over its lip
        p.lay(np.ones(p.a.shape, np.float32), STEP)
        for x in (0, 50):
            p.line([(x + 1, 0), (x + 1, 16)], (0.30, 0.34, 0.32), 2)
        p.lay(p.mask([(0, 10), (100, 10), (100, 16), (0, 16)]), c3(STEP, 0.7))
        for k in range(10):
            x = k * 10
            p.lay(p.mask([(x, 0), (x + 10, 0), (x + 10, 4), (x + 5, 5 + k * 7 % 5), (x, 4)]), LEAF)
        p.line([(0, 1), (100, 1)], (0.80, 0.94, 0.66), 1.6)
        p.line([(0, 15), (100, 15)], (0.16, 0.18, 0.20), 2)
    tile(100, 16, B13 + "deck.png", deck, 904)

    def far(put, fill, rng, W, H):                                      # hills of tree heads, and a great glass house behind them
        gx, gy = 0.62, 0.74
        dome = [(gx + 0.17 * np.cos(a), gy - 0.36 * np.sin(a)) for a in np.linspace(0, np.pi, 30)]
        put(fill([(x * W, y * H) for x, y in dome]), np.array((0.72, 0.87, 0.78)))
        for k in range(9):
            x = gx - 0.17 + 0.34 * k / 8
            h = 0.36 * np.sqrt(max(0, 1 - ((x - gx) / 0.17) ** 2))
            put(fill([(x * W - 1.5, gy * H), (x * W + 1.5, gy * H), (x * W + 1.5, (gy - h) * H), (x * W - 1.5, (gy - h) * H)]), np.array((0.50, 0.70, 0.64)))
        for q in (0.12, 0.24):
            w = 0.17 * np.sqrt(1 - (q / 0.36) ** 2)
            put(fill([((gx - w) * W, (gy - q) * H), ((gx + w) * W, (gy - q) * H), ((gx + w) * W, (gy - q) * H + 3), ((gx - w) * W, (gy - q) * H + 3)]), np.array((0.50, 0.70, 0.64)))
        for x0, y0, n in ((0.16, 0.80, 9), (0.86, 0.72, 11)):            # stairs that lead to nothing but a tree
            for k in range(n):
                put(fill([((x0 + k * 0.012) * W, 0.99 * H), ((x0 + k * 0.012 + 0.012) * W, 0.99 * H), ((x0 + k * 0.012 + 0.012) * W, (y0 - k * 0.03) * H), ((x0 + k * 0.012) * W, (y0 - k * 0.03) * H)]), np.array((0.58, 0.70, 0.62)))
            tx, ty = x0 + n * 0.012, y0 - n * 0.03
            put(fill([((tx - 0.004) * W, (ty + 0.03) * H), ((tx + 0.004) * W, (ty + 0.03) * H), ((tx + 0.003) * W, (ty - 0.12) * H), ((tx - 0.003) * W, (ty - 0.12) * H)]), np.array((0.40, 0.42, 0.40)))
            for dx, dy, r in ((0, -0.18, 0.034), (-0.025, -0.13, 0.026), (0.026, -0.14, 0.028)):
                put(fill([((tx + dx + r * np.cos(a)) * W, (ty + dy + r * 1.9 * np.sin(a)) * H) for a in np.linspace(0, 6.28, 20)]), np.array((0.46, 0.66, 0.52)))
        for y, col, seed in ((0.84, (0.44, 0.63, 0.53), 1), (0.92, (0.33, 0.52, 0.45), 2)):
            r2 = np.random.default_rng(seed)
            for k in range(26):
                x = k / 25
                r = r2.uniform(0.03, 0.055)
                put(fill([((x + r * np.cos(a)) * W, (y + r * 1.6 * np.sin(a)) * H) for a in np.linspace(0, 6.28, 20)]), np.array(col))
            put(fill([(0, y * H), (W, y * H), (W, H), (0, H)]), np.array(col))
    sky(B13 + "sky.png", [(0.36, 0.58, 0.60), (0.68, 0.82, 0.68), (0.99, 0.94, 0.72)], (1240, 260, 70), (1.0, 0.99, 0.86), (0.82, 0.92, 0.80), (1.0, 0.99, 0.86), 906, far)

    p = Pic(300, 330, 910)                                              # a glass house, its trees come out through the roof
    crown_of(p, 160, 66, 56, 1)
    p.line([(160, 90), (156, 330)], c3(BARK, 0.9), 12)
    dome = [(150 + 134 * np.cos(a), 200 - 116 * np.sin(a)) for a in np.linspace(0, np.pi, 20)]
    m = p.shape([(16, 330), (284, 330)] + dome, PANE, side=18, rough=0.01)
    for k in range(7):
        x = 16 + 268 * k / 6
        y = 200 - 116 * np.sqrt(max(0, 1 - ((x - 150) / 134) ** 2))
        p.line([(x, 330), (x, y)], (0.24, 0.40, 0.38), 4)
    for y in (200, 262, 146):
        w = 134 if y >= 200 else 134 * np.sqrt(1 - ((200 - y) / 116) ** 2)
        p.line([(150 - w, y), (150 + w, y)], (0.24, 0.40, 0.38), 4)
    p.arch(150, 330, 50, 76, (0.20, 0.32, 0.30), frame=(0.32, 0.52, 0.46), thick=5)
    for x, y in ((60, 300), (238, 296), (212, 312)):
        crown_of(p, x, y, 22, int(x))
    p.done(B13 + "house0.png")
    p = Pic(280, 400, 911)                                              # a stair, and the tree that grew out of it
    p.line([(196, 190), (190, 120), (200, 70)], BARK, 16)
    p.line([(192, 128), (160, 92)], BARK, 9)
    crown_of(p, 196, 66, 62, 3)
    crown_of(p, 140, 96, 30, 4, c3(LEAF, 1.1))
    for k in range(8):
        x = 8 + k * 31
        y = 372 - k * 26
        p.shape([(x, 400), (x, y), (272, y), (272, 400)], c3(STEP, 0.88 + 0.03 * k), side=10, rough=0.02)
        p.shape([(x - 5, y), (x + 34, y), (x + 34, y + 8), (x - 5, y + 8)], c3(STEP, 1.12), side=3, rim=0.5)
    for x, y in ((224, 214), (240, 260), (212, 300)):
        p.line([(196, 190), (x, y - 24), (x, y)], BARK, 6)
    p.done(B13 + "house1.png")
    p = Pic(260, 300, 912)                                              # an arch of flowers with a door in it
    p.shape([(22, 300), (30, 120), (80, 40), (180, 40), (230, 120), (238, 300), (196, 300), (190, 136), (160, 88), (100, 88), (70, 136), (64, 300)], MOSS, side=16, rough=0.05)
    p.shape([(70, 300), (72, 140), (102, 92), (158, 92), (188, 140), (190, 300)], (0.62, 0.48, 0.38), side=14, rough=0.02)
    for x in (100, 130, 160):
        p.line([(x, 98), (x, 300)], (0.40, 0.29, 0.25), 3)
    p.shape(ring(172, 212, 6), (0.95, 0.80, 0.45), rim=0.5)
    rng = np.random.default_rng(8)
    for k, (x, y) in enumerate(((34, 250), (46, 176), (40, 118), (72, 72), (112, 50), (156, 52), (196, 80), (222, 128), (216, 190), (224, 262))):
        col = (PETAL, (0.98, 0.80, 0.48), (0.72, 0.62, 0.92))[k % 3]
        for a in np.arange(0, 6.2, 2 * np.pi / 5):
            p.shape(ring(x + np.cos(a) * 9, y + np.sin(a) * 9, 7), col, rim=0.4)
        p.shape(ring(x, y, 5), (1.0, 0.92, 0.66), rim=0)
    p.done(B13 + "house2.png")
    p = Pic(300, 250, 913)                                              # a root arched over the way, lamps of flowers on it
    outer = [(150 + 140 * np.cos(a), 250 - 214 * np.sin(a)) for a in np.linspace(0, np.pi, 22)]
    inner = [(150 + 96 * np.cos(a), 250 - 164 * np.sin(a)) for a in np.linspace(np.pi, 0, 22)]
    m = p.shape(outer + inner, BARK, side=16, rough=0.05)
    for d in (108, 122):
        p.line([(150 + d * np.cos(a), 250 - (d * 1.22 + 46) * np.sin(a)) for a in np.linspace(0.1, 3.0, 24)], c3(BARK, 0.66), 2.6, 0.9, m)
    for x, y, h in ((92, 112, 40), (150, 86, 54), (210, 112, 34)):
        p.line([(x, y), (x, y + h)], c3(MOSS, 0.9), 3.5)
        p.shape([(x - 13, y + h + 20), (x - 9, y + h), (x + 9, y + h), (x + 13, y + h + 20), (x, y + h + 14)], (1.0, 0.86, 0.52), rim=0.4)
    for x, y in ((40, 86), (262, 96), (152, 36)):
        crown_of(p, x, y, 24, int(x) + 5)
    p.done(B13 + "house3.png")

    for name, col in (("crown", LEAF), ("crown_shy", (0.58, 0.44, 0.78))):
        p = Pic(104, 26, 920)                                           # a plant's crown: a leaf flat enough to stand on
        m = p.shape([(2, 7), (18, 3), (52, 5), (86, 3), (102, 7), (92, 17), (70, 23), (52, 25), (34, 23), (12, 17)], col, side=6, rough=0.02)
        p.line([(6, 7), (98, 7)], c3(col, 1.5), 2.4, 1.0, m)
        for x in (26, 40, 64, 78):
            p.line([(52, 24), (x, 8)], c3(col, 0.68), 1.8, 0.9, m)
        p.done(B13 + name + ".png")
    p = Pic(64, 18, 921)
    p.shape([(2, 6), (32, 3), (62, 6), (48, 14), (32, 16), (16, 14)], (0.78, 0.86, 0.50), side=4, rough=0.03)
    p.done(B13 + "leaf.png")
    for name in ("bud", "bud_open"):
        p = Pic(62, 70, 922)
        p.shape([(29, 70), (28, 44), (34, 44), (34, 70)], LEAF, side=3)
        p.shape([(31, 62), (12, 50), (8, 58), (20, 66)], LEAF, side=3)
        if name == "bud":
            p.shape([(31, 4), (44, 20), (46, 36), (31, 48), (16, 36), (18, 20)], PETAL, side=8, rough=0.03)
            p.line([(31, 6), (26, 24), (31, 46)], c3(PETAL, 0.68), 2.2)
            p.shape([(14, 36), (31, 44), (48, 36), (40, 50), (22, 50)], LEAF, side=4)
        else:
            for a in np.arange(0.3, 6.2, 2 * np.pi / 7):
                p.shape(ring(31 + np.cos(a) * 16, 27 + np.sin(a) * 15, 10), PETAL, side=4, rim=0.5)
            p.shape(ring(31, 27, 9), (1.0, 0.92, 0.60), rim=0.3)
        p.done(B13 + name + ".png")

    p = Pic(260, 170, 930)                                              # the seat: a bench grown out of one root, nobody on it
    p.shape([(24, 20), (60, 6), (200, 6), (236, 20), (230, 78), (30, 78)], BARK, side=14, rough=0.04)
    for x in (72, 108, 146, 184):
        p.shape([(x, 16), (x + 14, 16), (x + 13, 72), (x + 1, 72)], (0.20, 0.27, 0.26), rim=0)
    p.shape([(12, 92), (248, 92), (240, 110), (20, 110)], c3(BARK, 1.2), side=8, rough=0.03)
    for x, s in ((36, -1), (218, 1)):
        p.shape([(x - 10, 108), (x + 10, 108), (x + 8 + s * 10, 150), (x + s * 24 + 6, 170), (x + s * 24 - 14, 170), (x - 6 + s * 4, 146)], BARK, side=8)
    for x, y in ((26, 24), (236, 26), (212, 8)):
        crown_of(p, x, y, 13, int(x))
    p.done(B13 + "seat.png")
    p = Pic(60, 76, 931)                                                # a lamp
    p.shape([(16, 76), (20, 68), (40, 68), (44, 76)], (0.50, 0.42, 0.36), side=5)
    p.shape([(17, 68), (14, 34), (46, 34), (43, 68)], (1.0, 0.88, 0.56), side=6)
    p.line([(30, 34), (30, 68)], (0.24, 0.20, 0.20), 3)
    p.shape([(10, 34), (30, 16), (50, 34)], (0.50, 0.42, 0.36), side=6)
    p.line(ring(30, 10, 7), (0.30, 0.25, 0.24), 3.5)
    p.done(B13 + "lamp.png")
    p = Pic(60, 76, 932)                                                # a cup gone cold, on a stool of its own
    p.shape([(8, 48), (52, 48), (50, 56), (10, 56)], BARK, side=5)
    p.shape([(14, 56), (20, 56), (16, 76), (9, 76)], BARK, side=2)
    p.shape([(40, 56), (46, 56), (51, 76), (44, 76)], BARK, side=2)
    p.line(ring(42, 34, 8), (0.86, 0.90, 0.84), 5)
    p.shape([(16, 22), (42, 22), (39, 48), (20, 48)], (0.86, 0.90, 0.84), side=6)
    p.shape([(16, 22), (42, 22), (40, 27), (18, 27)], (0.42, 0.30, 0.26), rim=0)
    p.done(B13 + "cup.png")
    p = Pic(72, 60, 933)                                                # a shut book, a ribbon in it
    p.shape([(4, 40), (62, 40), (68, 46), (68, 58), (8, 58)], (0.42, 0.52, 0.66), side=7)
    p.shape([(10, 48), (66, 48), (66, 54), (10, 54)], (0.94, 0.90, 0.78), rim=0)
    p.shape([(6, 24), (58, 20), (66, 27), (64, 40), (10, 42)], PETAL, side=7)
    p.shape([(12, 32), (62, 28), (62, 35), (13, 38)], (0.94, 0.90, 0.78), rim=0)
    p.line([(44, 38), (46, 52)], (0.95, 0.78, 0.40), 4)
    p.done(B13 + "tome.png")
    p = Pic(70, 70, 934)                                                # a case, never opened
    p.line([(24, 20), (24, 8), (46, 8), (46, 20)], (0.28, 0.21, 0.20), 5)
    p.shape([(4, 20), (66, 20), (66, 70), (4, 70)], (0.66, 0.46, 0.34), side=10, rough=0.02)
    for x in (18, 46):
        p.shape([(x, 20), (x + 7, 20), (x + 7, 70), (x, 70)], (0.40, 0.29, 0.26), side=2)
    p.shape([(29, 38), (41, 38), (41, 48), (29, 48)], (0.95, 0.80, 0.45), side=3)
    p.done(B13 + "case.png")
    p = Pic(64, 80, 935)                                                # a pot whose flower still stands
    p.line([(32, 48), (30, 22)], LEAF, 4)
    p.shape([(31, 40), (48, 28), (52, 38)], LEAF, side=3)
    for a in np.arange(0, 6.2, 2 * np.pi / 5):
        p.shape(ring(30 + np.cos(a) * 9, 17 + np.sin(a) * 9, 7), (0.98, 0.80, 0.48), rim=0.5)
    p.shape(ring(30, 17, 5), (0.60, 0.36, 0.26), rim=0)
    p.shape([(12, 46), (52, 46), (50, 56), (14, 56)], (0.80, 0.50, 0.38), side=6)
    p.shape([(15, 56), (49, 56), (44, 80), (20, 80)], (0.80, 0.50, 0.38), side=8)
    p.done(B13 + "pot.png")
    p = Pic(64, 76, 936)                                                # a watch hung on a peg
    p.shape([(28, 76), (29, 6), (35, 6), (36, 76)], BARK, side=3)
    p.shape([(16, 76), (19, 70), (45, 70), (48, 76)], BARK, side=4)
    p.line([(32, 8), (44, 16), (40, 28)], (0.95, 0.80, 0.45), 3)
    p.shape(ring(36, 44, 17), (0.95, 0.80, 0.45), side=6)
    p.shape(ring(36, 44, 12), (0.96, 0.95, 0.86), rim=0)
    p.line([(36, 36), (36, 44), (42, 47)], (0.20, 0.18, 0.22), 2.6)
    p.done(B13 + "watch.png")

# --- book 14: the child who does not sleep ----------------------------------------------------------------------

B14 = "worlds/books/sleepless_child/art/"
HONEY = (0.96, 0.76, 0.42)
CORAL = (0.90, 0.46, 0.42)
DUSKY = (0.42, 0.40, 0.66)
MINT = (0.52, 0.76, 0.66)
MAPLE = (0.70, 0.48, 0.36)
CREAM = (0.96, 0.90, 0.78)


def sleepless_child():
    def earth(p):                                                       # a chest of toy blocks, packed to its brim
        p.lay(np.ones(p.a.shape, np.float32), (0.13, 0.11, 0.19))
        rng = np.random.default_rng(14)
        cols = [(0.34, 0.24, 0.30), (0.26, 0.26, 0.40), (0.38, 0.29, 0.27), (0.24, 0.31, 0.36), (0.33, 0.25, 0.38)]
        for r in range(4):
            for k in range(4):
                x, y = k * 64 + (r % 2) * 32, r * 64
                col = c3(cols[(r * 3 + k * 2) % 5], rng.uniform(0.92, 1.08))
                for d in (0, -256):
                    q = [(x + d + 3, y + 3), (x + d + 61, y + 3), (x + d + 61, y + 61), (x + d + 3, y + 61)]
                    p.lay(p.mask(q), col)
                    p.line(q + q[:1], c3(col, 0.62), 2.4)
                    p.line([(x + d + 6, y + 6), (x + d + 58, y + 6)], c3(col, 1.4), 1.8)
                    cx, cy = x + d + 32, y + 32
                    n = (r + k) % 4                                      # a shape cut in each
                    m = [ring(cx, cy, 13), [(cx, cy - 15), (cx + 15, cy + 11), (cx - 15, cy + 11)], [(cx - 12, cy - 12), (cx + 12, cy - 12), (cx + 12, cy + 12), (cx - 12, cy + 12)],
                         [(cx + (16 if j % 2 == 0 else 7) * np.sin(j * np.pi / 5), cy - (16 if j % 2 == 0 else 7) * np.cos(j * np.pi / 5)) for j in range(10)]][n]
                    p.lay(p.mask(m), c3(col, 0.76))
    tile(256, 256, B14 + "earth.png", earth, 1401)

    def slab(p):                                                        # night wallpaper: stripes, small moons and stars
        p.lay(np.ones(p.a.shape, np.float32), (0.20, 0.18, 0.31))
        for k in range(0, 256, 64):
            p.lay(p.mask([(k, 0), (k + 32, 0), (k + 32, 256), (k, 256)]), (0.23, 0.21, 0.35))
            p.line([(k, 0), (k, 256)], (0.32, 0.28, 0.42), 1.4)
        for r in range(4):
            for k in range(4):
                x, y = k * 64 + 16, r * 64 + (32 if k % 2 else 0) + 16
                if (r + k) % 3 == 0:
                    p.lay(p.mask(ring(x, y, 8)), (0.46, 0.40, 0.44))
                    p.lay(p.mask(ring(x + 4, y - 2, 7)), (0.23, 0.21, 0.35))
                else:
                    p.lay(p.mask([(x + (6 if j % 2 == 0 else 2.4) * np.sin(j * np.pi / 4), y - (6 if j % 2 == 0 else 2.4) * np.cos(j * np.pi / 4)) for j in range(8)]), (0.44, 0.38, 0.44))
    tile(256, 256, B14 + "slab.png", slab, 1402)
    curb(B14 + "ground.png", (0.72, 0.42, 0.42), 64, 1403)

    def deck(p):                                                        # a long pale block, its ends rounded by hands
        p.lay(np.ones(p.a.shape, np.float32), (0.86, 0.80, 0.74))
        p.lay(p.mask([(0, 10), (100, 10), (100, 16), (0, 16)]), (0.58, 0.52, 0.52))
        for x in (25, 50, 75):
            p.lay(p.mask(ring(x, 6, 2.4)), (0.56, 0.50, 0.50))
        p.line([(0, 1), (100, 1)], (1.0, 0.97, 0.88), 1.8)
        p.line([(0, 15), (100, 15)], (0.20, 0.17, 0.24), 2)
        for x in (0.6, 99.4):
            p.line([(x, 0), (x, 16)], (0.30, 0.25, 0.32), 2)
    tile(100, 16, B14 + "deck.png", deck, 1404)

    def far(put, fill, rng, W, H):                                      # a window as wide as a town, hills of blanket under it
        x0, x1, y0, y1 = 0.10, 0.42, 0.10, 0.74
        put(fill([(x0 * W, y1 * H), (x0 * W, y0 * H), (x1 * W, y0 * H), (x1 * W, y1 * H)]), np.array((0.30, 0.34, 0.58)))
        for k in range(26):
            x, y, r = rng.uniform(x0 + 0.01, x1 - 0.01), rng.uniform(y0 + 0.03, y1 - 0.2), rng.uniform(1.2, 3.0)
            put(fill(ring(x * W, y * H, r)), np.array((0.95, 0.90, 0.78)))
        for q in ((x0 - 0.008, x0 + 0.004), (x1 - 0.004, x1 + 0.008), ((x0 + x1) / 2 - 0.004, (x0 + x1) / 2 + 0.004)):
            put(fill([(q[0] * W, (y1 + 0.02) * H), (q[0] * W, y0 * H), (q[1] * W, y0 * H), (q[1] * W, (y1 + 0.02) * H)]), np.array((0.42, 0.32, 0.44)))
        for y in (y0, 0.42, y1):
            put(fill([((x0 - 0.012) * W, y * H), ((x1 + 0.012) * W, y * H), ((x1 + 0.012) * W, (y + 0.02) * H), ((x0 - 0.012) * W, (y + 0.02) * H)]), np.array((0.42, 0.32, 0.44)))
        for s, e in ((x0 - 0.05, x0 + 0.03), (x1 - 0.03, x1 + 0.05)):      # its curtains
            put(fill([(s * W, 0), (e * W, 0), ((e - 0.012) * W, 0.4 * H), (e * W, 0.84 * H), (s * W, 0.84 * H)]), np.array((0.46, 0.27, 0.40)))
            for k in range(1, 4):
                x = s + (e - s) * k / 4
                put(fill([(x * W, 0), (x * W + 4, 0), (x * W + 3, 0.84 * H), (x * W, 0.84 * H)]), np.array((0.36, 0.21, 0.34)))
        for x, d, r in ((0.54, 0.20, 0.016), (0.72, 0.36, 0.012), (0.86, 0.16, 0.014), (0.95, 0.30, 0.018)):  # stars hung by threads
            put(fill([(x * W - 1, 0), (x * W + 1, 0), (x * W + 1, d * H), (x * W - 1, d * H)]), np.array((0.62, 0.52, 0.58)))
            put(fill([(x * W + (r if j % 2 == 0 else r * 0.45) * W * np.sin(j * np.pi / 5), d * H - (r if j % 2 == 0 else r * 0.45) * W * np.cos(j * np.pi / 5)) for j in range(10)]), np.array((0.98, 0.82, 0.52)))
        for y, col, seed in ((0.80, (0.42, 0.33, 0.52), 1), (0.90, (0.33, 0.27, 0.45), 2)):
            r2 = np.random.default_rng(seed)
            xs = np.linspace(0, 1, 60)
            hs = y - 0.05 * np.abs(np.sin(xs * np.pi * (4 + seed))) - 0.015 * np.sin(xs * 2 * np.pi * 3)
            put(fill([(0, H), *[(x * W, h * H) for x, h in zip(xs, hs)], (W, H)]), np.array(col))
            for k in range(24):
                x = r2.uniform(0.01, 0.98)
                h = np.interp(x, xs, hs) + r2.uniform(0.02, 0.09)
                put(fill([(x * W, h * H), ((x + 0.012) * W, (h + 0.004) * H), ((x + 0.012) * W, (h + 0.010) * H), (x * W, (h + 0.006) * H)]), np.array(col) * 1.22)
    sky(B14 + "sky.png", [(0.17, 0.16, 0.35), (0.42, 0.32, 0.50), (0.94, 0.66, 0.50)], (1240, 230, 78), (1.0, 0.93, 0.74), (0.36, 0.30, 0.50), (0.72, 0.54, 0.62), 1406, far)

    def star(p, x, y, r, col, **k):
        return p.shape([(x + (r if j % 2 == 0 else r * 0.46) * np.sin(j * np.pi / 5), y - (r if j % 2 == 0 else r * 0.46) * np.cos(j * np.pi / 5)) for j in range(10)], col, **k)

    p = Pic(280, 330, 1410)                                             # a tower of blocks nobody has knocked over yet
    for x, y, w, h, col in ((20, 236, 116, 94, CORAL), (144, 244, 112, 86, DUSKY), (46, 150, 100, 86, HONEY), (150, 168, 84, 76, MINT), (84, 74, 92, 76, DUSKY)):
        m = p.shape([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], col, side=16, rough=0.02)
        p.line([(x + 9, y + 9), (x + w - 9, y + 9), (x + w - 9, y + h - 9), (x + 9, y + h - 9), (x + 9, y + 9)], c3(col, 0.72), 3, 0.9, m)
    p.shape(ring(78, 284, 22), c3(CORAL, 1.25), side=6)
    p.shape([(200, 262), (226, 306), (174, 306)], c3(DUSKY, 1.35), side=6)
    p.arch(96, 236, 34, 50, (0.24, 0.17, 0.22), frame=c3(HONEY, 0.7), thick=4)
    star(p, 192, 206, 22, CREAM, side=5)
    p.shape(ring(130, 112, 22), (1.0, 0.86, 0.52), side=6)
    p.shape([(76, 76), (130, 14), (184, 76)], CORAL, side=12, rough=0.03)
    p.done(B14 + "house0.png")
    p = Pic(290, 400, 1411)                                             # books stood on end, a ladder and small lit windows
    for k, (x, w, h, col) in enumerate(((10, 58, 300, DUSKY), (70, 46, 356, CORAL), (118, 66, 324, MINT), (186, 40, 380, HONEY), (228, 54, 286, MAPLE))):
        m = p.shape([(x, 400), (x, 400 - h), (x + w, 400 - h), (x + w, 400)], col, side=12, rough=0.02)
        for y in (400 - h + 22, 400 - h + 34, 366):
            p.line([(x + 3, y), (x + w - 3, y)], c3(col, 1.4), 4, 0.9, m)
        p.arch(x + w / 2, 400 - h + 110, w * 0.42, 40, (1.0, 0.84, 0.50), frame=c3(col, 0.6), thick=4)
    for x in (132, 168):
        p.line([(x, 400), (x + 6, 200)], MAPLE, 6)
    for y in range(218, 396, 24):
        p.line([(134 + (400 - y) * 0.03, y), (168 + (400 - y) * 0.03, y)], MAPLE, 5)
    p.done(B14 + "house1.png")
    p = Pic(320, 290, 1412)                                             # a tent of bed sheets, a lamp lit in it
    m = p.shape([(12, 290), (150, 26), (168, 26), (308, 290)], (0.62, 0.50, 0.72), side=26, rough=0.03)
    for a, b in ((56, 118), (106, 140), (214, 178), (264, 200)):
        p.line([(a, 290), (b, 80)], (0.48, 0.38, 0.60), 4, 0.9, m)
    p.shape([(108, 290), (156, 92), (164, 92), (214, 290)], (1.0, 0.78, 0.46), rim=0.6)
    p.shape([(108, 290), (154, 100), (140, 214), (132, 290)], (0.78, 0.66, 0.84), side=8)
    p.shape(ring(166, 250, 15), (1.0, 0.95, 0.74), rim=0)
    p.line([(159, 28), (159, 4)], MAPLE, 6)
    p.shape([(160, 4), (194, 12), (160, 22)], CORAL, side=4)
    for x, y, r in ((64, 236, 10), (92, 180, 9), (246, 220, 10), (222, 160, 8), (278, 266, 9)):
        star(p, x, y, r, HONEY, rim=0.4)
    p.done(B14 + "house2.png")
    p = Pic(280, 280, 1413)                                             # a house for dolls, its front open and nobody in
    p.shape([(26, 280), (26, 104), (254, 104), (254, 280)], c3(CREAM, 0.86), side=16, rough=0.02)
    p.shape([(8, 108), (140, 10), (272, 108)], CORAL, side=18, rough=0.03)
    p.shape(ring(140, 70, 17), (1.0, 0.86, 0.52), side=4)
    for x, y, col in ((40, 118, DUSKY), (146, 118, MINT), (40, 200, HONEY), (146, 200, (0.56, 0.42, 0.62))):
        p.shape([(x, y), (x + 94, y), (x + 94, y + 70), (x, y + 70)], c3(col, 0.62), side=5)
    p.shape([(54, 176), (110, 176), (110, 188), (54, 188)], CREAM, side=3)
    p.shape([(176, 188), (180, 150), (212, 150), (216, 188)], MAPLE, side=5)
    p.line([(88, 200), (88, 222)], (0.2, 0.16, 0.22), 2.5)
    p.shape([(74, 236), (82, 222), (94, 222), (102, 236)], (1.0, 0.90, 0.60), side=3)
    p.arch(194, 270, 32, 52, (0.24, 0.17, 0.22), frame=MAPLE, thick=4)
    p.done(B14 + "house3.png")

    for name in ("child", "child_asleep"):                              # a small light with a blanket round it, awake or not
        p = Pic(84, 96, 1420)
        for r, a in ((40, 0.16), (33, 0.22)):
            p.glow(42, 44, r, (1.0, 0.86, 0.55), a)
        p.shape([(42, 6), (50, 18), (62, 30), (66, 48), (62, 74), (42, 84), (22, 74), (18, 48), (24, 32), (38, 22)], (1.0, 0.91, 0.62), side=9, rough=0.03)
        p.shape([(16, 56), (30, 62), (42, 64), (56, 62), (68, 55), (76, 92), (58, 96), (42, 93), (24, 96), (8, 92)], (0.44, 0.50, 0.78), side=10, rough=0.04)
        for x, y in ((24, 78), (42, 80), (60, 77)):
            star(p, x, y, 5, HONEY, rim=0, ink=0.6)
        if name == "child":
            for x in (33, 51):
                p.shape(ring(x, 45, 5.4, ry=7), (0.16, 0.12, 0.22), rim=0)
                p.lay(p.mask(ring(x + 1.6, 42, 1.9)), (1, 1, 1))
        else:
            for x in (33, 51):
                p.line([(x - 6, 45), (x, 49), (x + 6, 45)], (0.30, 0.20, 0.26), 2.8)
        p.done(B14 + name + ".png")

    p = Pic(64, 64, 1430)                                               # the six toys
    m = p.shape(ring(32, 32, 28), CORAL, side=9, rough=0.02)
    p.lay(p.mask([(4, 24), (60, 18), (62, 32), (4, 38)]) * m, CREAM)
    star(p, 32, 29, 11, HONEY, side=2)
    p.done(B14 + "ball.png")
    p = Pic(70, 70, 1431)
    p.line([(35, 48), (35, 5)], MAPLE, 4)
    p.shape([(38, 8), (62, 42), (38, 42)], (0.48, 0.72, 0.92), side=6)
    p.shape([(32, 14), (32, 42), (14, 42)], CREAM, side=4)
    p.shape([(5, 47), (65, 47), (54, 66), (16, 66)], MAPLE, side=8)
    p.done(B14 + "boat.png")
    p = Pic(64, 76, 1432)
    p.shape([(32, 2), (56, 26), (32, 54), (8, 26)], (0.56, 0.80, 0.46), side=8, rough=0.02)
    p.line([(32, 4), (32, 52)], (0.30, 0.44, 0.28), 2.5)
    p.line([(10, 26), (54, 26)], (0.30, 0.44, 0.28), 2.5)
    p.line([(32, 54), (40, 62), (30, 68), (36, 75)], CREAM, 2.5)
    p.shape([(28, 60), (38, 66), (30, 71)], CORAL, rim=0.3)
    p.done(B14 + "kite.png")
    p = Pic(70, 66, 1433)
    p.shape([(8, 20), (62, 20), (58, 62), (12, 62)], HONEY, side=9)
    for a, b in ((12, 24), (24, 36), (36, 48), (48, 60)):
        p.line([(a, 24), (b, 58), (b, 24)], (0.56, 0.34, 0.28), 2.4)
    p.shape(ring(35, 19, 28, ry=8), CREAM, side=3)
    p.line([(20, 14), (44, 2)], MAPLE, 4)
    p.line([(52, 14), (30, 4)], MAPLE, 4)
    p.done(B14 + "drum.png")
    p = Pic(66, 66, 1434)
    star(p, 33, 35, 30, (0.78, 0.62, 0.94), side=7, rough=0.02)
    p.line([(33, 6), (33, 0)], CREAM, 2.5)
    p.shape(ring(33, 35, 7), CREAM, rim=0.3)
    p.done(B14 + "star.png")
    p = Pic(62, 70, 1435)
    p.line(ring(31, 9, 6), MAPLE, 3.5)
    p.shape([(24, 14), (38, 14), (48, 30), (50, 48), (58, 57), (4, 57), (12, 48), (14, 30)], (0.46, 0.82, 0.78), side=9, rough=0.02)
    p.line([(13, 46), (49, 46)], CREAM, 3)
    p.shape(ring(31, 61, 6), HONEY, side=2)
    p.done(B14 + "bell.png")

    p = Pic(64, 70, 1436)                                               # a wind-up key on its box
    p.shape([(12, 40), (52, 40), (56, 70), (8, 70)], DUSKY, side=8)
    p.line([(32, 42), (32, 24)], HONEY, 6)
    for x in (20, 44):
        p.shape(ring(x, 15, 12, ry=10), HONEY, side=4)
        p.shape(ring(x, 15, 5), (0.20, 0.16, 0.26), rim=0)
    p.done(B14 + "crank.png")
    p = Pic(250, 130, 1437)                                             # the bed, its blanket turned back
    p.shape([(8, 130), (8, 22), (20, 10), (32, 22), (32, 130)], MAPLE, side=8)
    p.shape([(218, 130), (218, 50), (230, 40), (242, 50), (242, 130)], MAPLE, side=8)
    p.shape([(30, 84), (222, 84), (222, 112), (30, 112)], c3(MAPLE, 0.9), side=8)
    p.shape([(34, 60), (90, 56), (96, 84), (34, 86)], CREAM, side=8, rough=0.05)
    m = p.shape([(86, 66), (128, 56), (176, 62), (220, 58), (226, 104), (84, 104)], (0.40, 0.46, 0.74), side=12, rough=0.04)
    p.line([(88, 74), (130, 66), (176, 71), (220, 67)], CREAM, 5, 1.0, m)
    for x, y in ((112, 88), (146, 84), (180, 90), (208, 84)):
        star(p, x, y, 7, HONEY, rim=0.3)
    p.done(B14 + "bed.png")

# --- book 15: the seven doors ----------------------------------------------------------------------------------

B15 = "worlds/books/seven_doors/art/"
MAHOGANY = (0.44, 0.24, 0.18)
BRASS = (0.90, 0.68, 0.36)
CARPET = (0.62, 0.17, 0.18)
IVORY = (0.93, 0.87, 0.75)
DYES = ((0.84, 0.30, 0.26), (0.34, 0.52, 0.86), (0.38, 0.68, 0.40))


def seven_doors():
    def rect(x, y, w, h):
        return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]

    def earth(p):                                                       # parquet laid in herringbone, one floor over another
        p.lay(np.ones(p.a.shape, np.float32), (0.16, 0.10, 0.09))
        rng = np.random.default_rng(15)
        for r in range(-1, 9):
            for k in range(-1, 5):
                x, y = k * 64, r * 32
                for s, q in ((0, [(x + 1, y + 32), (x + 32, y + 1), (x + 32, y + 31), (x + 1, y + 62)]), (1, [(x + 33, y + 1), (x + 63, y + 32), (x + 63, y + 62), (x + 33, y + 31)])):
                    t = np.random.default_rng((r % 8) * 40 + (k % 4) * 3 + s).uniform(0.85, 1.12)
                    p.lay(p.mask(q), c3((0.29, 0.18, 0.15) if s else (0.25, 0.155, 0.13), t))
    tile(256, 256, B15 + "earth.png", earth, 1501)

    def slab(p):                                                        # panelled wood under dark damask
        p.lay(np.ones(p.a.shape, np.float32), (0.27, 0.15, 0.14))
        for r in range(4):
            for k in range(4):
                x, y = k * 64 + (32 if r % 2 else 0), r * 64 + 32
                for d in (0, -256):
                    for a in (0, np.pi / 2, np.pi, -np.pi / 2):
                        q = [(x + d + 17 * np.cos(a), y + 21 * np.sin(a)), (x + d + 7 * np.cos(a + 0.8), y + 8 * np.sin(a + 0.8)), (x + d, y), (x + d + 7 * np.cos(a - 0.8), y + 8 * np.sin(a - 0.8))]
                        p.lay(p.mask(q), (0.33, 0.19, 0.17))
                    p.lay(p.mask(ring(x + d, y, 3)), (0.44, 0.29, 0.21))
        for x in (0, 128):
            p.lay(p.mask(rect(x, 0, 9, 256)), (0.21, 0.12, 0.11))
            p.line([(x + 9, 0), (x + 9, 256)], (0.42, 0.26, 0.20), 1.6)
    tile(256, 256, B15 + "slab.png", slab, 1502)

    def ground(p):                                                      # the red runner with its woven border
        p.lay(np.ones(p.a.shape, np.float32), CARPET)
        p.line([(0, 1), (256, 1)], (0.98, 0.72, 0.46), 2.4)
        p.line([(0, 5), (256, 5)], BRASS, 1.8)
        p.line([(0, 14), (256, 14)], (0.24, 0.08, 0.09), 4)
        for k in range(16):
            x = 8 + k * 16
            p.lay(p.mask([(x, 7), (x + 5, 10), (x, 13), (x - 5, 10)]), (0.88, 0.62, 0.36) if k % 2 else (0.36, 0.09, 0.11))
    tile(256, 16, B15 + "ground.png", ground, 1503)

    def deck(p):                                                        # a polished shelf edge
        p.lay(np.ones(p.a.shape, np.float32), (0.72, 0.47, 0.32))
        p.lay(p.mask(rect(0, 9, 100, 7)), (0.48, 0.28, 0.21))
        for x in (0, 50):
            p.line([(x + 1, 0), (x + 1, 16)], (0.30, 0.17, 0.14), 2)
            p.lay(p.mask(ring(x + 25, 6, 2.6)), BRASS)
        p.line([(0, 1), (100, 1)], (1.0, 0.86, 0.60), 1.8)
        p.line([(0, 15), (100, 15)], (0.20, 0.11, 0.11), 2)
    tile(100, 16, B15 + "deck.png", deck, 1504)

    def far(put, fill, rng, W, H):                                      # a corridor running away, frame within frame, each its own light
        def frame(cx, cy, w, h, col):
            top = [(cx + w / 2 * np.cos(a), cy - h * 0.62 - h * 0.38 * np.sin(a)) for a in np.linspace(0, np.pi, 26)]
            put(fill([(x * W, y * H) for x, y in [(cx + w / 2, cy), *top, (cx - w / 2, cy)]]), np.array(col))
        for cx, k in ((0.24, 0.8), (0.70, 1.0)):
            n = 8
            for i in range(n):
                f = (1 - i / n) ** 1.25
                a = i / (n - 1)
                dark = np.array((0.30, 0.15, 0.14)) * (1 - a) + np.array((0.86, 0.56, 0.36)) * a
                frame(cx, 0.60 + 0.24 * f, 0.36 * k * f + 0.012, 0.84 * k * f + 0.03, dark * 0.72)
                frame(cx, 0.60 + 0.24 * f, 0.33 * k * f + 0.010, 0.80 * k * f + 0.03, dark)
            put(fill([((cx - 0.075 * k) * W, 0.84 * H), ((cx + 0.075 * k) * W, 0.84 * H), ((cx + 0.004) * W, 0.61 * H), ((cx - 0.004) * W, 0.61 * H)]), np.array((0.62, 0.20, 0.18)))
            for i in range(4):                                          # chandeliers, smaller and smaller
                f = (1 - i / 4.6) ** 1.6
                x, y, r = cx, 0.56 - 0.40 * k * f, 0.036 * k * f
                put(fill([((x - 0.0008) * W, (y - 0.12 * f) * H), ((x + 0.0008) * W, (y - 0.12 * f) * H), ((x + 0.0008) * W, y * H), ((x - 0.0008) * W, y * H)]), np.array((0.82, 0.60, 0.36)))
                put(fill([((x - r) * W, y * H), ((x + r) * W, y * H), ((x + r * 0.5) * W, (y + r * 0.9) * H), ((x - r * 0.5) * W, (y + r * 0.9) * H)]), np.array((0.90, 0.66, 0.36)))
                for j in range(5):
                    put(fill(ring((x + (j - 2) * r * 0.45) * W, (y - r * 0.35) * H, r * W * 0.15, ry=r * W * 0.28)), np.array((1.0, 0.93, 0.70)))
        put(fill([(0, 0.84 * H), (W, 0.84 * H), (W, H), (0, H)]), np.array((0.26, 0.13, 0.12)))
        for x in (0.02, 0.47, 0.93):                                    # tall pillars between
            put(fill([((x - 0.016) * W, 0), ((x + 0.016) * W, 0), ((x + 0.016) * W, H), ((x - 0.016) * W, H)]), np.array((0.40, 0.22, 0.18)))
            put(fill([((x - 0.012) * W, 0), ((x - 0.006) * W, 0), ((x - 0.006) * W, H), ((x - 0.012) * W, H)]), np.array((0.58, 0.36, 0.27)))
    sky(B15 + "sky.png", [(0.20, 0.10, 0.10), (0.27, 0.14, 0.13), (0.36, 0.19, 0.16)], (-900, 0, 10), (0.4, 0.2, 0.2), (0.27, 0.14, 0.13), (0.28, 0.145, 0.135), 1506, far)

    def leaf(p, x, y, w, h, col, knob=1):                               # a panelled door
        p.shape(rect(x, y, w, h), col, side=w * 0.12, rough=0.02)
        for a, b, c, d in ((0.16, 0.08, 0.68, 0.38), (0.16, 0.54, 0.68, 0.36)):
            q = rect(x + w * a, y + h * b, w * c, h * d)
            p.line(q + q[:1], c3(col, 0.62), max(1.6, w * 0.04))
        p.shape(ring(x + w * (0.86 if knob else 0.14), y + h * 0.52, w * 0.055), BRASS, rim=0.3)

    p = Pic(280, 330, 1510)                                             # an arch, and a corridor going away in it
    p.shape([(8, 330), (8, 60), (140, 6), (272, 60), (272, 330)], MAHOGANY, side=20, rough=0.02)
    for i, (w, col) in enumerate(((104, (0.24, 0.12, 0.12)), (80, (0.40, 0.21, 0.17)), (56, (0.60, 0.33, 0.22)), (32, (0.95, 0.70, 0.42)))):
        f = 330 - i * 26
        p.lay(p.mask([(140 - w, f)] + [(140 + w * np.cos(a), f - w * 1.35 - w * 0.75 * np.sin(a)) for a in np.linspace(np.pi, 0, 24)] + [(140 + w, f)]), col)
    p.lay(p.mask([(100, 330), (180, 330), (148, 252), (132, 252)]), CARPET)
    p.line([(140, 54), (140, 104)], BRASS, 3)
    p.shape([(112, 104), (168, 104), (154, 122), (126, 122)], BRASS, side=5)
    for x in (118, 133, 148, 163):
        p.shape(ring(x, 97, 3.4, ry=7), (1.0, 0.94, 0.70), rim=0)
    for x in (24, 256):
        p.shape(rect(x - 11, 74, 22, 256), c3(MAHOGANY, 1.25), side=7)
    p.done(B15 + "house0.png")
    p = Pic(300, 400, 1511)                                             # galleries one on another, a door in every bay
    p.shape(rect(6, 20, 288, 380), c3(MAHOGANY, 0.9), side=18, rough=0.02)
    for r in range(4):
        y = 34 + r * 92
        for k in range(3):
            x = 24 + k * 92
            p.lay(p.mask([(x, y + 78), (x, y + 24)] + [(x + 34 - 34 * np.cos(a), y + 24 - 20 * np.sin(a)) for a in np.linspace(0, np.pi, 14)] + [(x + 68, y + 78)]), (0.22, 0.12, 0.12))
            col = [(0.62, 0.26, 0.24), (0.30, 0.40, 0.56), (0.72, 0.52, 0.30), (0.34, 0.48, 0.38), (0.50, 0.36, 0.54)][(r * 3 + k * 2) % 5]
            leaf(p, x + 17, y + 24, 34, 54, col, k % 2)
        p.shape(rect(0, y + 78, 300, 9), c3(MAHOGANY, 1.5), side=3)
        for x in range(8, 296, 12):
            p.line([(x, y + 62), (x, y + 78)], BRASS, 2)
        p.line([(4, y + 62), (296, y + 62)], BRASS, 3)
    p.shape([(0, 22), (20, 4), (280, 4), (300, 22)], c3(MAHOGANY, 1.3), side=6)
    p.done(B15 + "house1.png")
    p = Pic(320, 300, 1512)                                             # a wide stair with the carpet down it, a clock over it
    p.shape(rect(20, 30, 280, 270), c3(MAHOGANY, 0.82), side=18, rough=0.02)
    p.shape([(160 + 62 * np.cos(a), 124 - 82 * np.sin(a)) for a in np.linspace(0, np.pi, 20)] + [(98, 200), (222, 200)], (0.98, 0.76, 0.46), rim=0.6)
    for x in (129, 160, 191):
        p.line([(x, 200), (x, 50)], MAHOGANY, 5)
    p.line([(100, 126), (220, 126)], MAHOGANY, 5)
    for i in range(7):
        y, w = 190 + i * 16, 70 + i * 22
        p.shape(rect(160 - w / 2 - 20, y, w + 40, 17), c3(IVORY, 0.72 + 0.03 * i), side=3)
        p.lay(p.mask(rect(160 - w * 0.30, y + 1, w * 0.60, 15)), c3(CARPET, 0.86 + 0.04 * i))
    for s in (-1, 1):
        p.line([(160 + s * 52, 170), (160 + s * 146, 276)], BRASS, 6)
        p.shape(ring(160 + s * 148, 268, 10), BRASS, side=3)
    p.done(B15 + "house2.png")
    p = Pic(300, 260, 1513)                                             # a curtain over a door, portraits with nothing in them
    p.shape(rect(6, 10, 288, 250), c3(MAHOGANY, 1.02), side=18, rough=0.02)
    leaf(p, 104, 76, 92, 184, (0.52, 0.36, 0.26))
    for s in (-1, 1):
        p.shape([(150, 26), (150 + s * 92, 26), (150 + s * 86, 150), (150 + s * 92, 260), (150 + s * 56, 260), (150 + s * 60, 140)], CARPET, side=10, rough=0.04)
        for k in (64, 76):
            p.line([(150 + s * k, 30), (150 + s * k, 256)], c3(CARPET, 0.66), 2.5, 0.8)
    p.shape(rect(44, 18, 212, 14), BRASS, side=4)
    for x, y in ((20, 60), (254, 60), (20, 130), (254, 130)):
        p.shape(rect(x, y, 28, 40), BRASS, side=3)
        p.lay(p.mask(rect(x + 5, y + 5, 18, 30)), IVORY)
    p.done(B15 + "house3.png")

    for name in ("door", "door_open"):                                  # pale, so that each telling colours its own
        p = Pic(100, 156, 1520)
        p.shape([(4, 156), (4, 36)] + [(50 - 46 * np.cos(a), 36 - 32 * np.sin(a)) for a in np.linspace(0, np.pi, 18)] + [(96, 156)], (0.70, 0.66, 0.62), side=8, rough=0.02)
        p.lay(p.mask([(16, 156), (16, 42)] + [(50 - 34 * np.cos(a), 42 - 24 * np.sin(a)) for a in np.linspace(0, np.pi, 18)] + [(84, 156)]), (1.0, 0.96, 0.84) if name == "door_open" else (0.16, 0.13, 0.14))
        if name == "door":
            leaf(p, 20, 48, 60, 108, (0.93, 0.90, 0.86))
        else:
            p.shape([(16, 156), (16, 44), (36, 56), (36, 150)], (0.86, 0.82, 0.78), side=5)
        p.done(B15 + name + ".png")

    p = Pic(80, 24, 1522)
    p.shape([(4, 0), (76, 0), (72, 9), (78, 24), (2, 24), (8, 9)], (0.80, 0.70, 0.60), side=8)
    p.done(B15 + "plinth.png")

    def mark(p, x, y, r, n):                                            # each dye has its mark too: a disc, a square, a triangle
        p.lay(p.mask([ring(x, y, r), rect(x - r, y - r, 2 * r, 2 * r), [(x, y - r * 1.2), (x + r * 1.15, y + r), (x - r * 1.15, y + r)]][n]), IVORY)
    for n, col in enumerate(DYES):
        p = Pic(56, 124, 1530)                                          # a standing clock
        p.shape([(6, 34), (28, 4), (50, 34)], c3(col, 0.84), side=6)
        p.shape(rect(8, 32, 40, 84), col, side=8, rough=0.02)
        p.shape(ring(28, 50, 14), IVORY, side=3)
        p.line([(28, 41), (28, 50), (35, 54)], (0.2, 0.14, 0.16), 2.6)
        p.shape(rect(2, 114, 52, 10), c3(col, 0.76), side=5)
        mark(p, 28, 90, 9, n)
        p.done(B15 + "clock_%d.png" % n)
        p = Pic(60, 124, 1531)                                          # a standing lamp
        p.line([(30, 50), (30, 116)], BRASS, 6)
        p.shape([(16, 6), (44, 6), (58, 56), (2, 56)], col, side=9, rough=0.02)
        p.shape([(12, 124), (18, 112), (42, 112), (48, 124)], BRASS, side=5)
        mark(p, 30, 34, 9, n)
        p.done(B15 + "lamp_%d.png" % n)
        p = Pic(76, 80, 1532)                                           # a round jar
        p.shape([(26, 4), (50, 4), (50, 18), (26, 18)], c3(col, 0.8), side=4)
        p.shape([(26, 16), (50, 16), (70, 36), (70, 56), (54, 80), (22, 80), (6, 56), (6, 36)], col, side=12, rough=0.02)
        mark(p, 38, 48, 11, n)
        p.done(B15 + "jar_%d.png" % n)
        p = Pic(100, 80, 1533)                                          # a chest
        p.shape([(8, 34), (14, 14), (30, 6), (70, 6), (86, 14), (92, 34)], c3(col, 0.86), side=9, rough=0.02)
        p.shape(rect(6, 32, 88, 48), col, side=11, rough=0.02)
        p.line([(6, 34), (94, 34)], BRASS, 5)
        for x in (18, 82):
            p.line([(x, 14), (x, 78)], BRASS, 4)
        mark(p, 50, 56, 11, n)
        p.done(B15 + "chest_%d.png" % n)
    GREY = (0.56, 0.52, 0.52)
    p = Pic(84, 104, 1540)                                              # something under a sheet, and nobody says what
    p.shape([(8, 104), (14, 40), (30, 10), (52, 6), (68, 30), (78, 104), (64, 98), (52, 104), (38, 97), (24, 104)], (0.80, 0.76, 0.86), side=14, rough=0.05)
    for a, b in ((30, 26), (46, 44), (60, 62)):
        p.line([(a, 24), (b, 92)], (0.60, 0.55, 0.68), 3)
    p.done(B15 + "covered.png")
    p = Pic(70, 20, 1541)
    p.shape(ring(35, 11, 28, ry=6), (0.36, 0.31, 0.36), rim=0.3)
    p.done(B15 + "nothing.png")
    p = Pic(48, 124, 1542)
    p.shape([(6, 124), (4, 30), (24, 4), (44, 30), (42, 124)], GREY, side=8, rough=0.05)
    p.done(B15 + "shade_tall.png")
    p = Pic(96, 68, 1543)
    p.shape([(4, 68), (8, 22), (30, 8), (66, 8), (88, 22), (92, 68)], GREY, side=10, rough=0.05)
    p.done(B15 + "shade_short.png")
    for name, col in (("cloth_red", DYES[0]), ("cloth_grey", (0.50, 0.50, 0.54))):
        p = Pic(80, 76, 1544)
        p.shape([(6, 76), (12, 30), (40, 6), (68, 30), (74, 76), (58, 68), (40, 76), (22, 68)], col, side=11, rough=0.04)
        p.line([(40, 12), (40, 68)], c3(col, 0.7), 3)
        if name == "cloth_red":
            mark(p, 40, 40, 9, 0)
        else:
            p.line([(30, 34), (50, 50)], IVORY, 4)
            p.line([(50, 34), (30, 50)], IVORY, 4)
        p.done(B15 + name + ".png")
    p = Pic(50, 80, 1545)                                               # a pot of dye on a stand
    p.line([(25, 44), (25, 74)], BRASS, 5)
    p.shape([(8, 80), (14, 70), (36, 70), (42, 80)], BRASS, side=4)
    p.shape([(4, 14), (46, 14), (40, 42), (10, 42)], IVORY, side=7)
    p.done(B15 + "dye.png")
    p = Pic(90, 124, 1546)                                              # the open book of what was told
    p.shape([(38, 124), (40, 50), (50, 50), (52, 124)], MAHOGANY, side=4)
    p.shape([(18, 124), (28, 112), (62, 112), (72, 124)], MAHOGANY, side=6)
    p.shape([(4, 48), (86, 48), (80, 60), (10, 60)], c3(MAHOGANY, 1.3), side=6)
    p.shape([(6, 46), (10, 18), (45, 26), (45, 50)], IVORY, side=3)
    p.shape([(84, 46), (80, 18), (45, 26), (45, 50)], c3(IVORY, 0.92), side=5)
    for k in range(3):
        p.line([(15, 27 + k * 6), (38, 32 + k * 6)], (0.40, 0.30, 0.28), 2)
        p.line([(52, 32 + k * 6), (75, 27 + k * 6)], (0.40, 0.30, 0.28), 2)
    p.done(B15 + "ledger.png")
    for name, col in (("lock", BRASS), ("lock_barred", (0.62, 0.34, 0.30))):
        p = Pic(72, 124, 1547)
        p.shape(rect(28, 78, 16, 46), MAHOGANY, side=5)
        p.line([(18, 44), (18, 26), (26, 12), (46, 12), (54, 26), (54, 44)], c3(col, 0.8), 8)
        p.shape([(6, 40), (66, 40), (62, 84), (10, 84)], col, side=10, rough=0.02)
        p.lay(p.mask(ring(36, 56, 7)), (0.16, 0.10, 0.12))
        p.lay(p.mask([(33, 58), (39, 58), (42, 76), (30, 76)]), (0.16, 0.10, 0.12))
        if name == "lock_barred":
            for a, b in (((2, 36), (70, 88)), ((70, 36), (2, 88))):
                p.line([a, b], (0.28, 0.20, 0.22), 7)
        p.done(B15 + name + ".png")
    p = Pic(190, 150, 1548)                                             # the manuscript on its desk
    p.shape(rect(20, 82, 150, 14), c3(MAHOGANY, 1.3), side=5)
    for x in (32, 146):
        p.shape(rect(x, 94, 14, 56), MAHOGANY, side=5)
    p.shape([(40, 82), (52, 40), (112, 34), (124, 82)], IVORY, side=5, rough=0.04)
    for k in range(5):
        p.line([(60 - k, 48 + k * 7), (106 + k, 45 + k * 7)], (0.36, 0.26, 0.26), 2.2)
    p.shape(rect(142, 60, 16, 22), (0.24, 0.20, 0.30), side=4)
    p.line([(148, 62), (166, 14)], IVORY, 4)
    p.shape(rect(26, 58, 7, 24), IVORY, side=2)
    p.shape(ring(29.5, 50, 5, ry=9), (1.0, 0.86, 0.50), rim=0)
    p.done(B15 + "script.png")
    for name in ("bolt_shut", "bolt_open"):
        p = Pic(92, 120, 1549)
        up = 0 if name == "bolt_open" else 16
        p.line([(24, 56), (24, 24 + up), (34, 10 + up), (58, 10 + up), (68, 24 + up)] + ([(68, 56)] if up else []), (0.66, 0.60, 0.60), 9)
        p.shape([(6, 50), (86, 50), (82, 116), (10, 116)], (0.90, 0.72, 0.42) if name == "bolt_open" else (0.54, 0.40, 0.36), side=11, rough=0.02)
        for x, y in ((16, 60), (76, 60), (18, 106), (74, 106)):
            p.lay(p.mask(ring(x, y, 3)), (0.28, 0.18, 0.18))
        p.lay(p.mask(ring(46, 80, 17)), (0.20, 0.13, 0.15))
        p.done(B15 + name + ".png")
    p = Pic(44, 60, 1550)
    p.shape(ring(22, 14, 12), BRASS, side=4)
    p.shape(ring(22, 14, 5), (0.20, 0.13, 0.15), rim=0)
    p.line([(22, 26), (22, 56)], BRASS, 6)
    for y in (44, 53):
        p.line([(22, y), (34, y)], BRASS, 5)
    p.done(B15 + "key.png")

# --- book 16: the deleted wing ------------------------------------------------------------------------------------

B16 = "worlds/books/unknown_writer/art/"
LEAF = (0.95, 0.94, 0.90)
SHADE = (0.82, 0.81, 0.79)
WET = (0.14, 0.13, 0.19)


def unknown_writer():
    def rect(x, y, w, h):
        return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]

    def scrawl(p, x, y, w, rows, gap, rng, col=(0.45, 0.45, 0.52), wide=2.0):   # lines of writing nobody can read
        for r in range(rows):
            e = x
            while e < x + w * rng.uniform(0.7, 1.0):
                n = rng.uniform(8, 26)
                p.line([(e + k * n / 4, y + r * gap + rng.uniform(-1.6, 1.6)) for k in range(5)], col, wide, 0.85)
                e += n + 6

    def earth(p):                                                       # leaves pressed on leaves, edge on
        p.lay(np.ones(p.a.shape, np.float32), (0.74, 0.73, 0.72))
        for r in range(16):
            t = np.random.default_rng(r).uniform(0.90, 1.08)
            y = r * 16
            pts = [(x, y + 2.4 * np.sin(x / 256 * 2 * np.pi * (1 + r % 3) + r)) for x in range(0, 257, 8)]
            p.lay(p.mask(pts + [(256, y + 13), (0, y + 13)]), c3((0.80, 0.79, 0.77), t))
            p.line(pts, (0.92, 0.91, 0.88), 1.6)
            p.line([(a, b + 14) for a, b in pts], (0.58, 0.57, 0.60), 1.6)
    tile(256, 256, B16 + "earth.png", earth, 1601)

    def slab(p):                                                        # walls of blank sheets pinned edge to edge
        p.lay(np.ones(p.a.shape, np.float32), (0.80, 0.79, 0.77))
        for r in range(2):
            for k in range(2):
                x, y = k * 128, r * 128
                p.lay(p.mask(rect(x + 3, y + 3, 121, 121)), c3((0.86, 0.85, 0.82), (1.0, 0.97, 0.98, 1.02)[r * 2 + k]))
                for q in range(6):
                    p.line([(x + 14, y + 24 + q * 16), (x + 112, y + 24 + q * 16)], (0.74, 0.79, 0.85), 1.4)
                p.lay(p.mask(ring(x + 64, y + 9, 3)), (0.45, 0.42, 0.48))
    tile(256, 256, B16 + "slab.png", slab, 1602)

    def ground(p):
        p.lay(np.ones(p.a.shape, np.float32), (0.97, 0.96, 0.93))
        p.line([(0, 1.5), (256, 1.5)], WET, 3)
        p.line([(0, 14.5), (256, 14.5)], (0.55, 0.54, 0.58), 2)
        for k in range(16):
            p.line([(k * 16 + 4, 5), (k * 16 + 4 + (5, 8, 3, 9)[k % 4], 11)], (0.60, 0.60, 0.66), 1.4)
    tile(256, 16, B16 + "ground.png", ground, 1603)

    def ledge(p):                                                       # a line of writing one can stand on
        p.lay(np.ones(p.a.shape, np.float32), (0.30, 0.29, 0.36))
        p.lay(p.mask(rect(0, 0, 100, 5)), WET)
        p.line([(0, 1), (100, 1)], (0.98, 0.80, 0.46), 1.6)
        for k in range(10):
            p.line([(k * 10 + 2, 13), (k * 10 + 7, 8)], (0.72, 0.71, 0.74), 1.5)
    tile(100, 16, B16 + "ledge.png", ledge, 1604)

    def board(p):                                                       # pale, so that each thing colours its own
        p.lay(np.ones(p.a.shape, np.float32), (0.86, 0.86, 0.86))
        p.lay(p.mask(rect(0, 9, 100, 7)), (0.58, 0.58, 0.60))
        p.line([(0, 1), (100, 1)], (1.0, 1.0, 1.0), 2)
        p.line([(0, 15), (100, 15)], (0.22, 0.22, 0.26), 2)
        for x in (1, 99):
            p.line([(x, 0), (x, 16)], (0.30, 0.30, 0.34), 2)
    tile(100, 16, B16 + "board.png", board, 1605)

    def far(put, fill, rng, W, H):                                      # shelves drawn in outline that thin out into blank paper
        ink = np.array((0.66, 0.66, 0.70))
        def stroke(x0, y0, x1, y1, w, col=ink):
            d = np.hypot((x1 - x0) * W, (y1 - y0) * H) + 1e-6
            a, b = -(y1 - y0) * H / d * w, (x1 - x0) * W / d * w
            put(fill([(x0 * W + a, y0 * H + b), (x1 * W + a, y1 * H + b), (x1 * W - a, y1 * H - b), (x0 * W - a, y0 * H - b)]), col)
        for cx in (0.13, 0.39, 0.64, 0.89):
            half, top = 0.085, rng.uniform(0.10, 0.26)
            for s in (-1, 1):
                stroke(cx + s * half, 0.84, cx + s * half, top + 0.10 * (s > 0), 2.6)
            y = 0.80
            while y > top + 0.05:
                n = 1.0 if y > 0.5 else rng.uniform(0.35, 0.9)          # the higher, the less of it was drawn
                stroke(cx - half, y, cx - half + 2 * half * n, y, 2.2)
                x = cx - half + 0.008
                while x < cx - half + 2 * half * n - 0.012:
                    h = rng.uniform(0.045, 0.082)
                    put(fill([(x * W, (y - h) * H), ((x + 0.009) * W, (y - h) * H), ((x + 0.009) * W, y * H), (x * W, y * H)]), np.array((0.80, 0.80, 0.81)) * rng.uniform(0.94, 1.04))
                    x += rng.uniform(0.011, 0.021)
                y -= 0.105
        for k in range(16):                                             # leaves adrift
            x, y, r, a = rng.uniform(0, 1), rng.uniform(0.04, 0.75), rng.uniform(9, 22), rng.uniform(0, 3)
            put(fill([(x * W + r * np.cos(a + d) * 1.2, y * H + r * np.sin(a + d)) for d in (0.6, 2.5, 3.8, 5.7)]), np.array((1.0, 1.0, 0.98)))
        put(fill([(0, 0.84 * H), (W, 0.84 * H), (W, H), (0, H)]), np.array((0.84, 0.83, 0.81)))
        stroke(0, 0.84, 1, 0.84, 2.6)
    sky(B16 + "sky.png", [(0.95, 0.94, 0.91), (0.91, 0.90, 0.88), (0.87, 0.86, 0.84)], (-900, 0, 10), (0.9, 0.9, 0.9), (0.93, 0.92, 0.89), (0.90, 0.89, 0.87), 1606, far)

    rng = np.random.default_rng(16)
    p = Pic(230, 380, 1610)                                             # a tall shelf; its upper boards were only begun
    for x in (8, 204):
        p.shape(rect(x, 40 if x < 100 else 120, 18, 340), LEAF, side=6)
    for r, y in enumerate((60, 124, 188, 252, 316, 366)):
        w = (90, 140, 196, 196, 196, 196)[r]
        p.shape(rect(20, y, w, 9), SHADE, side=3)
        x = 28
        while r and x < 16 + w - 16:
            h, t = rng.uniform(30, 50), rng.uniform(9, 17)
            col = [(0.90, 0.89, 0.86), (0.97, 0.96, 0.93), (0.74, 0.76, 0.80), (0.30, 0.30, 0.38)][int(rng.integers(0, 4))]
            p.shape(rect(x, y - h, t, h), col, side=3)
            x += t + rng.uniform(1, 9)
    p.line([(212, 114), (212, 84), (210, 70)], (0.6, 0.6, 0.66), 2, 0.6)
    p.line([(112, 60), (190, 60)], (0.6, 0.6, 0.66), 2, 0.5)
    p.done(B16 + "house0.png")
    p = Pic(300, 330, 1611)                                             # a stair whose steps are lines of a page, and it stops
    for i in range(8):
        x, y = 14 + i * 30, 300 - i * 34
        p.shape(rect(x, y, 66, 13), LEAF, side=4)
        p.line([(x + 6, y + 6), (x + 50, y + 6)], (0.45, 0.45, 0.52), 2, 0.8)
        p.line([(x + 33, y + 13), (x + 33, 328)], SHADE, 5)
    p.shape([(232, 20), (292, 6), (296, 66), (240, 74)], (0.98, 0.97, 0.94), side=5, rough=0.03)
    scrawl(p, 244, 28, 40, 4, 10, rng)
    p.done(B16 + "house1.png")
    p = Pic(260, 300, 1612)                                             # an arch, and in it the same arch, and in it the same
    for k in range(5):
        m = 26 * k
        top = [(130 - (118 - m) * np.cos(a), 118 + m * 0.35 - (104 - m * 0.72) * np.sin(a)) for a in np.linspace(0, np.pi, 22)]
        p.shape([(12 + m, 300)] + top + [(248 - m, 300)], c3(LEAF, 1.0 - 0.1 * k) if k < 4 else WET, side=8 - k)
    p.done(B16 + "house2.png")
    p = Pic(220, 340, 1613)                                             # great leaves hung on a cord, not yet written
    p.line([(4, 22), (110, 34), (216, 20)], WET, 4)
    for x, y, w, h, n in ((14, 26, 58, 128, 5), (82, 34, 62, 190, 0), (154, 26, 54, 96, 3)):
        p.shape([(x, y), (x + w, y + 2), (x + w - 3, y + h), (x + w * 0.5, y + h - 8), (x + 4, y + h + 3)], (0.98, 0.97, 0.94), side=9, rough=0.03)
        scrawl(p, x + 9, y + 20, w - 20, n, 14, rng)
        p.shape(rect(x + w / 2 - 4, y - 8, 8, 17), (0.72, 0.55, 0.30), side=3)
    for x in (6, 206):
        p.shape(rect(x, 14, 9, 326), LEAF, side=4)
    p.done(B16 + "house3.png")

    p = Pic(80, 84, 1620)                                               # the well of ink that puts the laws back
    p.shape([(26, 26), (54, 26), (56, 36), (74, 50), (74, 84), (6, 84), (6, 50), (24, 36)], (0.40, 0.48, 0.66), side=12, rough=0.02)
    p.lay(p.mask([(12, 56), (68, 56), (68, 78), (12, 78)]), WET)
    p.shape(rect(22, 16, 36, 12), (0.84, 0.66, 0.36), side=5)
    p.line([(42, 20), (66, 0)], LEAF, 6)
    p.done(B16 + "inkpot.png")
    p = Pic(120, 200, 1621)                                             # the door
    p.shape([(6, 200), (6, 50)] + [(60 - 54 * np.cos(a), 50 - 44 * np.sin(a)) for a in np.linspace(0, np.pi, 20)] + [(114, 200)], LEAF, side=12, rough=0.02)
    p.shape([(20, 200), (20, 56)] + [(60 - 40 * np.cos(a), 56 - 32 * np.sin(a)) for a in np.linspace(0, np.pi, 20)] + [(100, 200)], (0.86, 0.66, 0.34), side=10, rough=0.02)
    for x in (46, 74):
        p.line([(x, 40), (x, 196)], (0.55, 0.38, 0.20), 2.5)
    p.shape(ring(88, 124, 6), WET, rim=0.2)
    p.done(B16 + "gate.png")
    p = Pic(320, 220, 1622)                                             # the desk of whoever made the library; the chair stands empty
    p.shape([(212, 60), (268, 52), (274, 150), (268, 220), (258, 220), (256, 160), (222, 160), (220, 220), (210, 220)], (0.42, 0.40, 0.50), side=9)
    p.shape(rect(14, 112, 214, 16), LEAF, side=6)
    for x in (24, 196):
        p.shape(rect(x, 126, 18, 94), SHADE, side=6)
    for k, (x, y) in enumerate(((34, 104), (40, 96), (30, 88), (38, 80))):
        p.shape(rect(x, y, 62, 9), c3((0.98, 0.97, 0.94), 1 - 0.03 * k), side=4)
    p.shape([(112, 112), (120, 74), (180, 70), (188, 112)], (0.99, 0.98, 0.95), side=5, rough=0.03)
    scrawl(p, 124, 82, 52, 4, 8, rng, WET)
    p.shape(rect(196, 90, 18, 22), (0.24, 0.30, 0.46), side=5)
    p.line([(204, 92), (232, 30)], (0.99, 0.98, 0.95), 7)
    p.line([(210, 80), (230, 36)], (0.6, 0.6, 0.66), 2)
    p.shape(ring(60, 58, 7, ry=13), (1.0, 0.82, 0.42), rim=0)
    p.shape(rect(54, 66, 12, 15), IVORY, side=3)
    p.done(B16 + "desk.png")

# --- book 17: the white page -----------------------------------------------------------------------------------

B17 = "worlds/books/white_page/art/"
MIST = (0.93, 0.95, 0.98)
HAZE = (0.78, 0.82, 0.89)


def white_page():
    def rect(x, y, w, h):
        return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]

    def curl(p, x, y, r, col, w=2.0):
        p.line([(x + r * (1 - k / 26) * np.cos(k * 0.42), y + r * 0.6 * (1 - k / 26) * np.sin(k * 0.42)) for k in range(22)], col, w, 0.8)

    def earth(p):                                                       # mist lying on mist
        p.lay(np.ones(p.a.shape, np.float32), (0.86, 0.89, 0.94))
        for r in range(8):
            y = r * 32
            pts = [(x, y + 9 * np.sin(x / 256 * 2 * np.pi * (1 + r % 2) + r * 1.7)) for x in range(0, 257, 8)]
            for d in (0, 256):
                p.lay(p.mask([(a, b + d - (256 if d else 0) + (0 if not d else 256)) for a, b in pts] + [(256, y + 24), (0, y + 24)]), (0.90, 0.92, 0.96) if r % 2 else (0.83, 0.87, 0.93))
            p.line(pts, (0.97, 0.98, 1.0), 2.4)
        for x, y in ((60, 50), (180, 116), (90, 190)):
            curl(p, x, y, 26, (0.74, 0.79, 0.88))
    tile(256, 256, B17 + "earth.png", earth, 1701)

    def slab(p):                                                        # where records were: their marks on the wall, paler
        p.lay(np.ones(p.a.shape, np.float32), (0.80, 0.84, 0.90))
        for r in range(3):
            for k in range(2):
                x, y = 14 + k * 128 + (r % 2) * 22, 12 + r * 85
                p.lay(p.mask(rect(x, y, 78, 58)), (0.86, 0.89, 0.94))
                p.line(rect(x, y, 78, 58) + [(x, y)], (0.72, 0.77, 0.86), 1.4)
    tile(256, 256, B17 + "slab.png", slab, 1702)

    def ground(p):
        p.lay(np.ones(p.a.shape, np.float32), (0.98, 0.99, 1.0))
        p.line([(0, 1.5), (256, 1.5)], (0.40, 0.46, 0.62), 2.6)
        for k in range(8):
            p.line([(k * 32 + j * 2, 9 + 2.4 * np.sin(j * 0.7)) for j in range(12)], (0.74, 0.79, 0.88), 1.6)
    tile(256, 16, B17 + "ground.png", ground, 1703)

    def cloud(p):
        p.lay(np.ones(p.a.shape, np.float32), (0.99, 0.99, 1.0))
        p.lay(p.mask(rect(0, 9, 100, 7)), (0.80, 0.84, 0.92))
        p.line([(0, 1), (100, 1)], (0.34, 0.40, 0.56), 2.4)
        p.line([(0, 15), (100, 15)], (0.62, 0.68, 0.80), 2)
    tile(100, 16, B17 + "cloud.png", cloud, 1704)

    def plank(p):                                                       # pale, each world colours its own
        p.lay(np.ones(p.a.shape, np.float32), (0.92, 0.92, 0.92))
        p.lay(p.mask(rect(0, 9, 100, 7)), (0.62, 0.62, 0.64))
        p.line([(0, 1), (100, 1)], (1.0, 1.0, 1.0), 2)
        p.line([(0, 15), (100, 15)], (0.20, 0.20, 0.25), 2)
        for x in (2, 50, 98):
            p.line([(x, 1), (x, 15)], (0.36, 0.36, 0.40), 1.8)
    tile(100, 16, B17 + "plank.png", plank, 1705)

    def far(put, fill, rng, W, H):                                      # long folds of mist, and nothing behind them
        for k in range(5):
            y, q = (0.62 + 0.06 * k) * H, rng.uniform(0, 6)
            top = [(x, y + 16 * np.sin(x / W * 2 * np.pi * (2 + k % 3) + q)) for x in range(0, W + 1, 32)]
            put(fill(top + [(W, H), (0, H)]), np.array((0.955, 0.968, 0.985)) - 0.012 * k)
    sky(B17 + "sky.png", [(0.97, 0.98, 1.0), (0.94, 0.96, 0.985), (0.90, 0.925, 0.965)], (-900, 0, 10), (0.95, 0.96, 0.98), (1.05, 1.07, 1.12), (0.99, 0.995, 1.0), 1706, far)

    GOLD, NIGHT, POST, GLASS, GREEN = (0.88, 0.66, 0.28), (0.44, 0.34, 0.62), (0.34, 0.54, 0.82), (0.36, 0.74, 0.76), (0.42, 0.66, 0.32)
    CREAM = (0.96, 0.93, 0.85)
    WAX = (0.78, 0.24, 0.22)
    DARK = (0.18, 0.15, 0.22)

    def clock(p):
        p.shape(ring(48, 54, 42), GOLD, side=9)
        p.shape(ring(48, 54, 32), CREAM, side=5)
        p.line([(48, 54), (48, 32)], DARK, 5)
        p.line([(48, 54), (64, 62)], DARK, 5)

    def hourglass(p):
        for y in (4, 90):
            p.shape(rect(14, y, 68, 12), GOLD, side=7)
        p.shape([(22, 16), (74, 16), (52, 53), (74, 90), (22, 90), (44, 53)], CREAM, side=8)
        p.lay(p.mask([(30, 32), (66, 32), (49, 52)]), GOLD)
        p.lay(p.mask([(30, 88), (66, 88), (48, 70)]), GOLD)

    def pendulum(p):
        p.shape([(18, 6), (78, 6), (70, 22), (26, 22)], GOLD, side=7)
        p.line([(48, 22), (62, 74)], DARK, 5)
        p.shape(ring(64, 82, 18), GOLD, side=6)

    def bell(p):
        for x in (28, 68):
            p.shape(ring(x, 22, 15), GOLD, side=5)
        p.shape(ring(48, 58, 34), GOLD, side=9)
        p.shape(ring(48, 58, 24), CREAM, side=4)
        p.line([(48, 58), (36, 46)], DARK, 5)
        p.line([(48, 58), (48, 76)], DARK, 5)
        for x in (24, 72):
            p.line([(x, 86), (x - 6 if x < 48 else x + 6, 102)], DARK, 6)

    def candle(p):
        p.shape(ring(48, 20, 9, ry=17), (1.0, 0.80, 0.38), rim=0.4)
        p.shape(rect(36, 40, 24, 46), CREAM, side=7)
        p.shape([(16, 84), (80, 84), (68, 102), (28, 102)], NIGHT, side=8)

    def lantern(p):
        p.line([(32, 20), (48, 4), (64, 20)], DARK, 5)
        p.shape([(24, 34), (36, 18), (60, 18), (72, 34)], NIGHT, side=7)
        p.shape(rect(26, 34, 44, 52), (1.0, 0.84, 0.46), side=6)
        for x in (28, 48, 68):
            p.line([(x, 34), (x, 86)], NIGHT, 5)
        p.shape(rect(18, 86, 60, 15), NIGHT, side=7)

    def lighthouse(p):
        p.shape([(32, 102), (38, 34), (58, 34), (64, 102)], CREAM, side=8)
        for y in (48, 74):
            p.shape([(35, y + 12), (37, y), (59, y), (61, y + 12)], NIGHT, side=5)
        p.shape(rect(34, 16, 28, 18), (1.0, 0.84, 0.46), side=4)
        p.shape([(30, 17), (48, 3), (66, 17)], NIGHT, side=5)
        p.line([(66, 24), (92, 16)], (1.0, 0.84, 0.46), 5)

    def moonlamp(p):
        p.shape([(60 + 0, 8)] + [(50 + 38 * np.cos(a), 46 + 38 * np.sin(a)) for a in np.linspace(-1.2, -5.1, 24)] + [(62 + 26 * np.cos(a), 42 + 27 * np.sin(a)) for a in np.linspace(-4.5, -1.8, 18)], (1.0, 0.84, 0.46), side=6)
        p.shape(rect(38, 84, 26, 17), NIGHT, side=6)

    def envelope(p):
        p.shape(rect(4, 34, 88, 62), CREAM, side=9)
        p.line([(6, 36), (48, 70), (90, 36)], POST, 5)
        p.shape(ring(48, 70, 11), WAX, side=4)

    def stamp(p):
        p.shape([(12 + k * 9, 14 + (k % 2) * 5) for k in range(9)] + [(84, 98)] + [(84 - k * 9, 98 - (k % 2) * 5) for k in range(9)], CREAM, side=6)
        p.shape(rect(24, 30, 48, 54), POST, side=7)
        p.shape(ring(48, 56, 12), CREAM, side=3)

    def mailbox(p):
        p.shape(rect(42, 62, 13, 40), DARK, side=4)
        p.shape([(10, 66), (10, 34)] + [(32 - 22 * np.cos(a), 34 - 24 * np.sin(a)) for a in np.linspace(0, np.pi, 14)] + [(88, 34), (88, 66)], POST, side=9)
        p.line([(22, 42), (44, 42)], DARK, 5)
        p.shape([(66, 34), (66, 8), (86, 8), (86, 20), (71, 20), (71, 34)], WAX, side=3)

    def quill(p):
        p.shape([(30, 78), (36, 40), (80, 4), (76, 40), (46, 74)], CREAM, side=8)
        p.line([(26, 92), (74, 14)], POST, 4)
        p.shape([(12, 78), (44, 78), (48, 102), (8, 102)], POST, side=7)

    def crown(p):
        p.shape([(8, 92), (4, 30), (28, 56), (48, 14), (68, 56), (92, 30), (88, 92)], GLASS, side=11)
        for x, y in ((4, 28), (48, 12), (92, 28)):
            p.shape(ring(min(max(x, 8), 88), y, 7), CREAM, side=2)
        p.line([(12, 78), (86, 78)], CREAM, 6)

    def castle(p):
        p.shape(rect(26, 54, 46, 48), GLASS, side=8)
        for x in (8, 66):
            p.shape(rect(x, 38, 22, 64), GLASS, side=6)
            p.shape([(x - 4, 40), (x + 11, 8), (x + 26, 40)], c3(GLASS, 0.72), side=6)
        p.lay(p.mask([(40, 102), (40, 80), (48, 70), (58, 80), (58, 102)]), DARK)

    def goblet(p):
        p.shape([(16, 8), (80, 8), (72, 46), (54, 60), (42, 60), (24, 46)], GLASS, side=11)
        p.shape(rect(43, 58, 10, 32), c3(GLASS, 0.8), side=4)
        p.shape([(22, 102), (34, 88), (62, 88), (74, 102)], GLASS, side=8)
        p.line([(26, 20), (70, 20)], CREAM, 4)

    def gem(p):
        p.shape([(6, 42), (26, 14), (70, 14), (90, 42), (48, 102)], GLASS, side=14)
        p.line([(6, 42), (90, 42)], CREAM, 4)
        p.line([(26, 14), (34, 42), (48, 100), (62, 42), (70, 14)], CREAM, 3)

    def flower(p):
        p.line([(48, 48), (46, 102)], GREEN, 7)
        p.shape([(46, 88), (72, 70), (82, 78), (62, 94)], GREEN, side=5)
        for k in range(6):
            a = k * np.pi / 3
            p.shape(ring(48 + 20 * np.cos(a), 32 + 20 * np.sin(a), 13), (0.92, 0.52, 0.58), side=4)
        p.shape(ring(48, 32, 11), GOLD, side=3)

    def leafy(p):
        p.shape([(48, 4), (80, 34), (80, 64), (48, 92), (16, 64), (16, 34)], GREEN, side=13)
        p.line([(48, 14), (48, 104)], c3(GREEN, 0.5), 5)
        for y in (38, 58):
            p.line([(26, y - 8), (48, y + 6), (70, y - 8)], c3(GREEN, 0.5), 4)

    def potted(p):
        p.line([(48, 70), (48, 34)], c3(GREEN, 0.6), 6)
        p.shape([(48, 40), (14, 34), (18, 10), (46, 24)], GREEN, side=7)
        p.shape([(48, 40), (82, 32), (80, 6), (50, 24)], GREEN, side=7)
        p.shape([(16, 64), (80, 64), (70, 102), (26, 102)], (0.78, 0.44, 0.30), side=9)

    def can(p):
        p.shape(rect(26, 44, 46, 56), GREEN, side=9)
        p.line([(28, 84), (6, 40)], c3(GREEN, 0.8), 9)
        p.shape([(0, 42), (6, 28), (18, 34), (14, 46)], c3(GREEN, 0.8), side=3)
        p.line([(34, 44), (40, 18), (64, 18), (72, 44), (90, 58), (72, 84)], c3(GREEN, 0.7), 7)

    from PIL import Image
    for w, things in enumerate(((clock, hourglass, pendulum, bell), (candle, lantern, lighthouse, moonlamp), (envelope, stamp, mailbox, quill), (crown, castle, goblet, gem), (flower, leafy, potted, can))):
        for k, draw in enumerate(things):
            p = Pic(96, 104, 1720 + w * 4 + k)
            draw(p)
            f = B17 + "t%d%d.png" % (w, k)
            p.done(f)
            q = Image.open(f).convert("RGBA")       # what is left of it before it is joined: its shape, no colour
            a = np.asarray(q).astype(np.float32)
            g = a[..., :3].mean(-1, keepdims=True)
            a[..., :3] = (g * 0.62 + 92) * np.array((0.97, 0.99, 1.04))
            Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(f.replace(".png", "g.png"))

    p = Pic(110, 100, 1760)                                             # the plate of a name
    p.shape(rect(5, 6, 100, 88), (0.97, 0.97, 0.98), side=7, rough=0.03)
    for x in (14, 96):
        p.shape(ring(x, 14, 4), HAZE, side=1)
    p.done(B17 + "plate.png")
    p = Pic(240, 300, 1761)                                             # the page, and on it a seed of ink that sends out threads
    p.shape([(14, 12), (218, 6), (230, 286), (8, 294)], (0.99, 0.99, 0.98), side=12, rough=0.02)
    for k, col in enumerate((GOLD, NIGHT, POST, GLASS, GREEN)):
        a = -np.pi / 2 + (k - 2) * 0.62
        e = (118 + 88 * np.cos(a), 170 + 118 * np.sin(a))
        p.line([(118 + (e[0] - 118) * t + 12 * np.sin(t * 6 + k), 170 + (e[1] - 170) * t) for t in np.linspace(0, 1, 16)], col, 5)
        p.shape(ring(e[0] + 12 * np.sin(6 + k), e[1], 11), col, side=4)
    p.shape([(118, 128), (142, 166), (144, 190), (118, 212), (92, 190), (94, 166)], DARK, side=8)
    p.line([(112, 158), (104, 180)], (0.98, 0.80, 0.46), 4)
    for k in range(3):
        p.line([(58, 236 + k * 14), (178 - k * 22, 235 + k * 14)], (0.55, 0.57, 0.66), 3)
    p.done(B17 + "page.png")

# --- book 18: the garden of ink -------------------------------------------------------------------------------

B18 = "worlds/books/ink_seed/art/"


def ink_seed():
    NAVY, GOLD, PAGE, DARK = (0.10, 0.13, 0.27), (0.94, 0.72, 0.32), (0.93, 0.88, 0.76), (0.05, 0.06, 0.13)

    def rect(x, y, w, h):
        return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]

    def wave(x0, y0, x1, y1, q, by=8, n=20):
        return [(x0 + (x1 - x0) * t + by * np.sin(t * 6.3 + q) * (y1 != y0), y0 + (y1 - y0) * t + by * np.sin(t * 6.3 + q) * (x1 != x0)) for t in np.linspace(0, 1, n)]

    def earth(p):                                                       # dark earth, and the golden roots of writing in it
        p.lay(np.ones(p.a.shape, np.float32), (0.09, 0.11, 0.22))
        for k in range(12):
            x, y = (k * 97) % 256, (k * 61) % 256
            p.lay(p.mask(ring(x, y, 15 + k % 4 * 5, ry=8)), (0.12, 0.15, 0.29))
        for k in range(3):
            y = 44 + k * 84
            line = [(x, y + 16 * np.sin(x / 256 * 2 * np.pi + k * 2)) for x in range(0, 257, 8)]
            p.line(line, (0.42, 0.30, 0.14), 6.5)
            p.line(line, GOLD, 2.6)
            for j in (6, 17, 26):
                x, y1 = line[j]
                p.line(wave(x, y1, x + 12, y1 + 34, k, 4), GOLD, 1.8, 0.4)
    tile(256, 256, B18 + "earth.png", earth, 1801)

    def slab(p):                                                        # a wall of trunks grown together
        p.lay(np.ones(p.a.shape, np.float32), (0.11, 0.13, 0.25))
        for k in range(8):
            for d in (0, 1):
                p.line([(k * 32 + d * 256 + 6 * np.sin(y / 256 * 2 * np.pi + k), y) for y in range(0, 257, 8)], (0.07, 0.08, 0.17) if k % 2 else (0.16, 0.19, 0.34), 5)
        for x, y in ((50, 70), (170, 190)):
            p.line([(x + 14 * np.cos(a), y + 9 * np.sin(a)) for a in np.linspace(0, 5.4, 18)], (0.36, 0.28, 0.18), 2.4)
    tile(256, 256, B18 + "slab.png", slab, 1802)

    def ground(p):
        p.lay(np.ones(p.a.shape, np.float32), (0.20, 0.25, 0.44))
        p.line([(0, 1.5), (256, 1.5)], (0.62, 0.72, 0.96), 2.6)
        for k in range(16):
            p.line([(k * 16 + 4, 15), (k * 16 + 8 + (k % 3) * 2, 4)], (0.34, 0.43, 0.68), 2)
    tile(256, 16, B18 + "ground.png", ground, 1803)

    def ledge(p):
        p.lay(np.ones(p.a.shape, np.float32), (0.36, 0.42, 0.66))
        p.lay(p.mask(rect(0, 10, 100, 8)), (0.17, 0.20, 0.37))
        p.line([(0, 1.5), (100, 1.5)], (0.86, 0.92, 1.0), 2.6)
        p.line([(0, 17), (100, 17)], DARK, 2)
        for x in (18, 52, 80):
            p.line([(x, 4), (x + 9, 9)], (0.22, 0.26, 0.46), 1.6)
    tile(100, 18, B18 + "ledge.png", ledge, 1804)

    def own(p):
        p.lay(np.ones(p.a.shape, np.float32), (0.66, 0.48, 0.22))
        p.lay(p.mask(rect(0, 10, 100, 8)), (0.36, 0.25, 0.14))
        p.line([(0, 1.5), (100, 1.5)], (1.0, 0.88, 0.58), 2.6)
        p.line([(0, 17), (100, 17)], DARK, 2)
    tile(100, 18, B18 + "own.png", own, 1805)

    def far(put, fill, rng, W, H):                                      # hills of night, and the lake of ink under the moon
        for k in range(3):
            y = (0.60 + 0.055 * k) * H
            put(fill([(x, y + 34 * np.sin(x / W * 2 * np.pi * (2 + k) + k * 2)) for x in range(0, W + 1, 16)] + [(W, H), (0, H)]), np.array((0.085, 0.115, 0.26)) * (1 - 0.2 * k))
        put(fill(rect(0, 0.76 * H, W, 0.24 * H)), np.array((0.05, 0.065, 0.16)))
        for k in range(26):
            y = (0.775 + 0.0075 * k) * H
            w = rng.uniform(40, 150)
            x = 0.72 * W + rng.uniform(-70, 70)
            put(fill(rect(x - w / 2, y, w, 3)), np.array((0.62, 0.74, 0.98)), 0.7 - 0.02 * k)
    sky(B18 + "sky.png", [(0.035, 0.05, 0.14), (0.06, 0.09, 0.23), (0.12, 0.17, 0.36)], (1475, 210, 84), (0.90, 0.94, 1.0), (0.13, 0.17, 0.33), (0.24, 0.31, 0.54), 1819, far, stars=170)

    for k in range(3):                                                  # trees whose leaves are pages
        p = Pic(300, 380, 1810 + k)
        rng = np.random.default_rng(1810 + k)
        p.shape([(126, 378), (140, 240), (132, 150), (150, 140), (164, 150), (164, 250), (182, 378)], (0.20, 0.17, 0.30), side=13, rough=0.05)
        p.line([(140, 370), (152, 250), (147, 160)], GOLD, 3, 0.5)
        for a in (-1.1, -0.45, 0.3, 1.0):
            p.line([(150 + 105 * t * np.sin(a), 190 - 120 * t * np.cos(a * 0.8)) for t in np.linspace(0, 1, 10)], (0.20, 0.17, 0.30), 11, 0.4)
        n = 0
        while n < 54:
            x, y = rng.uniform(26, 274), rng.uniform(20, 208)
            if ((x - 150) / 128) ** 2 + ((y - 114) / 96) ** 2 > 1:
                continue
            a, w = rng.uniform(-0.9, 0.9), rng.uniform(15, 22)
            c, d = np.cos(a), np.sin(a)
            p.shape([(x + u * c - v * d, y + u * d + v * c) for u, v in ((-w, -w * 0.62), (w, -w * 0.7), (w * 0.92, w * 0.66), (-w * 0.94, w * 0.62))], c3(PAGE, 0.66 + 0.34 * rng.random()), side=5, rough=0.05)
            for v in (-3.5, 3):
                p.line([(x - w * 0.55 * c - v * d, y - w * 0.55 * d + v * c), (x + w * 0.5 * c - v * d, y + w * 0.5 * d + v * c)], (0.34, 0.33, 0.44), 1.4)
            n += 1
        p.done(B18 + "tree%d.png" % k)

    p = Pic(96, 46, 1820)
    p.shape([(4, 12), (92, 12), (78, 45), (18, 45)], (0.52, 0.32, 0.20), side=9)
    p.shape(ring(48, 12, 43, ry=9), (0.16, 0.12, 0.16), side=6)
    p.line([(16, 27), (80, 27)], GOLD, 3)
    p.done(B18 + "bed.png")

    def stem(p):
        p.line(wave(48, 108, 48, 52, 0, 4), (0.30, 0.52, 0.42), 6)
        for s in (-1, 1):
            p.shape([(48, 92), (48 + s * 32, 72), (48 + s * 36, 86), (48 + s * 14, 98)], (0.28, 0.50, 0.42), side=5)
    p = Pic(96, 110, 1821)
    stem(p)
    p.shape([(48, 8), (66, 32), (62, 56), (48, 64), (34, 56), (30, 32)], (0.40, 0.44, 0.78), side=8)
    p.line([(48, 14), (48, 60)], (0.22, 0.24, 0.50), 3)
    p.done(B18 + "bud.png")
    p = Pic(96, 110, 1822)
    stem(p)
    for a in np.linspace(-1.35, 1.35, 7):
        p.shape([(48, 56), (48 + 34 * np.sin(a - 0.2), 52 - 40 * np.cos(a - 0.2)), (48 + 42 * np.sin(a), 52 - 48 * np.cos(a)), (48 + 34 * np.sin(a + 0.2), 52 - 40 * np.cos(a + 0.2))], PAGE, side=4)
    p.shape(ring(48, 52, 13), GOLD, side=4)
    p.done(B18 + "bud_open.png")

    def seed(k, col, mark):                                             # each a drop of ink with its law's sign on it
        p = Pic(96, 96, 1830 + k)
        p.shape([(48, 3), (66, 24), (82, 46), (80, 70), (64, 88), (48, 92), (32, 88), (16, 70), (14, 46), (30, 24)], col, side=11)
        mark(p)
        p.done(B18 + "seed%d.png" % k)
    W1 = (0.99, 0.97, 0.90)

    def arrow(p, x0, y0, x1, y1, h=9):
        a = np.arctan2(y1 - y0, x1 - x0)
        p.line([(x0, y0), (x1, y1)], W1, 6)
        p.shape([(x1 + h * np.cos(a), y1 + h * np.sin(a)), (x1 + h * np.cos(a + 2.2), y1 + h * np.sin(a + 2.2)), (x1 + h * np.cos(a - 2.2), y1 + h * np.sin(a - 2.2))], W1, side=0, rim=0, ink=0.6)

    def mirrors(p):
        p.line([(48, 32), (48, 80)], W1, 4)
        for s in (-1, 1):
            p.shape([(48 + s * 8, 42), (48 + s * 28, 57), (48 + s * 8, 72)], W1 if s > 0 else (0.62, 0.60, 0.66), side=0, rim=0, ink=0.6)

    def sea(p):
        p.line([(24 + x, 57 + 5 * np.sin(x / 48 * 12.5)) for x in range(0, 49, 3)], W1, 5)
        arrow(p, 38, 48, 38, 32)
        arrow(p, 58, 66, 58, 79)

    def shadow(p):
        p.shape(rect(22, 44, 26, 26), W1, side=0, rim=0, ink=0.6)
        p.lay(p.mask(rect(49, 44, 26, 26)), (0.10, 0.08, 0.16))

    def letter(p):
        p.shape(rect(20, 40, 56, 36), W1, side=0, rim=0, ink=0.8)
        p.line([(21, 41), (48, 62), (75, 41)], DARK, 4)

    def wheel(p):
        p.shape([(48 + (24 if k % 2 else 18) * np.cos(k * np.pi / 8 + 0.2), 58 + (24 if k % 2 else 18) * np.sin(k * np.pi / 8 + 0.2)) for k in range(16)], W1, side=0, rim=0, ink=0.8)
        p.lay(p.mask(ring(48, 58, 8)), DARK)

    def sprout(p):
        p.line([(48, 82), (48, 46)], W1, 5)
        for s in (-1, 1):
            p.shape([(48, 56), (48 + s * 12, 34), (48 + s * 27, 34), (48 + s * 20, 52)], W1, side=0, rim=0, ink=0.6)

    def yesterday(p):
        p.line([(48 + 21 * np.cos(a), 58 + 21 * np.sin(a)) for a in np.linspace(-0.4, 4.6, 24)], W1, 6)
        p.shape([(40, 28), (40, 48), (58, 37)][::-1], W1, side=0, rim=0, ink=0.6)
        p.line([(48, 48), (48, 60), (56, 65)], W1, 4)

    def sleep(p):
        for y in (38, 54):
            p.line([(28, y), (68, y)], W1, 5)
        arrow(p, 48, 58, 48, 77, 10)
    for k, (col, mark) in enumerate((((0.40, 0.38, 0.50), mirrors), ((0.16, 0.42, 0.66), sea), ((0.44, 0.27, 0.62), shadow), ((0.66, 0.24, 0.24), letter), ((0.60, 0.42, 0.18), wheel), ((0.20, 0.50, 0.28), sprout), ((0.72, 0.50, 0.14), yesterday), ((0.15, 0.27, 0.48), sleep))):
        seed(k, col, mark)

    p = Pic(96, 96, 1848)                                               # the seed of ink itself
    p.shape([(48, 3), (66, 24), (82, 46), (80, 70), (64, 88), (48, 92), (32, 88), (16, 70), (14, 46), (30, 24)], (0.10, 0.11, 0.24), side=11)
    p.line([(48, 84), (47, 60), (50, 34)], GOLD, 5)
    for s in (-1, 1):
        p.line([(48, 62), (48 + s * 12, 50), (48 + s * 18, 38)], GOLD, 4)
        p.line([(48, 78), (48 + s * 14, 70), (48 + s * 22, 60)], GOLD, 4)
    p.done(B18 + "seed_ink.png")
    p = Pic(160, 200, 1849)                                             # a page with nothing on it yet
    p.shape([(14, 12), (118, 8), (146, 38), (150, 188), (90, 192), (12, 186)], PAGE, side=9)
    p.shape([(118, 8), (146, 38), (116, 40)], (0.74, 0.68, 0.58), side=0)
    p.done(B18 + "page_bare.png")

    for k in range(3):
        p = Pic(96, 96, 1840 + k)
        p.shape([[(12, 16), (54, 4), (88, 24), (80, 78), (44, 92), (8, 66)], [(20, 6), (78, 10), (90, 56), (60, 90), (14, 82), (6, 40)], [(8, 28), (44, 6), (86, 16), (88, 66), (52, 90), (16, 80)]][k], c3(PAGE, 0.98), side=10)
        p.done(B18 + "shard%d.png" % k)

    for k, (disc, mark) in enumerate((((0.30, 0.24, 0.22), (0.62, 0.46, 0.24)), ((0.98, 0.78, 0.38), (1.0, 0.97, 0.86)))):      # a seal of the index, shut and broken open
        p = Pic(96, 110, 1850 + k)
        p.shape([(28, 108), (34, 90), (62, 90), (68, 108)], (0.34, 0.26, 0.22), side=5)
        p.shape(ring(48, 50, 40), disc, side=9)
        p.line([(48 + 30 * np.cos(a), 50 + 30 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 40)], mark, 4)
        p.shape([(48, 30), (62, 50), (48, 70), (34, 50)], mark, side=4)
        p.done(B18 + ("seal_open.png" if k else "seal.png"))

    p = Pic(260, 300, 1845)                                             # the way to the heart of the library, grown over with roots
    p.shape([(20, 298), (20, 120)] + [(130 - 110 * np.cos(a), 120 - 108 * np.sin(a)) for a in np.linspace(0, np.pi, 24)] + [(240, 120), (240, 298)], (0.30, 0.25, 0.36), side=20)
    p.shape([(52, 298), (52, 126)] + [(130 - 78 * np.cos(a), 126 - 80 * np.sin(a)) for a in np.linspace(0, np.pi, 24)] + [(208, 126), (208, 298)], (1.0, 0.80, 0.44), rim=0.3)
    for r in (56, 34):
        p.line([(130 + r * np.cos(a), 150 + r * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 40)], (0.70, 0.44, 0.16), 5)
    for k in range(8):
        a = k * np.pi / 4
        p.line([(130 + 12 * np.cos(a), 150 + 12 * np.sin(a)), (130 + 56 * np.cos(a), 150 + 56 * np.sin(a))], (0.70, 0.44, 0.16), 4)
    for q, x in enumerate((14, 34, 226, 246)):
        p.line(wave(x, 298, x + (8 if x < 130 else -8), 70 + 20 * (q % 2), q, 9), GOLD, 5, 0.5)
    p.done(B18 + "heart_door.png")

# --- the library's depths: what is seen behind the hall, the archive and each wing ----------------------------

FINE = S / 3           # these fill the whole screen, so they are kept at three times their size: LibraryHeart.FINE


def opaque(w, h, col, seed, **k):
    global EDGE
    EDGE = cv2.BORDER_REPLICATE
    p = Pic(w, h, seed, **k)
    p.a[:] = 1
    p.lay(p.a, col)
    return p


def fade(p, y0, y1, col, a0, a1, x0=None, x1=None):
    """A colour thinning from one height to another (or, given x0 and x1, from side to side)."""
    yy, xx = np.mgrid[:p.a.shape[0], :p.a.shape[1]] / S
    t = np.clip((xx - x0) / (x1 - x0) if x0 is not None else (yy - y0) / (y1 - y0), 0, 1)
    p.lay((a0 + (a1 - a0) * t).astype(np.float32), col)


def haze(p, x, y, r, col, a, flat=1.0):
    yy, xx = np.mgrid[:p.a.shape[0], :p.a.shape[1]] / S
    d = np.hypot(xx - x, (yy - y) / flat) / r
    p.lay((np.clip(1 - d, 0, 1) ** 2).astype(np.float32), col, a)


def mix(a, b, t):
    return np.array(a) * (1 - t) + np.array(b) * t


def plate(p, path, wobble=0.5, hole=None):
    """Laid beside its own mirror, so it runs on for ever sideways without a seam."""
    H, W = p.a.shape
    if hole is not None:
        p.a = p.a * (1 - hole)
    yy, xx = np.mgrid[:H, :W].astype(np.float32)
    edge = np.minimum(1, np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)) / (12 * S))
    dx, dy = (noise(H, W, 13 * S, p.seed + k) * wobble * S * edge for k in (7, 8))
    pre = cv2.remap(np.dstack([p.rgb * p.a[..., None], p.a]), xx + dx, yy + dy, cv2.INTER_LINEAR)
    pre = cv2.resize(np.hstack([pre, pre[:, ::-1]]), (round(2 * W / FINE), round(H / FINE)), interpolation=cv2.INTER_AREA)
    a = pre[..., 3:]
    img = np.clip(np.dstack([np.where(a > 0.004, pre[..., :3] / np.maximum(a, 0.004), 0), a]), 0, 1)
    pic = Image.fromarray((img * 255).round().astype(np.uint8), "RGBA")
    (pic if hole is not None else pic.convert("RGB")).save(path)


def aisle(p, cx, foot, w, h, wall, light, n=6, vy=0.62, step=0.74, book=None, sharp=0.8):
    """A corridor of shelves running away from us, arch behind arch, to a light at its end."""
    vp = np.array([cx, foot - h * (1 - vy)])
    at = lambda q, s: vp + (np.array(q, float) - vp) * s
    first = lancet(cx, w, foot - h, foot, sharp)
    for i in range(n):
        s, t = step ** i, i / (n - 1)
        m = p.shape([at(q, s) for q in first], mix(wall, light, t ** 1.7), rim=0, ink=1.8 * s, rough=0.05)
        if i == n - 1:
            break
        z = step ** (i + 1)
        for side in (-1, 1):
            for r in range(6):
                y = foot - h * (0.07 + 0.115 * r)
                a, b = at((cx + side * w / 2, y), s), at((cx + side * w / 2, y), z)
                up = h * 0.082
                for k in range(5):
                    u, v = k / 5 + 0.02, (k + 1) / 5 - 0.03
                    tall = up * p.rng.uniform(0.62, 0.98)
                    c = c3(mix(book if book is not None else wall, light, t ** 1.5 * 0.8), p.rng.uniform(1.15, 2.1))
                    if p.rng.uniform() < 0.07:
                        c = mix((0.72, 0.68, 0.6), wall, 0.35)
                    q0, q1 = mix(a, b, u), mix(a, b, v)
                    p.lay(p.mask([q0, q1, q1 - (0, tall * (s + (z - s) * v)), q0 - (0, tall * (s + (z - s) * u))]) * m, c)
                p.line([a, b], c3(mix(wall, light, t), 0.45), 2.6 * s, 1.0, m)
        # the ribs of this arch catch the light that comes from behind
        p.line([at(q, z * 1.04) for q in first], c3(mix(wall, light, min(1, t + 0.3)), 1.25), 2.4 * s, 0.9, m)
        p.lay(m * p.mask([at((cx - w / 2, foot), s), at((cx + w / 2, foot), s), at((cx + w / 2, foot), z), at((cx - w / 2, foot), z)]), mix(wall, light, t * 0.7 + 0.16))
    haze(p, *vp, w * 0.62, light, 0.5)


def lamp_on(p, x, y, top, col, r=46, body=(0.07, 0.055, 0.05)):
    p.line([(x, top), (x, y - 12)], body, 1.6)
    haze(p, x, y, r, col, 0.55)
    p.shape([(x - 5, y - 10), (x + 5, y - 10), (x + 7, y + 7), (x - 7, y + 7)], c3(col, 1.15), rim=0, ink=1.6, rough=0)
    p.shape([(x - 8, y - 10), (x, y - 17), (x + 8, y - 10)], body, rim=0, ink=0.6)


def pier(p, x, w, h, col, band=None, rib=3):
    """A pillar from top to foot, its shafts bundled, a ring and a base."""
    p.box(x - w / 2, -4, w, h + 8, col, side=w * 0.3, rim=1.4)
    for k in range(1, rib):
        u = x - w / 2 + w * k / rib
        p.line([(u, 0), (u, h)], c3(col, 0.5), 1.8)
        p.line([(u + 2, 0), (u + 2, h)], c3(col, 1.35), 0.9, 0.8)
    for y in (h * 0.30, h * 0.34, h - 30):
        p.box(x - w / 2 - 4, y, w + 8, 7, c3(col, 1.2), side=w * 0.3, rim=1.1)
    p.box(x - w / 2 - 7, h - 22, w + 14, 24, c3(col, 1.1), side=w * 0.3, rim=1.4)
    if band is not None:
        p.box(x - w / 2 - 4, h * 0.30 + 8, w + 8, h * 0.04 - 9, band, rim=0, ink=0.8)


def far_shelves(p, x0, x1, base, tall, col, seed, gap=0.06):
    rng = np.random.default_rng(seed)
    x = x0
    while x < x1 - 4:
        w = rng.uniform(4, 9)
        if rng.uniform() > gap:
            p.lay(p.mask([(x, base), (x + w - 1, base), (x + w - 1, base - tall * rng.uniform(0.65, 1)), (x, base - tall * rng.uniform(0.65, 1))]), c3(col, rng.uniform(0.7, 1.4)))
        x += w
    p.box(x0 - 2, base, x1 - x0 + 4, 4, c3(col, 0.6), rim=0, ink=0.7)


def nave():
    """The hall beyond the hall: storey over storey of arcades, pale with distance."""
    air, far_ = (0.20, 0.135, 0.095), (0.30, 0.20, 0.135)
    p = opaque(520, 560, air, 210)
    haze(p, 260, 330, 420, (0.52, 0.33, 0.18), 0.55)
    for k in range(5):                           # the furthest arcade, its windows small and lit
        x = 52 + k * 104
        p.shape(lancet(x, 70, 96, 330, 0.9), mix(air, (0.5, 0.31, 0.17), 0.62), rim=0, ink=0.8, rough=0.05)
        p.shape(lancet(x, 38, 150, 330, 0.9), (0.62, 0.41, 0.23), rim=0, ink=0.6, rough=0.05)
        p.line([(x, 150), (x, 330)], c3(far_, 0.8), 1.4)
    for y in (330, 392, 454):
        far_shelves(p, 0, 520, y + 44, 38, c3(far_, 0.72), y, 0.1)
    p.box(-4, 326, 528, 9, far_, rim=1)
    for x in range(8, 520, 16):
        p.line([(x, 304), (x, 326)], c3(far_, 0.75), 1.8)
    p.box(-4, 300, 528, 5, far_, rim=1)
    for x in (0, 520):
        pier(p, x, 74, 560, c3(far_, 0.72))
    p.shape([(37, 96), (37, 60), (150, -4), (370, -4), (483, 60), (483, 96), (400, 34), (260, 14), (120, 34)], c3(far_, 0.7), rim=0.8, ink=1)
    p.box(-4, 540, 528, 24, c3(far_, 0.62), rim=1)
    for x, y in ((150, 236), (372, 262)):
        lamp_on(p, x, y, 40, (1.0, 0.72, 0.4), 60, c3(far_, 0.4))
    fade(p, 0, 170, (0.05, 0.034, 0.026), 0.75, 0.0)
    plate(p, LIB + "nave.png")


def bays():
    """The near arcade of the round hall: one bay open on the nave beyond, one a corridor of books."""
    st = (0.215, 0.15, 0.112)
    p = opaque(680, 560, c3(st, 0.55), 211)
    p.blocks(np.ones(p.a.shape, np.float32), c3(st, 0.72), 56, 31, wild=0.1)
    hole = p.mask(lancet(170, 212, 92, 478, 0.8))
    p.shape(lancet(170, 244, 66, 520, 0.8), c3(st, 1.15), side=9, rim=1.6)
    p.shape(lancet(170, 224, 82, 520, 0.8), c3(st, 0.6), rim=0)
    p.shape(lancet(510, 244, 66, 542, 0.8), c3(st, 1.15), side=9, rim=1.6)
    aisle(p, 510, 540, 216, 454, c3(st, 0.55), (0.74, 0.46, 0.24), book=(0.2, 0.12, 0.085))
    for x in (170, 510):                         # a carved keystone
        p.shape([(x - 13, 58), (x + 13, 58), (x + 9, 96), (x - 9, 96)], c3(st, 1.5), side=6)
        p.shape([(x, 66), (x + 5, 76), (x, 86), (x - 5, 76)], GOLD, rim=0, ink=0.8, rough=0)
    keep = np.zeros(p.a.shape, np.float32)       # what stands in the open bay, in front of the far hall
    def solid(m):
        np.maximum(keep, m, out=keep)
    solid(p.box(50, 470, 240, 10, c3(st, 1.3), side=0, rim=1.4))
    for x in range(66, 290, 20):
        solid(p.shape([(x - 3, 480), (x + 3, 480), (x + 5, 504), (x + 3, 536), (x - 3, 536), (x - 5, 504)], c3(st, 1.05), side=2, rim=0.9))
    solid(p.box(46, 534, 248, 30, c3(st, 0.9), rim=1.2))
    for x in (117, 223):                         # slim tracery dividing the arch
        solid(p.box(x - 3, 176, 6, 300, c3(st, 1.0), side=2, rim=0.9))
    for q in ([(66, 200), (92, 172), (117, 196), (143, 160), (170, 150), (197, 160), (223, 196), (248, 172), (274, 200)],):
        m = p.a * 0
        for a, b in zip(q, q[1:]):
            m = np.maximum(m, p.beam(a, b, 6, c3(st, 1.05), rim=0.9))
        solid(m)
    for x in (0, 340, 680):
        pier(p, x, 62, 560, c3(st, 1.05), GOLD if x == 340 else c3(GOLD, 0.6))
    p.box(-4, 0, 688, 14, c3(st, 0.8), rim=1.2)
    p.box(-4, 540, 688, 24, c3(st, 0.95), rim=1.4)
    fade(p, 0, 150, (0.03, 0.02, 0.016), 0.72, 0.0)
    plate(p, LIB + "bays.png", hole=np.clip(hole - cv2.dilate(keep, np.ones((9, 9))), 0, 1))


def vault():
    """The archive: cold aisles between the stacks, and a stair going further down."""
    st, cold = (0.14, 0.155, 0.19), (0.42, 0.52, 0.68)
    p = opaque(680, 520, c3(st, 0.5), 212, rim=(0.62, 0.72, 0.9))
    p.blocks(np.ones(p.a.shape, np.float32), c3(st, 0.7), 60, 32, wild=0.1)
    p.shape(lancet(170, 286, 44, 520, 0.55), c3(st, 1.2), side=8)
    aisle(p, 170, 520, 262, 462, c3(st, 0.55), cold, n=7, step=0.76, book=(0.12, 0.15, 0.215), sharp=0.55)
    p.shape(lancet(510, 286, 44, 520, 0.55), c3(st, 1.2), side=8)
    m = p.shape(lancet(510, 262, 58, 520, 0.55), c3(st, 0.42), rim=0)
    haze(p, 590, 210, 190, cold, 0.4)
    for k in range(9):                           # steps winding down behind the wall
        y, x = 250 + k * 30, 640 - k * 27
        p.lay(p.mask([(x - 60, y), (x + 60, y), (x + 60, 520), (x - 60, 520)]) * m, mix(c3(st, 0.55), cold, 0.38 - k * 0.04))
        p.line([(x - 60, y), (x + 60, y)], mix(st, cold, 0.75 - k * 0.07), 2.2, 1.0, m)
    for r in range(3):
        far_shelves(p, 386, 470 - r * 8, 200 + r * 62, 46, (0.16, 0.2, 0.28), 60 + r)
    for x in (0, 340, 680):
        pier(p, x, 46, 520, c3(st, 1.2), (0.52, 0.42, 0.26))
    fade(p, 0, 130, (0.02, 0.022, 0.032), 0.7, 0.0)
    plate(p, LIB + "vault.png")


def buried():
    """The stone under the library is an older library, pressed flat: arches filled in, shelves gone to rock."""
    st = (0.15, 0.115, 0.098)
    p = opaque(680, 560, c3(st, 0.62), 213, rim=(0.34, 0.25, 0.18))
    p.blocks(np.ones(p.a.shape, np.float32), c3(st, 0.72), 68, 35, wild=0.12)
    for x, w, top in ((130, 170, 150), (420, 230, 90)):
        p.shape(lancet(x, w + 26, top - 16, 470, 0.7), c3(st, 1.05), side=6, rim=1)
        m = p.shape(lancet(x, w, top, 470, 0.7), c3(st, 0.5), rim=0)
        for r in range(4):
            y = 468 - r * 66
            rng = np.random.default_rng(x + r)
            u = x - w / 2 + 4
            while u < x + w / 2 - 6:
                b = rng.uniform(6, 13)
                if rng.uniform() > 0.3:
                    lean = rng.uniform(-4, 4)
                    t = rng.uniform(24, 48)
                    p.lay(p.mask([(u, y), (u + b - 1.5, y), (u + b - 1.5 + lean, y - t), (u + lean, y - t)]) * m, c3(st, rng.uniform(0.62, 1.05)))
                u += b
            p.line([(x - w / 2, y + 2), (x + w / 2, y + 3)], c3(st, 0.95), 3, 1, m)
    for k in range(7):                           # roots of old ink let down through it
        x = 40 + k * 97
        pts = [(x + 13 * np.sin(j * 0.9 + k) + j * (k % 3 - 1) * 4, j * 30) for j in range(6 + k % 4 * 3)]
        p.line(pts, (0.05, 0.04, 0.05), 4.5 - k % 3)
        p.line([(a + 1.5, b) for a, b in pts], (0.3, 0.21, 0.13), 0.8, 0.7)
    plate(p, LIB + "buried.png")


def abyss():
    """The deep archive: a stair and arches going down past where any lamp reaches."""
    st, blue = (0.10, 0.10, 0.135), (0.22, 0.27, 0.46)
    p = opaque(500, 520, (0.018, 0.018, 0.028), 214, rim=(0.36, 0.4, 0.62))
    haze(p, 290, 300, 300, blue, 0.55)
    aisle(p, 300, 520, 330, 500, (0.03, 0.032, 0.05), (0.2, 0.25, 0.42), n=8, vy=0.72, step=0.8, book=(0.05, 0.052, 0.075), sharp=0.7)
    for k, (x, w) in enumerate(((70, 44), (470, 40))):
        pier(p, x, w, 520, st)
    p.shape([(92, 0), (92, 70), (150, 34), (220, 56), (262, 20), (330, 44), (448, 60), (448, 0)], st, rim=1.2)
    for k, x in enumerate((118, 166, 238, 320, 372, 430)):
        pts = [(x + 9 * np.sin(j * 0.8 + k), 30 + j * 24) for j in range(5 + k * 5 % 9)]
        p.line(pts, (0.02, 0.02, 0.03), 4)
        p.line(pts, blue, 0.9, 0.7)
    for x, y in ((250, 420), (350, 380), (300, 330), (210, 350)):
        haze(p, x, y, 16, (0.6, 0.68, 1.0), 0.7)
    fade(p, 0, 160, (0.0, 0.0, 0.008), 0.7, 0.0)
    fade(p, 0, 0, (0.0, 0.0, 0.008), 0.95, 0.0, 0, 120)
    write(np.dstack([p.rgb, np.ones(p.a.shape, np.float32)]), LIB + "abyss.png", FINE)


def wing_time():
    c, air = (0.36, 0.235, 0.115), (0.075, 0.052, 0.034)
    p = opaque(650, 520, air, 221)
    haze(p, 330, 190, 380, (0.62, 0.4, 0.17), 0.5)
    for x, y, r, n, t in ((210, 210, 150, 26, 0.32), (452, 330, 118, 22, 0.4), (420, 96, 74, 16, 0.46), (92, 420, 92, 18, 0.42)):
        col = mix(c, (0.62, 0.4, 0.17), t) * 0.62
        wheel(p, x, y, r, n, col, 6, 0.2, hole=tuple(mix(air, (0.62, 0.4, 0.17), 0.22)))
    for x, y in ((318, 300), (560, 210)):        # rods and weights that hang between them
        p.line([(x, 0), (x, y)], c3(c, 0.5), 3)
        p.box(x - 11, y, 22, 60, c3(c, 0.8), side=7)
    for k in range(12):                          # a stair going up behind the wheels
        p.box(300 + k * 24, 500 - k * 25, 30, 7, c3(c, 0.7), rim=1)
    for x in (0, 650):
        pier(p, x, 90, 520, c3(c, 0.62), c3(GOLD, 0.7))
        rivets(p, x - 38 if x else 6, x - 6 if x else 40, 150, 16)
    p.shape([(45, 70), (140, 22), (325, 6), (510, 22), (605, 70), (605, -4), (45, -4)], c3(c, 0.5), rim=1.2)
    fade(p, 0, 140, (0.02, 0.013, 0.008), 0.7, 0.0)
    fade(p, 330, 520, (0.02, 0.013, 0.008), 0.0, 0.5)
    plate(p, LIB + "wing1.png")


def wing_shadows():
    v, dark = (0.34, 0.22, 0.56), (0.022, 0.017, 0.036)
    p = opaque(650, 520, dark, 222, rim=(0.62, 0.46, 0.92))
    haze(p, 325, 300, 330, v, 0.75)
    p.shape(ring(325, 210, 84, 140), (0.55, 0.42, 0.82), rim=0, ink=0, rough=0)
    p.shape(ring(346, 200, 76, 140), mix(dark, v, 0.55), rim=0, ink=0, rough=0)
    for row, (s, t) in enumerate(((0.34, 0.5), (0.55, 0.3), (0.8, 0.12))):      # columns, nearer and darker
        n = (9, 5, 3)[row]
        for k in range(n):
            x = 325 + (k - (n - 1) / 2) * (72, 128, 236)[row] + (6, -14, 10)[row]
            if abs(x - 325) < (18, 50, 90)[row]:
                continue
            w, col = 26 * s, mix((0.03, 0.022, 0.045), v, t)
            foot = 402 + 128 * s
            p.box(x - w / 2, 0, w, foot, col, rim=1.3 * s, ink=0, side=w * 0.4)
            p.box(x - w, foot - 12 * s, w * 2, 12 * s, col, rim=s, ink=0)
            p.lay(p.mask([(x - w, foot), (x + w, foot), (x + w + (x - 325) * 0.7, 520), (x - w + (x - 325) * 0.7, 520)]), dark, 0.55)
    for x0, w, d in ((60, 92, 330), (500, 96, 280)):     # cloths let down from the dark
        pts = [(x0 + w * u, 0) for u in (0, 1)] + [(x0 + w * (1 - u) + 7 * np.sin(u * 9), d - 60 * abs(np.sin(u * 7))) for u in np.linspace(0, 1, 16)]
        m = p.shape(pts, (0.075, 0.05, 0.12), rim=0.8, side=10)
        for k in range(1, 5):
            p.line([(x0 + w * k / 5, 0), (x0 + w * k / 5 + 5, d)], (0.03, 0.02, 0.05), 2, 0.8, m)
    for x in (0, 650):
        pier(p, x, 58, 520, (0.075, 0.056, 0.105), (0.3, 0.2, 0.48))
    fade(p, 0, 170, (0.008, 0.006, 0.014), 0.85, 0.0)
    plate(p, LIB + "wing2.png")


def wing_memory():
    r, air = (0.40, 0.21, 0.19), (0.085, 0.05, 0.05)
    p = opaque(650, 520, air, 223, rim=(1.0, 0.72, 0.6))
    p.blocks(p.a * 1, c3(r, 0.34), 62, 34, wild=0.08)
    p.shape(lancet(325, 300, 40, 520, 0.6), c3(r, 0.66), side=8)
    aisle(p, 325, 520, 272, 464, c3(r, 0.27), (0.84, 0.5, 0.4), n=7, step=0.76, book=(0.24, 0.12, 0.11), sharp=0.6)
    for side in (0, 1):                          # walls of small drawers, one left open here and there
        for row in range(9):
            for k in range(4):
                x, y = 38 + k * 31 + side * 452, 176 + row * 37
                open_ = (row * 5 + k * 3 + side) % 11 == 0
                p.box(x, y, 28, 33, c3(r, p.rng.uniform(0.44, 0.6)), side=3, rim=0.8, ink=1)
                p.box(x + 8, y + 7, 12, 6, (0.6, 0.48, 0.4), rim=0, ink=0.6, rough=0)
                if open_:
                    p.box(x - 2, y + 15, 32, 21, c3(r, 0.8), side=4, rim=1)
                    p.shape([(x + 5, y + 16), (x + 9, y - 4), (x + 20, y - 2), (x + 22, y + 16)], (0.68, 0.58, 0.5), rim=0, ink=0.8)
    for y0, sag, n in ((74, 34, 13), (112, 26, 11)):     # letters hung along threads
        q = [(30 + 590 * u, y0 + sag * np.sin(u * np.pi)) for u in np.linspace(0, 1, n + 2)]
        p.line(q, (0.3, 0.2, 0.18), 1)
        for k, (x, y) in enumerate(q[1:-1]):
            a = 0.16 * np.sin(k * 2.1)
            o = lambda dx, dy: (x + dx * np.cos(a) - dy * np.sin(a), y + dx * np.sin(a) + dy * np.cos(a))
            p.shape([o(-9, 0), o(9, 0), o(9, 24), o(-9, 24)], c3((0.6, 0.42, 0.36), 0.78 + 0.1 * (k % 3)), side=3, rim=0.7, ink=0.9)
    for x in (0, 650):
        pier(p, x, 54, 520, c3(r, 0.5), c3(GOLD, 0.6))
    fade(p, 0, 120, (0.025, 0.012, 0.012), 0.7, 0.0)
    plate(p, LIB + "wing3.png")


def wing_matter():
    cu, gl, air = (0.42, 0.235, 0.13), (0.24, 0.62, 0.52), (0.04, 0.05, 0.048)
    p = opaque(650, 520, air, 224)
    haze(p, 325, 330, 360, (0.1, 0.36, 0.3), 0.7)
    for x, h, w in ((120, 330, 74), (212, 250, 54), (430, 290, 66), (535, 390, 80)):      # far furnaces and stacks
        col = mix(cu, (0.1, 0.36, 0.3), 0.55) * 0.55
        p.shape([(x - w / 2, 520), (x - w * 0.42, 520 - h), (x + w * 0.42, 520 - h), (x + w / 2, 520)], col, side=w * 0.3, rim=1)
        for k in range(1, 4):
            p.box(x - w / 2, 520 - h * k / 4, w, 6, c3(col, 1.4), rim=0.8, ink=0.8)
        p.arch(x, 506, w * 0.5, w * 0.62, (0.9, 0.5, 0.2), frame=c3(col, 1.5), thick=5, lit=(0.96, 0.56, 0.22), bars=3)
        haze(p, x, 480, w, (1.0, 0.55, 0.2), 0.35)
    for y, wide in ((112, 20), (150, 13), (238, 16)):    # pipes, elbowing down
        p.beam((0, y), (650, y), wide, c3(cu, 0.62), under=wide * 0.55)
        for x in range(40, 650, 122):
            p.box(x, y - wide * 0.7, 9, wide * 1.4, c3(cu, 0.95), side=3)
    for x, y0, y1 in ((292, 150, 520), (604, 112, 400)):
        p.beam((x, y0), (x, y1), 15, c3(cu, 0.6), side=6)
    for k, (x, h, a) in enumerate(((330, 150, -0.1), (352, 220, 0.08), (382, 168, 0.26), (306, 96, -0.4))):   # a great crystal under glass
        d = np.array([np.sin(a), -np.cos(a)])
        e = np.array([-d[1], d[0]]) * (17 - k)
        b = np.array([x, 512.0])
        p.shape([b - e, b - e * 0.8 + d * h * 0.8, b + d * h, b + e * 0.8 + d * h * 0.8, b + e], c3(gl, 0.72 + 0.1 * k), side=9, rim=1.6)
    haze(p, 350, 420, 130, gl, 0.4)
    for x in (0, 650):
        pier(p, x, 76, 520, c3(cu, 0.5), c3(gl, 0.7))
        for y in range(210, 480, 24):
            q = 30 if x == 0 else 620
            p.shape(ring(q, y, 2.6, 10), c3(cu, 1.2), rim=0, ink=0.8, rough=0)
    p.shape([(38, 84), (160, 30), (325, 14), (490, 30), (612, 84), (612, -4), (38, -4)], c3(cu, 0.42), rim=1.2)
    fade(p, 0, 120, (0.01, 0.014, 0.014), 0.6, 0.0)
    plate(p, LIB + "wing4.png")


def wing_dreams():
    p = opaque(650, 520, (0.055, 0.05, 0.13), 225, rim=(0.8, 0.82, 1.0))
    fade(p, 120, 520, (0.30, 0.21, 0.42), 0.0, 0.85)
    for _ in range(90):
        x, y, r = p.rng.uniform(0, 650), p.rng.uniform(0, 330), p.rng.choice([0.8, 1.1, 1.7])
        p.lay(p.mask(ring(x, y, r, 9)), (0.86, 0.88, 1.0), p.rng.uniform(0.4, 0.95))
    haze(p, 420, 176, 210, (0.5, 0.52, 0.86), 0.6)
    m = p.shape(ring(420, 176, 92, 140), (0.70, 0.74, 0.95), rim=0, ink=0, rough=0.05)     # a moon too near
    for x, y, r in ((392, 150, 18), (452, 200, 25), (440, 128, 10), (380, 214, 12)):
        p.lay(p.mask(ring(x, y, r)) * m, (0.60, 0.64, 0.88))
    for y, n, t in ((400, 7, 0.45), (446, 6, 0.7), (494, 6, 0.95)):       # beds of cloud
        q = [(-20, 540)]
        for k in range(n * 2 + 2):
            u = -20 + k * 690 / (n * 2 + 1)
            q.append((u, y - (26 if k % 2 else 0) - 8 * np.sin(k * 1.9)))
        xs = np.linspace(-20, 670, 120)
        ys = np.interp(xs, [a for a, _ in q[1:]], [b for _, b in q[1:]]) - 7 * np.abs(np.sin(xs * 0.05 + y))
        p.shape(list(zip(xs, ys)) + [(670, 540), (-20, 540)], mix((0.17, 0.13, 0.29), (0.36, 0.3, 0.52), t * 0.6), rim=1.4, ink=0)
    for x, y, w in ((150, 300, 120), (300, 392, 84), (556, 350, 104)):    # islands with a house, a door, a stair to nothing
        p.shape([(x - w / 2, y), (x + w / 2, y), (x + w * 0.22, y + w * 0.34), (x + w * 0.04, y + w * 0.6), (x - w * 0.2, y + w * 0.3)], (0.19, 0.145, 0.29), side=w * 0.2, rim=1.2)
        p.box(x - w / 2 - 3, y - 5, w + 6, 8, (0.27, 0.36, 0.44), rim=1.2)
    p.box(120, 236, 42, 60, (0.27, 0.2, 0.38), side=12)
    p.shape([(110, 240), (150, 190), (172, 240)], (0.36, 0.26, 0.5), side=12)
    p.arch(142, 296, 15, 28, (1.0, 0.8, 0.5), lit=(1.0, 0.8, 0.5))
    p.arch(300, 388, 26, 52, (0.98, 0.78, 0.55), frame=(0.36, 0.28, 0.5), thick=5, lit=(0.98, 0.78, 0.55))
    for k in range(8):
        p.box(530 + k * 13, 336 - k * 15, 18, 6, (0.38, 0.32, 0.55), rim=1)
    for x in (0, 650):                           # the terrace we look out from
        pier(p, x, 50, 520, (0.17, 0.125, 0.25), (0.46, 0.5, 0.76))
    p.shape([(25, 120), (60, 58), (150, 22), (325, 8), (500, 22), (590, 58), (625, 120), (625, -4), (25, -4)], (0.13, 0.095, 0.2), rim=1.4)
    plate(p, LIB + "wing5.png")


def wing_deleted():
    st, page = (0.33, 0.32, 0.31), (0.80, 0.785, 0.745)
    p = opaque(650, 520, c3(st, 0.55), 226, rim=(0.95, 0.93, 0.88))
    p.blocks(p.a * 1, c3(st, 0.66), 60, 34, wild=0.1)
    a = np.linspace(0, 2 * np.pi, 70)[:-1]       # the wall is gone, and behind it there is only paper
    torn = lambda g: [(350 + (228 + g) * np.cos(v) * (1 + 0.07 * np.sin(v * 5 + 1) + 0.035 * np.sin(v * 13)), 262 + (176 + g) * np.sin(v) * (1 + 0.09 * np.sin(v * 4) + 0.04 * np.sin(v * 11 + 2))) for v in a]
    p.shape(torn(15), c3(st, 0.95), side=0, rim=1.6)
    m = p.shape(torn(0), mix(page, st, 0.42), rim=0, ink=2)
    haze(p, 350, 270, 190, page, 0.5)
    ghost = (0.44, 0.42, 0.42)                   # halls somebody drew and never built, and began to rub out
    for i, s in enumerate((1, 0.72, 0.52, 0.37)):
        p.line([(350 + (x - 350) * s, 330 + (y - 330) * s) for x, y in lancet(350, 250, 118, 500, 0.8)], ghost, 1.8 - i * 0.3, 0.85 - 0.1 * i, m)
    for side in (-1, 1):
        for y in (230, 300, 370, 440):
            p.line([(350 + side * 125, y), (350 + side * 46, 330 + (y - 330) * 0.37)], ghost, 1.1, 0.6, m)
    for k in range(9):
        x = 208 + k * 34
        p.line([(x, 208 + 22 * (k % 3)), (x + 22, 206 + 22 * (k % 3))], page, 9, 0.75, m)      # the rubber's strokes
    for k, (x, y, r) in enumerate(((92, 96, 0.3), (126, 176, -0.4), (580, 120, 0.5), (598, 300, -0.2), (60, 330, 0.7), (540, 440, 0.2))):
        q = np.array([[-20, -12], [20, -12], [20, 12], [-20, 12]]) @ np.array([[np.cos(r), np.sin(r)], [-np.sin(r), np.cos(r)]])
        p.shape(q + (x, y), c3(st, 0.98), side=5, rim=1.2)
    for x, d in ((150, 210), (256, 120), (470, 160), (520, 90)):       # ink running down
        p.line([(x, 0), (x + 2, d)], (0.05, 0.045, 0.055), 7)
        p.shape(ring(x + 2, d, 6, 14, 9), (0.05, 0.045, 0.055), rim=0.6, ink=0)
    for x in (0, 650):
        pier(p, x, 56, 520, c3(st, 0.9))
    fade(p, 0, 120, (0.04, 0.04, 0.042), 0.6, 0.0)
    plate(p, LIB + "wing6.png")


def crowns():
    """What tops the bookcases, one row for each wing, in greys for the wing to colour. Each 220 by 56."""
    global EDGE
    EDGE = cv2.BORDER_CONSTANT
    g = (0.56, 0.52, 0.48)
    p = Pic(220, 336, 230, rim=(1, 0.95, 0.85))
    row = lambda k: (k + 1) * 56 - 3
    y = row(0)                                   # time: half a dial
    p.shape([(20, y)] + [(110 - 60 * np.cos(v), y - 48 * np.sin(v)) for v in np.linspace(0, np.pi, 24)] + [(200, y)], g, side=12)
    for v in np.linspace(0, np.pi, 7):
        p.line([(110 - 38 * np.cos(v), y - 30 * np.sin(v)), (110 - 50 * np.cos(v), y - 40 * np.sin(v))], wide=2)
    y = row(1)                                   # shadows: thorns
    for x, h in ((22, 26), (54, 36), (110, 50), (166, 36), (198, 26)):
        p.shape([(x - 13, y), (x - 3, y - h * 0.4), (x, y - h), (x + 3, y - h * 0.4), (x + 13, y)], c3(g, 0.8), side=5)
    y = row(2)                                   # memory: an envelope's flap and its seal
    p.shape([(12, y), (12, y - 16), (110, y - 46), (208, y - 16), (208, y)], g, side=12)
    p.line([(14, y - 14), (110, y - 8), (206, y - 14)], wide=1.6)
    p.shape(ring(110, y - 22, 11), c3(g, 1.45), side=4)
    y = row(3)                                   # matter: a pipe and its valve
    p.beam((10, y - 14), (210, y - 14), 16, g, under=8)
    for x in (24, 74, 146, 196):
        p.box(x - 6, y - 25, 12, 24, c3(g, 1.25), side=4)
    wheel(p, 110, y - 28, 20, 10, c3(g, 1.3), 4)
    y = row(4)                                   # dreams: a sleeping moon among curls
    p.shape([(30, y)] + [(110 + 78 * np.cos(v), y - 6 - 16 * np.sin(v) - 6 * abs(np.sin(v * 3))) for v in np.linspace(np.pi, 0, 30)] + [(190, y)], g, side=12)
    m = p.shape(ring(110, y - 28, 21), c3(g, 1.5), side=0)
    p.lay(m * p.mask(ring(120, y - 33, 18)), c3(g, 0.6))
    y = row(5)                                   # deleted: broken off
    p.shape([(12, y), (12, y - 22), (58, y - 25), (66, y - 14), (74, y - 19), (82, y - 4), (150, y - 3), (158, y - 11), (170, y - 8), (208, y - 17), (208, y)], g, side=10)
    p.done(LIB + "crowns.png", 0.3, FINE)


def roses():
    """The great window at the end of each wing, over its last book: six windows, no two alike. Each 300 by 300."""
    global EDGE
    EDGE = cv2.BORDER_CONSTANT
    st = (0.36, 0.28, 0.23)
    p = Pic(900, 600, 231)
    at = lambda k: (150 + k % 3 * 300, 150 + k // 3 * 300)
    pol = lambda c, r, a: (c[0] + r * np.cos(a), c[1] + r * np.sin(a))
    def lead(pts, m, w=3.4):
        p.line(pts, (0.09, 0.07, 0.065), w, 1.0, m)
    def frame(outer, inner, col, glass):
        p.shape(outer, col, side=16, rim=2.2, ink=2.2)
        m = p.shape(inner, glass, rim=0, ink=2.6, rough=0.04)
        yy, xx = np.mgrid[:p.a.shape[0], :p.a.shape[1]] / S
        c = np.mean(np.array(inner), 0)
        p.lay(m * np.clip(1 - np.hypot(xx - c[0], yy - c[1]) / 120, 0, 1).astype(np.float32), (1.0, 0.96, 0.9), 0.4)
        return m
    c = at(0)                                    # time: day and night on the same dial
    m = frame(ring(*c, 142, 72), ring(*c, 118, 72), st, (0.94, 0.68, 0.32))
    p.lay(m * p.mask([(c[0], 0), (c[0], 300), (0, 300), (0, 0)]), (0.13, 0.15, 0.34), 0.9)
    p.shape(ring(c[0] + 52, c[1] - 34, 19), (1.0, 0.92, 0.66), rim=0, ink=1.4, rough=0, inside=m)
    for k in range(9):
        p.lay(p.mask(ring(c[0] - 20 - k * 37 % 86, c[1] - 70 + k * 53 % 140, 2.2, 8)) * m, (0.95, 0.95, 1.0))
    for k in range(12):
        a = k * np.pi / 6
        lead([pol(c, 86, a), pol(c, 118, a)], m)
    lead(ring(*c, 86, 60), m)
    lead([(c[0], 30), (c[0], 270)], m, 5)
    p.shape(ring(*c, 11), GOLD, rim=0, ink=1.6)
    c = at(1)                                    # shadows: a keyhole nobody has the key to
    leaf_ = lambda w, h: [(c[0] + s * w * np.cos(t) ** 1.3, c[1] + h * np.sin(t)) for s, ts in ((1, np.linspace(-np.pi / 2 + 1e-3, np.pi / 2 - 1e-3, 26)), (-1, np.linspace(np.pi / 2 - 1e-3, -np.pi / 2 + 1e-3, 26))) for t in ts]
    m = frame(leaf_(96, 146), leaf_(72, 118), (0.2, 0.15, 0.26), (0.44, 0.29, 0.72))
    p.shape(ring(*c, 46), (0.72, 0.58, 0.98), rim=0, ink=2, rough=0.04, inside=m)
    p.shape([(c[0] - 6, c[1])] + ring(c[0], c[1] - 14, 14) + [(c[0] + 6, c[1]), (c[0] + 13, c[1] + 34), (c[0] - 13, c[1] + 34)], (0.05, 0.035, 0.09), rim=0, ink=0)
    for k in range(10):
        a = k * np.pi / 5 + 0.3
        lead([pol(c, 48, a), pol(c, 150, a)], m)
    c = at(2)                                    # memory: a flower of six petals, each a different day
    pet = lambda r, d: [q for k in range(6) for q in [pol(pol(c, d, k * np.pi / 3), r, k * np.pi / 3 + t) for t in np.linspace(-1.2, 1.2, 12)]]
    m = frame(pet(66, 80), pet(48, 76), c3((0.42, 0.26, 0.24)), (0.86, 0.46, 0.38))
    for k in range(6):
        a = k * np.pi / 3
        q = p.mask(ring(*pol(c, 80, a), 40)) * m
        p.lay(q, [(0.95, 0.62, 0.4), (0.74, 0.34, 0.34), (0.96, 0.76, 0.56), (0.62, 0.3, 0.38), (0.9, 0.5, 0.36), (0.8, 0.6, 0.6)][k], 0.75)
        lead(ring(*pol(c, 80, a), 40), m)
        lead([pol(c, 20, a + np.pi / 6), pol(c, 74, a + np.pi / 6)], m)
    p.shape(ring(*c, 28), (1.0, 0.86, 0.68), rim=0, ink=2.4, rough=0.04)
    c = at(3)                                    # matter: a cut stone, bolted into copper
    hexa = lambda r, a0=np.pi / 6: [pol(c, r, a0 + k * np.pi / 3) for k in range(6)]
    m = frame(hexa(146), hexa(118), (0.42, 0.25, 0.15), (0.26, 0.66, 0.56))
    for k in range(6):
        a = np.pi / 6 + k * np.pi / 3
        t = p.mask([pol(c, 118, a), pol(c, 118, a + np.pi / 3), pol(c, 56, a + np.pi / 6)]) * m
        p.lay(t, c3((0.26, 0.66, 0.56), (0.62, 1.3, 0.8, 1.45, 0.7, 1.12)[k]), 0.8)
        for q in (pol(c, 56, a + np.pi / 6), pol(c, 56, a - np.pi / 6)):
            lead([pol(c, 118, a), q], m)
        p.shape(ring(*pol(c, 132, a), 6, 14), GOLD, rim=0, ink=1.4)
    lead(hexa(56, 0) + [hexa(56, 0)[0]], m)
    c = at(4)                                    # dreams: the moon asleep in its own window
    moon = lambda r, d, r2: [pol((c[0], c[1]), r, t) for t in np.linspace(0.75, 2 * np.pi - 0.75, 50)] + [pol((c[0] + d, c[1]), r2, t) for t in np.linspace(2 * np.pi - 1.18, 1.18, 40)]
    m = frame(ring(*c, 142, 72), ring(*c, 120, 72), (0.27, 0.22, 0.38), (0.24, 0.27, 0.58))
    p.shape(moon(104, 40, 78), (0.80, 0.84, 1.0), rim=0, ink=2.4, rough=0.05, inside=m)
    for x, y, r in ((44, -20, 9), (74, 26, 6), (30, 38, 5), (62, -58, 5)):
        p.shape([pol((c[0] + x, c[1] + y), r if j % 2 else r * 0.4, j * np.pi / 4) for j in range(8)], (1.0, 0.92, 0.72), rim=0, ink=0.8, rough=0)
    for k in range(3):
        lead([pol((c[0] + 210, c[1] + 40 * k - 40), 120 + 26 * k, t) for t in np.linspace(2.2, 4.1, 20)], m, 2.2)
    c = at(5)                                    # deleted: half of it was never finished, and what was is broken
    m = frame(ring(*c, 142, 72), ring(*c, 118, 72), (0.40, 0.39, 0.37), (0.13, 0.13, 0.14))
    p.lay(m * p.mask([(c[0] - 118, c[1] - 30), (c[0] - 66, c[1] + 12), (c[0] - 30, c[1] - 14), (c[0] + 14, c[1] + 34), (c[0] + 58, c[1] + 8), (c[0] + 120, c[1] + 46), (c[0] + 120, c[1] + 130), (c[0] - 120, c[1] + 130)]), (0.88, 0.87, 0.83), 0.95)
    for k in range(8):
        a = k * np.pi / 4
        lead([pol(c, 0 if k % 3 else 40, a), pol(c, 118 if k < 5 else 78, a)], m)
    for k in range(4):
        x, y, a = c[0] - 40 + k * 33, c[1] - 62 + k * 47 % 60, k * 1.3
        p.shape([pol((x, y), 13, a), pol((x, y), 9, a + 2.2), pol((x, y), 11, a + 4)], (0.80, 0.79, 0.76), rim=0.8, ink=1)
    p.done(LIB + "roses.png", by=FINE)


def dream_tree():
    """The tree by the door of the wing of dreams: it grows round and round, and its leaves are small lamps."""
    global EDGE
    EDGE = cv2.BORDER_CONSTANT
    p = Pic(300, 470, 232, rim=(0.8, 0.82, 1.0))
    bark = (0.24, 0.16, 0.3)
    def limb(pts, w0, w1):
        pts = np.array(pts, float)
        n = np.gradient(pts, axis=0)
        n = np.stack([-n[:, 1], n[:, 0]], 1) / np.hypot(*n.T)[:, None]
        w = np.linspace(w0, w1, len(pts))[:, None] / 2
        p.shape(np.vstack([pts + n * w, (pts - n * w)[::-1]]), bark, side=5, rim=1.3)
    spiral = lambda x, y, r, a0, turn, n=30: [(x + r * (1 - 0.86 * t) * np.cos(a0 + turn * t), y + r * (1 - 0.86 * t) * np.sin(a0 + turn * t)) for t in np.linspace(0, 1, n)]
    trunk = [(150 + 30 * np.sin(t * 4.2) * t, 466 - 300 * t) for t in np.linspace(0, 1, 26)]
    x, y = trunk[-1]
    limb([(154, 256), (142, 246)] + spiral(78, 206, 58, 0.55, 7.5), 13, 2)
    limb([(150, 276), (166, 264)] + spiral(222, 226, 48, 2.6, -7.2), 12, 2)
    limb(trunk[:-1] + spiral(x + 62, y - 6, 62, np.pi, 8.4), 30, 2)
    for s in (-1, 1):
        limb([(150 + s * (6 + 52 * t), 452 + 14 * t ** 2) for t in np.linspace(0, 1, 8)], 16, 2)
    rng = np.random.default_rng(5)
    for k in range(46):
        a, c = rng.uniform(0, 6.28), ((78, 206, 66), (222, 226, 56), (x + 62, y - 6, 74))[k % 3]
        q = np.array([c[0] + c[2] * np.cos(a), c[1] + c[2] * 0.95 * np.sin(a)])
        t = rng.uniform(0, 6.28)
        d, e = np.array([np.cos(t), np.sin(t)]), np.array([-np.sin(t), np.cos(t)])
        r = rng.uniform(7, 12)
        p.shape([q - d * r, q + e * r * 0.45, q + d * r, q - e * r * 0.45], [(0.52, 0.6, 0.92), (0.40, 0.44, 0.76), (0.98, 0.84, 0.62)][0 if k % 7 else 2] if k % 2 else (0.40, 0.44, 0.76), rim=0.8, ink=0.9, rough=0)
    p.done(LIB + "dream_tree.png", by=FINE)


def library_depths():
    for f in (nave, bays, vault, buried, abyss, wing_time, wing_shadows, wing_memory, wing_matter, wing_dreams, wing_deleted, crowns, roses, dream_tree):
        f()


ALL = {"library_depths": library_depths, "ink_seed": ink_seed, "white_page": white_page, "unknown_writer": unknown_writer, "seven_doors": seven_doors, "sleepless_child": sleepless_child, "last_garden": last_garden, "turned_sea": turned_sea, "mechanical_city": mechanical_city, "glass_kingdom": glass_kingdom, "sleeping_city": sleeping_city, "last_letter": last_letter, "lost_names": lost_names, "black_mirrors": black_mirrors, "yesterday": yesterday, "tomorrow": tomorrow, "living_shadow": living_shadow, "library": library, "beings": beings, "severed_tale": severed_tale, "last_light": last_light}

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        (ALL.get(name) or globals()[name])()
