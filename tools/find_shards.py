"""Book 18's side rooms: shards of different weight for three pans that are to weigh the same, and pairs that may not lie together.
Kept: one answer only, whichever pan is which, out of as many even sharings as can be. Usage: find_shards.py SHARDS PAIRS SEED SECONDS"""
import random, sys, time
from itertools import combinations
N, P, seed, secs = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), float(sys.argv[4])
rnd, best, end = random.Random(seed), None, time.time() + secs


def even(w):
    s, out, lies = sum(w) // 3, [], [0] * N

    def go(i, a):
        if i == N:
            out.append(tuple(lies))
            return
        for p in range(3):
            if a[p] + w[i] <= s and (p == 0 or a[p - 1]):          # the first shard of a pan names it
                lies[i] = p
                a[p] += w[i]
                go(i + 1, a)
                a[p] -= w[i]
    go(0, [0, 0, 0])
    return out


while time.time() < end:
    w = [rnd.randint(2, 14) for _ in range(N)]
    if sum(w) % 3 or max(w) > sum(w) // 3:
        continue
    ways = even(w)
    if len(ways) < 2 or (best and len(ways) <= best[0]):
        continue
    keep = rnd.choice(ways)
    left, pairs = ways, []
    while len(left) > 1 and len(pairs) < P:
        c = [(sum(x[a] != x[b] for x in left), rnd.random(), a, b) for a, b in combinations(range(N), 2) if keep[a] != keep[b]]
        n, _, a, b = min(c)
        if n == len(left):
            break
        pairs.append((a, b))
        left = [x for x in left if x[a] != x[b]]
    if len(left) == 1:
        best = (len(ways), w, pairs, keep)
print("sharings", best[0], "| weights", best[1], "| against", ["%d%d" % p for p in best[2]], "| answer", list(best[3]))
