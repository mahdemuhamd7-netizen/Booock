"""Book 15's row of keys. Key i turns only in lock i, only while that lock is shut, and only while the lock it hangs behind
is open. It opens its lock and shuts the ones it is tied to. All shut at first; all are to be open.
Usage: find_key_row.py LOCKS SEED SECONDS   ->  the row whose shortest way is the longest"""
import random, sys, time


def way(n, shuts, needs):
    """the shortest way, and how many shortest ways there are"""
    full, seen, layer = (1 << n) - 1, {0: ("", 1)}, [0]
    while layer:
        if full in seen:
            return seen[full]
        nxt = {}
        for s in layer:
            for i in range(n):
                if s >> i & 1 or (needs[i] >= 0 and not s >> needs[i] & 1):
                    continue
                t = (s | 1 << i) & ~shuts[i]
                if t not in seen:
                    w, k = nxt.get(t, (seen[s][0] + str(i), 0))
                    nxt[t] = (w, k + seen[s][1])
        seen.update(nxt)
        layer = list(nxt)
    return "", 0


def find(n, seed, secs):
    rng, end, best = random.Random(seed), time.time() + secs, (0, None)

    def fresh():
        return [rng.choice([-1] + [j for j in range(n) if j != i]) for i in range(n)], [sum(1 << j for j in rng.sample([j for j in range(n) if j != i], rng.randint(0, 2))) for i in range(n)]
    while time.time() < end:
        needs, shuts = fresh()
        now = 0
        for _ in range(1500):
            a, b, i, f = needs[:], shuts[:], rng.randrange(n), fresh()
            a[i], b[i] = f[0][i], f[1][i]
            w, k = way(n, b, a)
            if len(w) >= now:
                needs, shuts, now = a, b, len(w)
                if (len(w), -k) > best[0] if best[1] else w:
                    best = ((len(w), -k), (a, b, w))
    return best


if __name__ == "__main__":
    n = int(sys.argv[1])
    (l, k), (a, b, w) = find(n, int(sys.argv[2]), float(sys.argv[3]))
    print(l, "turns,", -k, "ways")
    print("needs", a)
    print("shuts", [[j for j in range(n) if s >> j & 1] for s in b])
    print("way", w)
