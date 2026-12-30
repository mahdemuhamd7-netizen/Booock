"""Finds the rose windows of book 10 (worlds/books/side/rose_window.gd): three discs, red, green and blue, laid one on
another, each with some of its SECTORS clear. A lever turns some of them at once. Prints the discs, the levers, how
far to turn each disc for the window asked for, and the fewest pulls that takes.
python3 tools/find_rose.py SECTORS LEVERS SECONDS SEED"""
import random
import sys
import time

def look(discs, at, n):
    return tuple(sum(1 << k for k in range(3) if (i - at[k]) % n in discs[k]) for i in range(n))

def reach(levers, n):
    dist, level = {(0, 0, 0): 0}, [(0, 0, 0)]
    while level:
        nxt = []
        for s in level:
            for l in levers:
                t = tuple((a + b) % n for a, b in zip(s, l))
                if t not in dist:
                    dist[t] = dist[s] + 1
                    nxt.append(t)
        level = nxt
    return dist

if __name__ == "__main__":
    n, many, secs, seed = map(int, sys.argv[1:5])
    rng, best, end = random.Random(seed), (0,), time.time() + secs
    while time.time() < end:
        discs = [sorted(rng.sample(range(n), rng.randint(n // 4 + 1, n // 2 + 1))) for _ in range(3)]
        levers = [tuple(rng.choice((0, 0, 1, 1, -1, 2)) for _ in range(3)) for _ in range(many)]
        if any(sum(x != 0 for x in l) < 2 for l in levers) or len(set(levers)) < many:
            continue
        dist = reach(levers, n)
        seen = {}
        for s in dist:
            seen.setdefault(look(discs, s, n), []).append(s)
        for w, at in seen.items():                     # one way only for the discs to lie, and all seven colours in it
            if len(at) == 1 and len(set(w) - {0}) >= 6:
                score = (dist[at[0]] if dist[at[0]] <= 14 else 28 - dist[at[0]], len(dist))
                if score > best[:2] if len(best) > 1 else True:
                    best = score + (discs, levers, at[0], dist[at[0]], w)
    print("discs", best[2], "levers", best[3], "at", best[4], "pulls", best[5], "window", best[6], "reachable", best[1])
