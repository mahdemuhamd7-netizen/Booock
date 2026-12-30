"""Book 17's side rooms: names taken out of the records. Each has three states, white, pale, plain. A touch carries a name on by
one, and with it those its cords lead to; past plain it is white again. All start white, all are to be plain at once. As the
sums are taken by threes the touches have one answer whatever their order; kept: the one that takes the most, and not the same of each.
Usage: find_names.py NAMES SEED SECONDS"""
import random, sys, time
N, seed, secs = int(sys.argv[1]), int(sys.argv[2]), float(sys.argv[3])
rnd, best, end = random.Random(seed), None, time.time() + secs


def solve(to):
    m = [[1 if i == j or i in to[j] else 0 for j in range(N)] + [2] for i in range(N)]
    for c in range(N):
        p = next((r for r in range(c, N) if m[r][c]), None)
        if p is None:
            return None
        m[c], m[p] = m[p], m[c]
        k = m[c][c]                                    # by threes a number is its own inverse
        m[c] = [x * k % 3 for x in m[c]]
        for r in range(N):
            if r != c and m[r][c]:
                k = m[r][c]
                m[r] = [(x - k * y) % 3 for x, y in zip(m[r], m[c])]
    return [r[N] for r in m]


while time.time() < end:
    to = [sorted(rnd.sample([j for j in range(N) if j != i], rnd.choice((1, 2, 2, 3)))) for i in range(N)]
    x = solve(to)
    if x and x.count(1) >= 2 and x.count(2) >= 2 and (0 not in x):      # or each touched twice would do
        w = (sum(x) + 0.5 * len(set(x)) + 0.2 * len({len(t) for t in to}), to, x)
        best = max(best, w) if best else w
print("touches", sum(best[2]), "| to", ["".join(map(str, t)) for t in best[1]], "| times", best[2])
