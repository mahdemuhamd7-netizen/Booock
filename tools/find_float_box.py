"""Finds the boxes of book 12 (worlds/books/side/float_box.gd). Stones and bubbles lie in a box of cells with some walled.
Tipping the box to a side sends every stone that way until something stops it, and every bubble the other way.
Prints the box, how they lie, how they must lie, and the fewest tips that takes: TIPS of them, in the box where the
fewest other ways to lie are as far as that.
python3 tools/find_float_box.py WIDE HIGH WALLED STONES BUBBLES TIPS SECONDS SEED"""
import random
import sys
import time

WAYS = {"l": (-1, 0), "r": (1, 0), "u": (0, -1), "d": (0, 1)}

def tip(stones, bubbles, way, free):
    """One cell at a time, stones first, those in front before those behind."""
    dx, dy = WAYS[way]
    s, b = set(stones), set(bubbles)
    moved = True
    while moved:
        moved = False
        for own, x, y in ((s, dx, dy), (b, -dx, -dy)):
            for p in sorted(own, key=lambda q: -(q[0] * x + q[1] * y)):
                q = (p[0] + x, p[1] + y)
                if q in free and q not in s and q not in b:
                    own.remove(p)
                    own.add(q)
                    moved = True
    return tuple(sorted(s)), tuple(sorted(b))

def reach(start, free):
    dist, came, level = {start: 0}, {start: ""}, [start]
    while level:
        nxt = []
        for a in level:
            for w in WAYS:
                n = tip(*a, w, free)
                if n not in dist:
                    dist[n], came[n] = dist[a] + 1, came[a] + w
                    nxt.append(n)
        level = nxt
    return dist, came

if __name__ == "__main__":
    W, H, walled, stones, bubbles, tips, secs, seed = map(int, sys.argv[1:9])
    rng, best, end = random.Random(seed), (10 ** 9,), time.time() + secs
    while time.time() < end:
        cells = [(x, y) for x in range(W) for y in range(H)]
        rng.shuffle(cells)
        wall, rest = cells[:walled], cells[walled:]
        free = frozenset(rest)
        start = (tuple(sorted(rest[:stones])), tuple(sorted(rest[stones:stones + bubbles])))
        dist, came = reach(start, free)
        at = [a for a in dist if dist[a] == tips and not set(a[0]) & set(start[0]) and not set(a[1]) & set(start[1])]
        if at and sum(d >= tips for d in dist.values()) < best[0]:
            best = (sum(d >= tips for d in dist.values()), sorted(wall), start, at[0], came[at[0]], len(dist))
    print(best)
