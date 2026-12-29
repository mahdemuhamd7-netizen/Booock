"""Book 16's side rooms: sheets with ink on them, laid one on another. Every sheet laid turns those still on the shelf by a quarter,
so when a sheet is laid says both how it lies and what it covers. Kept: piles that only one order of all the sheets gives, with
something of every sheet left to see, and with as many orders as can be that come near.
Usage: find_paper_pile.py SHEETS SEED SECONDS"""
import random, sys, time
from itertools import permutations
N, seed, secs = int(sys.argv[1]), int(sys.argv[2]), float(sys.argv[3])
rnd = random.Random(seed)
TURN = [12, 8, 4, 0, 13, 9, 5, 1, 14, 10, 6, 2, 15, 11, 7, 3]      # a quarter turn to the right of a sheet of 4 by 4


def turns(s):
    out = [s]
    for _ in range(3):
        out.append("".join(out[-1][k] for k in TURN))
    return out


def sheet():
    n, s, k = rnd.randint(4, 7), ["."] * 16, rnd.randrange(16)
    ink = rnd.choice("abc")
    for _ in range(n * 3):
        if 16 - s.count(".") >= n:
            break
        s[k] = ink
        r, c = k // 4, k % 4
        k = rnd.choice([q for q, ok in ((k - 4, r), (k + 4, r < 3), (k - 1, c), (k + 1, c < 3)) if ok])
    return "".join(s)


def piles(sheets):
    """every order's pile, laid from the top down so that nothing covered is looked at"""
    t = [turns(s) for s in sheets]
    for o in permutations(range(N)):
        pile = ["."] * 16
        for k, i in enumerate(o):
            for q, x in enumerate(t[i][k % 4]):
                if x != ".":
                    pile[q] = x
        yield o, "".join(pile)


def worth(sheets):
    if any(len(set(turns(s))) < 4 for s in sheets) or len(set(sheets)) < N:
        return -1, (None, None)
    seen = {}
    for o, p in piles(sheets):
        seen.setdefault(p, []).append(o)
    best = (-1, (None, None))
    for p, os in sorted(seen.items(), key=lambda x: rnd.random())[:40]:
        if len(os) > 1 or min(p.count(x) for x in "abc") < 3:
            continue
        o, own = os[0], [-1] * 16
        for k, i in enumerate(o):
            for q, x in enumerate(turns(sheets[i])[k % 4]):
                if x != ".":
                    own[q] = i
        if any(own.count(i) < 1 for i in range(N)) or list(o) == sorted(o):
            continue
        near = sum(1 for q, v in seen.items() if sum(a != b for a, b in zip(p, q)) <= 4)
        best = max(best, (near - 2 * sum(own.count(i) > 3 for i in range(N)), (o, p)), key=lambda x: x[0])
    return best


end, top = time.time() + secs, (-1, None, (None, None))
while time.time() < end:
    s = [sheet() for _ in range(N)]
    w, got = worth(s)
    if w > top[0]:
        top = (w, s, got)
w, s, (o, p) = top
print("near", w, "| sheets", s, "| goal", p, "| way", "".join(map(str, o)))
