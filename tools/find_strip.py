"""Finds what to ask of the two rooms with a strip of paper in book 9 (worlds/books/side/paper_strip.gd).
A strip of N squares is folded at a crease, the shorter side over the longer (the right one over when they are equal).
holes: PUNCHES holes through every layer at one place must leave the asked squares pierced, and no others.
pile: folded down to one square, the squares must lie in the asked order.
python3 tools/find_strip.py holes 10 2 | pile 8"""
import sys
from collections import defaultdict

def fold(s, i):
    a, b = s[:i], s[i:]
    if len(b) > len(a):                                   # the left side goes over
        k = len(a)
        return tuple(b[j] + (a[k - 1 - j][::-1] if j < k else ()) for j in range(len(b)))
    k = len(b)
    return tuple(a[len(a) - 1 - j] + (b[j][::-1] if j < k else ()) for j in range(len(a) - 1, -1, -1))

flat = lambda n: tuple((i,) for i in range(n))

def pile(n):
    found = defaultdict(list)
    def go(s, way):
        if len(s) == 1:
            found[s[0][::-1]].append(way)                 # read from the top down
        for i in range(1, len(s)):
            go(fold(s, i), way + (i,))
    go(flat(n), ())
    return found

def holes(n, punches):
    found = defaultdict(list)                             # by pierced squares: the ways, shortest first
    level, done = {(flat(n), frozenset(), punches): [()]}, set()
    while level:
        nxt = defaultdict(list)
        for (s, h, left), ways in level.items():
            if left == 0:
                found[h] += ways
                continue
            for i in range(1, len(s)):
                nxt[fold(s, i), h, left] += [w + ("f%d" % i,) for w in ways]
            for c in range(len(s)):
                nh = h | set(s[c])
                if nh != h:
                    nxt[s, nh, left - 1] += [w + ("p%d" % c,) for w in ways]
        level = nxt
    return found

if __name__ == "__main__":
    n = int(sys.argv[2])
    if sys.argv[1] == "pile":
        f = pile(n)
        one = [(o, w[0]) for o, w in f.items() if len(w) == 1]
        print(len(f), "orders,", sum(map(len, f.values())), "ways,", len(one), "orders with a single way")
        one.sort(key=lambda x: (-len(x[1]), -sum(abs(a - b) > 1 for a, b in zip(x[0], x[0][1:]))))
        for o, w in one[:12]:
            print(o, "way", w)
    else:
        f = holes(n, int(sys.argv[3]))
        good = sorted(f.items(), key=lambda x: (-min(map(len, x[1])), len(x[1])))
        print(len(f), "patterns")
        for h, ways in good[:14]:
            print("".join("o" if i in h else "." for i in range(n)), len(ways), "ways, least", min(map(len, ways)), min(ways, key=len))
