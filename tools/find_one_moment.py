"""The last room of book 8: eight bells, each rung once, after which all five houses are to be awake at once.
python3 tools/find_one_moment.py SECONDS [SEED]   prints the row of bells with the fewest orders that do it."""
import itertools, random, sys, time

def ring(lit, bell, most, shout):
    todo, woken = list(bell), set()
    while todo:
        h = todo.pop()
        if h in woken:
            continue
        woken.add(h)
        if not lit[h]:
            todo += shout.get(h, [])
    return tuple(most[h] if h in woken else max(0, lit[h] - 1) for h in range(len(lit)))

def orders(bells, most, shout):
    """how many orders of all the bells end with every house awake, and one of them"""
    n = len(bells)
    now = {((0,) * len(most), 0): (1, ())}
    for _ in range(n):
        then = {}
        for (lit, used), (k, way) in now.items():
            for i in range(n):
                if not used >> i & 1:
                    q = (ring(lit, bells[i], most, shout), used | 1 << i)
                    then[q] = (then.get(q, (0,))[0] + k, way + (i,))
        now = then
    good = [v for (lit, _), v in now.items() if all(lit)]
    return sum(k for k, _ in good), good[0][1] if good else None

if __name__ == "__main__":
    random.seed(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
    end, best = time.time() + float(sys.argv[1]), None
    while time.time() < end:
        most = [random.randint(1, 5) for _ in range(5)]
        shout = {a: [b] for a, b in [random.sample(range(5), 2) for _ in range(2)]}
        bells = [sorted(random.sample(range(5), random.choice((1, 1, 2)))) for _ in range(8)]
        if len(set(map(tuple, bells))) < 7 or max(most) > 4 or not set(range(5)) <= set(itertools.chain(*bells)):
            continue
        k, way = orders(bells, most, shout)
        if k and (best is None or k < best[0]):
            best = (k, most, shout, bells, way)
    print("orders %d of 40320\nmost %s\nshout %s\nbells %s\nway %s" % best)
