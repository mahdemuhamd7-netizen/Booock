"""Finds the garlands of book 13 (worlds/books/side/garland.gd). A garland is a row of flowers of three shapes. A lever is
one season: each flower of its shape turns into the one or two it draws, all at once. A garland too long for the string
does not change. Prints the start, the seasons, the garland wanted and the seasons it takes: the one way as short.
python3 tools/find_garland.py LEVERS SEASONS MOST_FLOWERS SECONDS SEED"""
import random
import sys
import time

def season(row, rule, most):
    out = "".join(rule[1] if f == rule[0] else f for f in row)
    return out if 0 < len(out) <= most else row

if __name__ == "__main__":
    n, deep, most, secs, seed = map(int, sys.argv[1:6])
    rng, best, end = random.Random(seed), (-1,), time.time() + secs
    words = [a + b for a in "012" for b in ["", "0", "1", "2"]]
    while time.time() < end:
        rules = [(rng.choice("012"), rng.choice(words)) for _ in range(n)]
        if any(a == w for a, w in rules) or len(set(rules)) < n or len({a for a, _ in rules}) < 3:
            continue
        start = "".join(rng.choice("012") for _ in range(rng.choice([1, 2])))
        ways, level, seen = {start: [""]}, [start], {start}
        for d in range(deep):
            nxt = {}
            for a in level:
                for i, rule in enumerate(rules):
                    b = season(a, rule, most)
                    if b not in seen:
                        nxt.setdefault(b, []).extend(w + str(i) for w in ways[a])
            seen |= set(nxt)
            level, ways = list(nxt), nxt
        for a in level:
            if len(ways[a]) == 1 and len(a) >= most - 2 and set(a) == set("012"):
                w = ways[a][0]
                worth = len(set(w)) * 3 + sum(x != y for x, y in zip(w, w[1:]))
                if worth > best[0]:
                    best = (worth, start, rules, a, w, len(seen))
    print(best)
