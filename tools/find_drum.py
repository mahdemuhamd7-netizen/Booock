"""Finds the drums of book 11 (worlds/books/side/pin_drum.gd): plates set round a drum that goes round TIMES times, and
a pen that does what each plate says. Prints the plates, the one order (out of all) that draws the drawing asked for.
F one step, D two steps, L and R turn, U lifts the pen or sets it down.
python3 tools/find_drum.py PLATES TIMES SECONDS SEED"""
import random
import sys
import time
from itertools import permutations

WAYS = ((0, -1), (1, 0), (0, 1), (-1, 0))

def draw(order, times):
    x = y = 0
    way, down, lines = 0, True, set()
    for p in order * times:
        if p == "L":
            way = (way + 3) % 4
        elif p == "R":
            way = (way + 1) % 4
        elif p == "U":
            down = not down
        else:
            for _ in range(2 if p == "D" else 1):
                a, b = x + WAYS[way][0], y + WAYS[way][1]
                if down:
                    lines.add((min(x, a), min(y, b), max(x, a), max(y, b)))
                x, y = a, b
    return frozenset(lines)

if __name__ == "__main__":
    n, times, secs, seed = map(int, sys.argv[1:5])
    rng, best, end, tried = random.Random(seed), None, time.time() + secs, set()
    while time.time() < end:
        bag = "".join(sorted(rng.choice("FFFDLLRRU") for _ in range(n)))
        if n > 7 and "U" not in bag or bag in tried or bag.count("U") > 1 or not {"F", "D"} <= set(bag) or not {"L", "R"} & set(bag):
            continue
        tried.add(bag)
        seen = {}
        for o in set(permutations(bag)):
            seen.setdefault(draw("".join(o), times), []).append("".join(o))
        for d, orders in seen.items():
            if len(orders) != 1:
                continue
            xs, ys = [l[0] for l in d] + [l[2] for l in d], [l[1] for l in d] + [l[3] for l in d]
            w, h = max(xs) - min(xs), max(ys) - min(ys)
            if max(w, h) > 6 or min(w, h) < 2:
                continue
            o = orders[0]
            score = len(d) + 2 * len(set(bag)) - 4 * sum(a == b for a, b in zip(o, o[1:]))
            if best is None or score > best[0]:
                best = (score, bag, o, len(seen), (min(xs), min(ys), max(xs), max(ys)))
    score, bag, o, many, bounds = best
    print("plates", bag, "order", o, "of", len(set(permutations(bag))), "orders,", many, "drawings; bounds", bounds, "lines", len(draw(o, times)))
