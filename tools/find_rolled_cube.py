#!/usr/bin/env python3
"""The rolling toy cubes of book 14 (docs/BOOK14_SLEEPLESS_CHILD.md): find_rolled_cube.py SIZE SIGNS SEED SECONDS MOST

A cube with six pictures rolls over a tray, a square at a time. Some squares bear a picture: the cube comes onto one only
if that picture would then be on top. It is to come to the last square with the picture drawn there on top. Prints the
tray whose shortest way is the longest, though no more than MOST rolls, and the way. No state is ever shut in, as every
roll can be rolled back.
"""
import random, sys, time
from collections import deque

DIRS = {"l": (-1, 0), "r": (1, 0), "u": (0, -1), "d": (0, 1)}


def roll(f, m):                                  # faces: top, bottom, up side, down side, left, right
    t, b, n, s, w, e = f
    return {"r": (w, e, n, s, b, t), "l": (e, w, n, s, t, b), "u": (s, n, t, b, w, e), "d": (n, s, b, t, w, e)}[m]


def ways(g, size, start):
    first = (start, (0, 1, 2, 3, 4, 5))
    seen, q = {first: ""}, deque([first])
    while q:
        (x, y), f = q.popleft()
        for m, (dx, dy) in DIRS.items():
            c = (x + dx, y + dy)
            if not (0 <= c[0] < size and 0 <= c[1] < size) or g.get(c) == "#":
                continue
            h = roll(f, m)
            if c in g and g[c] != str(h[0]):
                continue
            if (c, h) not in seen:
                seen[(c, h)] = seen[((x, y), f)] + m
                q.append((c, h))
    return seen


def solve(g, size, start, goal):
    """the shortest way"""
    s = [w for (c, f), w in ways(g, size, start).items() if c == goal]
    return min(s, key=len) if s else None


def main():
    size, signs, seed, secs, most = *map(int, sys.argv[1:4]), float(sys.argv[4]), int(sys.argv[5])
    r, best, end = random.Random(seed), (0, None), time.time() + secs
    cells = [(x, y) for x in range(size) for y in range(size)]

    def fresh():
        c = r.sample(cells, signs + 2 + size)
        g = {c[1]: str(r.randrange(6))}
        g.update({p: str(r.randrange(6)) for p in c[2:2 + signs]})
        g.update({p: "#" for p in c[2 + signs:]})
        return g, c[0], c[1]

    while time.time() < end:
        g, s, t = fresh()
        now, still = 0, 0
        while still < 250 and time.time() < end:
            h, s2, t2 = dict(g), s, t
            p = r.choice(cells)
            k = r.randrange(4)
            if p not in (s, t):
                others = sum(v != "#" for q, v in h.items() if q != t)
                h.pop(p, None)
                if k == 0:
                    h[p] = "#"
                elif k == 1 and others < signs:
                    h[p] = str(r.randrange(6))
            elif p == t:
                h[p] = str(r.randrange(6))
            w = solve(h, size, s2, t2)
            n = len(w) if w and len(w) <= most else 0
            if n >= now:
                still = 0 if n > now else still + 1
                g, now = h, n
            else:
                still += 1
            if n > best[0]:
                best = (n, (h, s2, t2, w))
    n, (g, s, t, w) = best
    print("\n".join("".join(g.get((x, y), ".") for x in range(size)) for y in range(size)))
    print("start", s, "goal", t, "way", w, n)


def check():                                     # a cube rolled round a corner square and back is as it was
    f = (0, 1, 2, 3, 4, 5)
    for a, b in ("lr", "ud"):
        assert roll(roll(f, a), b) == f
    assert roll(f, "r")[5] == 0 and roll(f, "u")[2] == 0 and roll(f, "d")[3] == 0 and roll(f, "l")[4] == 0


if __name__ == "__main__":
    check()
    main()
