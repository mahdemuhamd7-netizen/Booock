"""Builds the Wanderer's animation: every 1/60 s frame of it, from painted parts.

    python3 tools/build_hero.py            (then --import, then tools/build_wanderer_frames.gd)

The parts (cloaked bodies, hood, thigh, boot, foot, the arm with the brush, the open hand) are cut from the
painted sheets in art_src/hero_*.webp and moved a little every frame: legs by two joints, cloth by a wave that
runs through it. The moments and strides are those of WandererPoses, so feet do not slide.
Out: characters/wanderer/art/<animation>.png, one sheet each, and sheets.json (where each frame lies).
"""
import json, math, os, sys
from multiprocessing import Pool
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import cut_art

OUT = "characters/wanderer/art/"
U = 455 / 68.0                    # painting pixels to one pixel of the world
RIG = 1.15 * U                    # painting pixels to one unit of WandererPoses
PX = 3                            # frame pixels to one pixel of the world
W, H = 160, 120                   # a frame, in world pixels
FEET = (80, 90)
CW, CH = round(W * U), round(H * U)
OX, OY = FEET[0] * U, FEET[1] * U
THIGH, SHIN, ANKLE = 75.0, 74.0, 21.0
TAU = math.tau
ANIMS = {"idle": 120, "walk": 28, "run": 24, "jump": 18, "fall": 12, "land": 12, "dash": 11, "attack": 20,
         "attack_run": 20, "attack_b": 20, "attack_run_b": 20, "attack_up": 20, "attack_down": 16, "interact": 30,
         "stop": 14, "turn": 9, "look": 132, "look_down": 96}


def ss(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * t


# --- the parts ------------------------------------------------------------------------------------

def inside(shape, poly, soft=1.2):
    m = np.zeros(shape[:2], np.uint8)
    cv2.fillPoly(m, [np.round(np.array(poly) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
    return cv2.GaussianBlur(m, (0, 0), soft).astype(np.float32) / 255


def load(name):
    """The eight pictures of a sheet, colours multiplied by alpha, the stepped edges of the painting eased."""
    out = []
    for p in cut_art.pieces(cut_art.key("hero_" + name, ink=False), 8000):
        a = cv2.copyMakeBorder(p[4].astype(np.float32), 6, 6, 6, 6, cv2.BORDER_CONSTANT, value=0)
        a[..., 1] = np.minimum(a[..., 1], np.maximum(a[..., 0], a[..., 2]))      # no green in him: key fringe
        a[..., :3] *= a[..., 3:]
        a = cv2.GaussianBlur(a, (0, 0), 0.8)
        a[..., 3] = np.clip((a[..., 3] - 0.25) / 0.6, 0, 1)
        a[..., :3] = np.minimum(a[..., :3], a[..., 3:])
        out.append(a)
    return out


def poly(*xy):
    return np.array(xy, np.float32).reshape(-1, 2) + 6      # the border added by load()


def cut(a, p, soft=1.2):
    return a * inside(a.shape, p, soft)[..., None]


def without(a, p, soft=1.2):
    return a * (1 - inside(a.shape, p, soft)[..., None])


P = {}


def parts():
    idle, run, act, move = (load(n) for n in ("idle", "run", "act", "move"))
    s = idle[0]
    lining = cut(s, poly(40, 400, 60, 372, 100, 350, 160, 330, 185, 265, 225, 290, 200, 300, 197, 352, 200, 385, 200, 402, 165, 415, 150, 430, 62, 430))
    # where the legs stood, the lining goes on
    hole = inside(s.shape, poly(98, 340, 150, 340, 146, 408, 98, 412))
    dark = np.array([0.105, 0.098, 0.088, 1.0], np.float32)
    lining = lining * (1 - hole[..., None]) + dark * hole[..., None] * 0.98
    strip = inside(s.shape, poly(180, 280, 232, 286, 224, 345, 216, 384, 209, 368, 203, 392, 196, 398))
    P["lining"] = np.maximum(lining, dark * strip[..., None])
    front = cut(s, poly(-6, -6, 270, -6, 270, 330, 240, 318, 236, 286, 226, 287, 214, 292, 196, 296, 186, 285, 180, 300, 166, 366, 150, 367,
                        132, 366, 128, 378, 118, 362, 104, 384, 92, 398, 86, 376, 80, 366, 70, 372, 40, 392, 0, 408, -6, 408))
    neck = poly(136, -6, 270, -6, 270, 100, 258, 122, 213, 151, 198, 157, 176, 140, 148, 126, 138, 118, 116, 90, 116, -6)
    P["hood"] = cut(s, neck)
    body = without(front, neck)
    collar = inside(s.shape, poly(142, 122, 176, 126, 214, 138, 214, 160, 196, 164, 160, 140))
    P["stand"] = body + dark * (collar * (1 - body[..., 3]))[..., None]
    back = move[7]
    P["hood_back"] = cut(back, poly(90, -6, 235, -6, 235, 90, 212, 122, 190, 128, 160, 128, 118, 118, 90, 96))
    # leaning, and running
    legs = poly(150, 372, 172, 335, 196, 300, 232, 306, 262, 296, 286, 300, 300, 330, 330, 470, 100, 470, 110, 400)
    lunge = without(act[7], legs)
    far = poly(286, 212, 325, 212, 330, 330, 280, 330, 290, 296, 284, 262)
    P["lunge"] = without(lunge, far)
    P["hanging"] = cut(lunge, far)
    r = run[0]
    r = without(r, poly(120, 292, 142, 272, 168, 262, 186, 236, 214, 224, 226, 262, 246, 232, 262, 228, 285, 236, 340, 300, 340, 380, 40, 380, 60, 300))
    r = without(r, poly(122, 268, 135, 248, 160, 238, 170, 250, 168, 292, 122, 292))
    _, lab, st, _ = cv2.connectedComponentsWithStats((r[..., 3] > 0.1).astype(np.uint8))
    r *= (lab == 1 + st[1:, 4].argmax())[..., None]          # no loose threads left in the air
    P["run"] = cv2.resize(r, None, fx=1.27, fy=1.27, interpolation=cv2.INTER_CUBIC).clip(0, 1)
    # legs
    thigh = cut(run[0], poly(232, 226, 262, 228, 296, 256, 298, 288, 280, 294, 248, 290, 240, 270, 222, 258))
    P["thigh"] = cv2.resize(thigh, None, fx=1.27, fy=1.27, interpolation=cv2.INTER_CUBIC).clip(0, 1)
    P["shin"] = cut(s, poly(190, 353, 242, 353, 240, 385, 228, 432, 198, 432, 196, 385), 0.8)
    P["foot"] = cut(s, poly(194, 417, 228, 417, 262, 436, 262, 460, 190, 460), 0.8)
    P["crouch"], P["crouch2"] = idle[4], idle[7]
    P["air"] = without(idle[6], poly(100, 332, 178, 318, 196, 340, 180, 430, 100, 430))
    P["air_boot"] = cut(idle[6], poly(100, 332, 178, 318, 196, 340, 180, 430, 100, 430))
    down = without(idle[5], poly(318, 170, 330, 150, 400, 140, 400, 222, 322, 222))
    P["down"] = down
    P["dash"] = move[6]
    brush = cut(act[2], poly(284, 150, 340, 140, 440, 140, 700, 140, 700, 215, 440, 215, 330, 208, 296, 196))
    end = brush.shape[1] - 196
    P["brush"] = np.concatenate([brush[:, : end - 85], brush[:, end:]], 1)      # a shorter shaft
    P["hand"] = cut(act[5], poly(264, 138, 440, 120, 440, 205, 330, 200, 268, 186))


# --- putting a frame together ----------------------------------------------------------------------

def new():
    return np.zeros((CH, CW, 4), np.float32)


def over(c, a, k=1.0):
    c *= 1 - a[..., 3:] * k
    c += a * k


def place(c, a, pivot, at, angle=0.0, scale=(1.0, 1.0), k=1.0, shade=1.0, field=None):
    """Lays part `a` so its point `pivot` falls on `at` (from the ground point between the feet)."""
    pivot = (pivot[0] + 6, pivot[1] + 6)
    if field is not None:
        ys, xs = np.mgrid[0 : a.shape[0] + 160, 0 : a.shape[1] + 160].astype(np.float32)
        xs, ys = xs - 80, ys - 80
        dx, dy = field(xs - 6, ys - 6)
        a = cv2.remap(a, (xs - dx).astype(np.float32), (ys - dy).astype(np.float32), cv2.INTER_LINEAR, borderValue=0)
        pivot = (pivot[0] + 80, pivot[1] + 80)
    co, si = math.cos(angle), math.sin(angle)
    m = np.array([[co * scale[0], -si * scale[1], 0], [si * scale[0], co * scale[1], 0]], np.float32)
    m[0, 2] = OX + at[0] - m[0, 0] * pivot[0] - m[0, 1] * pivot[1]
    m[1, 2] = OY + at[1] - m[1, 0] * pivot[0] - m[1, 1] * pivot[1]
    out = cv2.warpAffine(a, m, (CW, CH), flags=cv2.INTER_LINEAR, borderValue=0)
    if shade != 1.0:
        out[..., :3] *= shade
    over(c, out, k)


def leg(c, hip, foot, pitch, shade=1.0):
    ank = np.array([foot[0], foot[1] - ANKLE])
    hip = np.array(hip, float)
    v = ank - hip
    d = min(max(np.hypot(*v), 20.0), THIGH + SHIN - 0.5)
    v = v / max(np.hypot(*v), 1e-3)
    ank = hip + v * d
    a = (THIGH ** 2 - SHIN ** 2 + d * d) / (2 * d)
    h = math.sqrt(max(0.0, THIGH ** 2 - a * a))
    knee = hip + v * a + np.array([v[1], -v[0]]) * h        # bends forward
    if knee[0] < (hip + v * a)[0]:
        knee = hip + v * a - np.array([v[1], -v[0]]) * h
    sa = math.atan2(ank[1] - knee[1], ank[0] - knee[0]) - math.pi / 2
    ta = math.atan2(knee[1] - hip[1], knee[0] - hip[0])
    place(c, P["foot"], (213, 426), ank, pitch * sa, shade=shade)
    place(c, P["shin"], (216, 350), knee, sa, shade=shade)
    base = math.atan2(287 - 233, 268 - 240)
    place(c, P["thigh"], (268 * 1.27, 285 * 1.27), knee, ta - base, (1.0, 1.0), shade=shade)


def stride(u, contact, half, lift):
    """As WandererPoses._stride, and how far each foot is pitched with its shin."""
    out = []
    for k in range(2):
        q = (u + 0.5 * k) % 1.0
        if q < contact:
            s = q / contact
            out.append((mix(half, -half, s) * RIG, 0.0, 0.55 * ss(0.65, 1.0, s)))
        else:
            s = (q - contact) / (1 - contact)
            out.append((mix(-half, half, ss(0, 1, s)) * RIG, -math.sin(math.pi * s) * lift * RIG, mix(0.55, 0.0, ss(0.55, 1, s)) + 0.45 * math.sin(math.pi * s)))
    return out


def stand(c, feet, hip=0.0, hem=0.0, wave=(0.0, 0.0), bend=0.0, head=(0.0, 0.0, 0.0), back=0.0, eyes=1.0, spread=1.0, sq=(1.0, 1.0)):
    """The upright body. hem: the cloak's foot swung sideways; wave: phase and strength; head: dx, dy, turn."""
    y = -167 + hip
    def cloth(x, yy):
        low = np.clip((yy - 150) / 270, 0, 1)
        left = np.clip((215 - x) / 200, 0, 1)
        w = low * low
        up = np.clip((300 - yy) / 170, 0, 1)
        dx = (hem + np.sin(wave[0] - low * 2.6 - x * 0.012) * wave[1]) * w * (0.35 + left) + bend * up * up
        dy = np.cos(wave[0] - x * 0.022) * wave[1] * 0.55 * w * low * (0.2 + left)
        return dx, dy
    o = (178, 280)
    at = (0, y * sq[1])
    place(c, P["lining"], o, at, 0, sq, field=lambda x, yy: cloth(x + 26, yy))
    leg(c, (-22, y + 6), feet[1], feet[1][2], 0.72)
    leg(c, (30, y), feet[0], feet[0][2])
    place(c, P["stand"], o, at, 0, sq, field=cloth)
    n = (178, 140)
    nk = ((bend * 0.97 + head[0]) * sq[0], at[1] - 140 * sq[1] + head[1])
    if back <= 0.0:
        hood(c, "hood", n, nk, head[2], sq, eyes)
    else:       # the head comes round: narrow at the half way, then the face from the front
        q = abs(back * 2 - 1)
        s = (mix(0.8, 1.0, q) * sq[0], sq[1])
        if back < 0.5:
            hood(c, "hood", n, nk, head[2], s, eyes)
        else:
            hood(c, "hood_back", (160, 122), (nk[0] - 6, nk[1] + 6), head[2], s, eyes)


EYES = {"hood": [(216, 86), (241, 87)], "hood_back": [(143, 63), (172, 66)]}


def hood(c, name, pivot, at, turn, sq, eyes):
    a = P[name]
    if eyes < 1.0:
        a = a.copy()
        for x, y in EYES[name]:
            box = a[y - 10 : y + 24, x - 6 : x + 20]
            box[..., :3] *= mix(0.08, 1.0, eyes)
    place(c, a, pivot, at, turn, sq)


def flying(origin, reach, base):
    """Cloth streaming back from the shoulder: a wave that grows toward its end."""
    def make(phase, strength, lift=0.0):
        def f(x, y):
            far = np.clip((origin[0] - x) / reach, 0, 1.1)
            far = far * far * np.clip((base - y) / 60, 0, 1)
            dy = np.sin(phase + far * 3.4 + y * 0.012) * strength * far + lift * far
            return np.cos(phase + far * 3.0) * strength * 0.35 * far, dy
        return f
    return make


RUN_CAPE = flying((262, 150), 250, 420)
LUNGE_CAPE = flying((235, 160), 220, 460)
AIR_CAPE = flying((215, 130), 200, 470)
DASH_CAPE = flying((330, 100), 300, 400)
SHOULDER = {"lunge": (292, 172), "run": (262 * 1.27, 143 * 1.27), "stand": (222, 172), "down": (318, 172)}

STROKES = {"side0": (-128.0, 58.0, 0.70, -0.10), "side1": (112.0, -74.0, 0.62, 0.16), "up": (18.0, -198.0, 0.92, 0.0), "down": (-22.0, 202.0, 0.92, 0.0)}


def sweep(stroke, u):
    """WandererPoses._swing_arm: the way the arm points, how much of it is out."""
    a0, a1, flat, tilt = STROKES[stroke]
    a0, a1 = math.radians(a0), math.radians(a1)
    v = min(1, max(0, (u - 0.14) / 0.68))
    a = mix(a0, a1, 1 - (1 - min(1, v / 0.42)) ** 3)
    a -= math.copysign(0.45, a1 - a0) * ss(0, 0.14, u) * (1 - ss(0.14, 0.24, u))
    home = ss(0.52, 0.95, u)
    reach = ss(0, 0.13, u) * (1 - ss(0.62, 0.97, u))
    x, y = math.cos(a), math.sin(a) * flat
    x, y = x * math.cos(tilt) - y * math.sin(tilt), x * math.sin(tilt) + y * math.cos(tilt)
    gx, gy = (0.35, 0.9) if -90 < STROKES[stroke][1] < 90 else (-0.75, 0.9)
    return (mix(x, gx, home), mix(y, gy, home)), reach


def brush(c, at, way, reach, part="brush"):
    if reach < 0.03:
        return
    long = min(1.0, 0.45 + 0.55 * math.hypot(*way)) * mix(0.35, 1.0, reach)
    wide = mix(0.6, 0.94, reach)
    pivot = (288, 174) if part == "brush" else (268, 162)
    lefty = -1 if way[0] < 0 else 1        # never upside down when it goes behind him
    place(c, P[part], pivot, at, math.atan2(way[1], way[0]), (long, wide * lefty), k=ss(0.12, 0.45, reach))


def leaning(c, feet, hip=0.0, cape=(0.0, 6.0, 0.0), turn=0.0, bend=0.0, sq=(1.0, 1.0), arm=None):
    y = -168 + hip
    leg(c, (-20, y + 4), feet[1], feet[1][2], 0.72)
    leg(c, (18, y), feet[0], feet[0][2])
    o = (240, 290)
    body(c, "lunge", o, (bend * 0.2, y), turn, sq, LUNGE_CAPE(*cape), arm)


def body(c, name, o, at, turn, sq, field, arm):
    """A body and the arm that comes out of its shoulder, which turns with it."""
    s = SHOULDER[name]
    dx, dy = (s[0] - o[0]) * sq[0], (s[1] - o[1]) * sq[1]
    sh = (at[0] + dx * math.cos(turn) - dy * math.sin(turn), at[1] + dx * math.sin(turn) + dy * math.cos(turn))
    behind = arm is not None and arm[0][0] < -0.3
    if behind:
        brush(c, sh, *arm)
    if name == "lunge":
        place(c, P["hanging"], o, at, turn, sq, k=1.0 if arm is None else 1 - ss(0.0, 0.35, arm[1]))
    place(c, P[name], o, at, turn, sq, field=field)
    if arm is not None and not behind:
        brush(c, sh, *arm)


def frame(anim, i):
    n = ANIMS[anim]
    u = i / n
    c = new()
    s = math.sin
    if anim == "idle":
        b = s(TAU * u)
        eyes = 1 - ss(0.61, 0.625, u) * (1 - ss(0.65, 0.67, u))
        stand(c, [(42, 0, 0), (-44, 0, 0)], hip=4 + b * 3.2, hem=s(TAU * u + 1) * 5, wave=(TAU * u * 2, 5.5), bend=s(TAU * u - 0.6) * 3.5,
              head=(s(TAU * u - 1.1) * 1.5, -b * 1.6, s(TAU * u - 1.3) * 0.012), eyes=eyes)
    elif anim == "look":
        b = s(TAU * 2 * u)
        back = ss(0.06, 0.15, u) * (1 - ss(0.41, 0.5, u))
        up = ss(0.52, 0.62, u) * (1 - ss(0.86, 0.96, u))
        blink = max(ss(m - 0.012, m, u) * (1 - ss(m + 0.01, m + 0.022, u)) for m in (0.3, 0.505, 0.73))
        stand(c, [(42, 0, 0), (-44, 0, 0)], hip=4 + b * 3.2, hem=s(TAU * 2 * u + 1) * 5 + 8 * back, wave=(TAU * u * 4, 5.5),
              bend=s(TAU * 2 * u - 0.6) * 3.5 - 7 * back, head=(0, -b * 1.6 - 2 * up, -0.17 * up), back=back, eyes=1 - blink)
    elif anim == "look_down":
        b = s(TAU * u)
        eyes = 1 - ss(0.61, 0.625, u) * (1 - ss(0.65, 0.67, u))
        stand(c, [(44, 0, 0), (-44, 0, 0)], hip=11 + b * 2.4, hem=6 + s(TAU * u + 1) * 4, wave=(TAU * u * 2, 4.5), bend=14 + b * 1.6,
              head=(6, 6 + b, 0.24 + b * 0.012), eyes=eyes)
    elif anim == "walk":
        feet = stride(u, 0.5, 56 * 0.5 / 2 / 1.15, 5.0)
        beat = TAU * 2 * u
        stand(c, feet, hip=13 + math.cos(beat) * 5, hem=-15 + s(beat) * 5, wave=(beat, 9), bend=9,
              head=(math.cos(beat) * 1.5, s(beat) * 2, 0.03 + s(beat - 0.8) * 0.012))
    elif anim in ("run", "attack_run", "attack_run_b"):
        q = (i % 24) / 24
        feet = stride(q, 0.25, 96 * 0.25 / 2 / 1.15, 8.0)
        beat = TAU * 2 * (q - 0.125)
        y = -146 + math.cos(beat) * 7
        leg(c, (-14, y), feet[1], feet[1][2], 0.72)
        arm = None if anim == "run" else sweep("side1" if anim == "attack_run" else "side0", u)
        t = 0.03 + s(beat) * 0.018 + (0.0 if arm is None else 0.06 * ss(0.2, 0.4, u) * (1 - ss(0.5, 0.9, u)))
        leg(c, (12, y), feet[0], feet[0][2])
        body(c, "run", (282, 288), (0, y - 2), t, (1, 1), RUN_CAPE(TAU * 2 * q, 15, s(beat - 1.2) * 8), arm)
    elif anim in ("jump", "fall"):
        if anim == "jump":
            off, top = ss(0, 0.18, u), ss(0.35, 1, u)
            lift, st = mix(120, 14, ss(0.05, 1, u)), 9
            sq = (mix(mix(1.06, 0.93, off), 1, top), mix(mix(0.92, 1.07, off), 1, top))
            t, ph = mix(0.1, 0.0, top), TAU * u * 1.5
        else:
            w = s(TAU * u)
            lift, st, sq, t, ph = w * 5, 12, (1 + w * 0.006, 1 - w * 0.006), 0.0, TAU * u
        at = (6, -178)
        place(c, P["air"], (262, 235), at, t, sq, field=AIR_CAPE(ph, st, lift))
        place(c, P["air_boot"], (262, 235), at, t, sq)
        if anim == "jump" and i < 3:       # out of the crouch
            c = new()
            place(c, P["crouch"], (235, 292), (0, 0), 0, (1 - 0.05 * i, 1 + 0.13 * i))
    elif anim == "land":
        e = 1 - (1 - u) ** 3
        if i < 5:
            place(c, P["crouch2"], (225, 292), (0, 0), 0, (mix(1.08, 0.95, e), mix(0.92, 1.24, e)))
            return c
        q = ss(0.25, 1, u)
        stand(c, [(mix(58, 42, q), 0, 0), (mix(-56, -44, q), 0, 0)], hip=mix(24, 4, q), hem=mix(-20, 5, q), wave=(TAU * u, 7 * (1 - u) + 3), bend=mix(20, 0, q),
              sq=(mix(1.05, 1, q), mix(0.84, 1, q)),
              head=(0, mix(10, 0, q), mix(0.12, 0, q)))
    elif anim == "dash":
        place(c, P["dash"], (300, 130), (0, -178 + 8 * u), 0.0, (mix(1.1, 1.0, u), mix(0.93, 1.0, u)), field=DASH_CAPE(-TAU * 2 * u, 13))
    elif anim in ("attack", "attack_b", "attack_up"):
        kind = {"attack": "side1", "attack_b": "side0", "attack_up": "up"}[anim]
        arm = sweep(kind, u)
        wind = ss(0, 0.2, u) * (1 - ss(0.2, 0.35, u))
        out = ss(0.2, 0.41, u)
        rest = ss(0.55, 1, u)
        go = out * (1 - rest)
        if anim == "attack_up":
            f = [(34, 0, 0), (-46, 0, 0)]
            leaning(c, f, hip=8 + 10 * wind - 6 * go, cape=(TAU * u, 9, 10 * go), turn=-0.05 * go - 0.02, sq=(1 - 0.02 * go, 1 + 0.03 * go), arm=arm)
        else:
            f = [(mix(38, 76, go) - 10 * wind, 0, 0), (mix(-44, -62, go), 0, 0.35 * go)]
            leaning(c, f, hip=9 + 6 * wind + 18 * go, cape=(TAU * u * 1.3, 10, -14 * go + 8 * wind), turn=0.09 * go - 0.09 * wind, bend=60 * go - 30 * wind, arm=arm)
    elif anim == "attack_down":
        body(c, "down", (255, 235), (4, -172), 0.05 + 0.1 * s(math.pi * u), (1, 1), AIR_CAPE(TAU * u, 11, -60), sweep("down", u))
    elif anim == "interact":
        e, r = ss(0, 1, u), ss(0, 0.55, u)
        way = (mix(0.45, 1.0, e), mix(0.75, 0.08, e))
        leaning(c, [(mix(36, 44, e), 0, 0), (-46, 0, 0)], hip=9 + 3 * e, cape=(math.pi * u, 5, mix(0, 6, e)), turn=0.03 * e, bend=20 * e, arm=(way, r, "hand"))
    elif anim == "stop":
        sway = math.exp(-3.2 * u) * math.cos(u * 8.5)
        e = 1 - (1 - u) ** 2
        f = [(mix(74, 42, ss(0.3, 1, u)), 0, 0), (mix(-50, -44, e), 0, 0)]
        leaning(c, f, hip=mix(24, 6, e), cape=(u * 7, 10 * (1 - u) + 3, 75 * ss(0.15, 1, u)), turn=-0.13 * sway, bend=-20 * sway)
    elif anim == "turn":
        e = ss(0, 1, u)
        f = [(mix(-20, 70, e), 0, 0), (mix(44, -46, e), 0, 0)]
        leaning(c, f, hip=mix(18, 8, e), cape=(-u * 5, 14, mix(40, 0, e)), turn=mix(-0.12, 0.08, e), sq=(mix(0.62, 1, e), mix(1.03, 1, e)))
    return c


def small(c):
    """Down to frame size, colours divided by alpha again."""
    a = cv2.resize(c, (W * PX, H * PX), interpolation=cv2.INTER_AREA)
    # a touch of sharpness, so he stays crisp beside the painted city
    a = np.clip(a + (a - cv2.GaussianBlur(a, (0, 0), 1.0)) * 0.35, 0, 1)
    al = a[..., 3:]
    rgb = np.where(al > 0.004, a[..., :3] / np.maximum(al, 0.004), 0)
    out = np.dstack([np.clip(rgb * 1.12, 0, 1), al])         # lifted a little: he is the one to follow
    return (out * 255).round().astype(np.uint8)


def sheet(anim):
    fs = [small(frame(anim, i)) for i in range(ANIMS[anim])]
    m = np.max([f[..., 3] for f in fs], 0) > 3
    y, x = np.flatnonzero(m.any(1)), np.flatnonzero(m.any(0))
    assert x[0] > 0 and y[0] > 0 and x[-1] < W * PX - 1 and y[-1] < H * PX - 1, anim + " leaves its frame"
    x0, y0, w, h = x[0], y[0], x[-1] - x[0] + 1, y[-1] - y[0] + 1
    cols = max(1, min(len(fs), round(math.sqrt(len(fs) * h / w))))
    pad = 4
    rows = -(-len(fs) // cols)
    s = np.zeros((rows * (h + pad), cols * (w + pad), 4), np.uint8)
    for i, f in enumerate(fs):
        r, q = divmod(i, cols)
        s[r * (h + pad) : r * (h + pad) + h, q * (w + pad) : q * (w + pad) + w] = f[y0 : y0 + h, x0 : x0 + w]
    cv2.imwrite(OUT + anim + ".png", cv2.cvtColor(s, cv2.COLOR_RGBA2BGRA))
    return anim, [int(v) for v in (x0, y0, w, h, cols, pad)], s.shape


if __name__ == "__main__":
    parts()
    cv2.setNumThreads(1)
    names = sys.argv[1:] or list(ANIMS)
    where = json.load(open(OUT + "sheets.json")) if sys.argv[1:] else {}
    with Pool() as pool:
        for a, box, size in pool.imap_unordered(sheet, sorted(names, key=lambda a: -ANIMS[a]), 1):
            where[a] = box
            print(a, box, size)
    json.dump({"size": [W * PX, H * PX], **{k: v for k, v in sorted(where.items()) if k != "size"}}, open(OUT + "sheets.json", "w"), indent=1)
