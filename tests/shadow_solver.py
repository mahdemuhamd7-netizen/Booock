#!/usr/bin/env python3
"""Every way of hanging the three pieces in book 2's record room, and which of them the lock takes.
Reads the numbers from record_room.gd, so changing the room and forgetting this is caught."""
import itertools, os, re

src = open(os.path.join(os.path.dirname(__file__), "../worlds/books/yesterday/record_room.gd")).read()
num = lambda name: float(re.search(r"const %s := (-?[\d.]+)" % name, src).group(1))
vec = lambda name: tuple(map(float, re.search(r"const %s := Vector2\((-?[\d.]+), (-?[\d.]+)\)" % name, src).groups()))
FACE, SLOPE, CLOSE, ALIKE = num("FACE"), num("SUN"), num("CLOSE"), num("ALIKE")
FLAME = vec("FLAME")
PEGS = [tuple(map(float, p)) for p in re.findall(r"Vector2\((-?[\d.]+), (-?[\d.]+)\)", re.search(r"const PEGS.*?= \[(.*?)\]", src).group(1))]
WANT = {m[0]: (float(m[1]), float(m[2])) for m in re.findall(r'"(\w+)": \[(-?[\d.]+), (-?[\d.]+)\]', re.search(r"const WANT := \{(.*?)\}", src).group(1))}


def shadows(peg, lit):
    x, y = peg
    yield y + SLOPE * (FACE - x), 1.0
    if lit:
        s = (FACE - FLAME[0]) / (x - FLAME[0])
        yield FLAME[1] + (y - FLAME[1]) * s, s


def fits(piece, peg, lit):
    y, size = WANT[piece]
    return any(abs(a - y) < CLOSE and abs(s / size - 1) < ALIKE for a, s in shadows(peg, lit))


ways = [(lit, hung) for lit in (False, True) for hung in itertools.permutations(range(len(PEGS)), 3)]   # bow, bit, stray
good = {(lit, h[0], h[1]) for lit, h in ways if fits("bow", PEGS[h[0]], lit) and fits("bit", PEGS[h[1]], lit)}
print("%d ways to hang the pieces; the lock takes: %s" % (len(ways), good))
assert good == {(True, 2, 3)}, "one way, and it needs the candle"
near = [(i, p) for p in WANT for i, peg in enumerate(PEGS) for y, s in shadows(peg, True) if abs(y - WANT[p][0]) < CLOSE and abs(s / WANT[p][1] - 1) >= ALIKE]
print("in the right place at the wrong size:", near)
