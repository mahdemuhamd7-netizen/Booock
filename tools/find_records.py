#!/usr/bin/env python3
"""Finds the records of book 7's halls: python3 tools/find_records.py HALL SECONDS [SEED]   or   check < hall text

A hall is C niches by R rows, counted from the left, the lower row first. In each an owner, its thing (some wiped
away) and its voice; each owner lost one name. A record's lines are pictures of two of these, n name, t thing,
v voice, and how they stand:  = one niche   ! not one niche   > the first just left of the second   ~ side by side
. the first further left, whatever the row   ^ the first right above the second.
Kept: exactly one way to give the names back, no line that can be spared, and the longest chain of single steps
to reach it. Of two records one is true in every line and the other false in every line.
"""
import itertools
import random
import sys
import time
import numpy as np

HALLS = [  # columns, rows, names, things wiped, voices, records, most lines
    (4, 1, 4, 1, 0, 1, 5), (5, 1, 5, 2, 1, 1, 7), (3, 2, 6, 2, 0, 1, 8), (3, 2, 6, 1, 1, 2, 6),
    (4, 2, 7, 2, 1, 1, 10), (4, 2, 8, 3, 1, 1, 11), (4, 2, 8, 2, 1, 2, 8), (4, 2, 8, 4, 1, 1, 12)]


def holds(op, a, b, C):
    ca, cb, ra, rb = a % C, b % C, a // C, b // C
    return {"=": a == b, "!": a != b, ">": (ra == rb) & (ca + 1 == cb), "~": (ra == rb) & (abs(ca - cb) == 1),
            ".": ca < cb, "^": (ca == cb) & (ra == rb + 1)}[op]


class Hall:
    def __init__(self, C, R, N, things, voices, names):
        self.C, self.Z, self.N = C, C * R, N
        self.things, self.voices, self.names = things, voices, names            # by niche; a wiped thing is (t, False)
        lost = [i for i, (t, seen) in enumerate(things) if not seen]
        perms = np.array(list(itertools.permutations(range(self.Z))), np.int8)
        wiped = np.array(list(itertools.permutations(lost)), np.int8).reshape(-1, len(lost))
        self.M = len(perms) * len(wiped)
        self.at = {"n%d" % k: np.repeat(perms[:, k], len(wiped)) for k in range(self.Z)}
        for j, i in enumerate(lost):
            self.at["t%d" % things[i][0]] = np.tile(wiped[:, j], len(perms))
        self.known = {"t%d" % t: i for i, (t, seen) in enumerate(things) if seen} | {"v%d" % v: i for i, v in enumerate(voices)}
        self.true = {"n%d" % n: i for i, n in enumerate(names)} | {"t%d" % t: i for i, (t, _) in enumerate(things)} | self.known
        self.memo = {}

    def mask(self, line):
        if line not in self.memo:
            a, op, b = line
            get = lambda e: self.at[e] if e in self.at else np.int8(self.known[e])
            self.memo[line] = holds(op, get(a), get(b), self.C)
        return self.memo[line]

    def is_true(self, line):
        return bool(holds(line[1], self.true[line[0]], self.true[line[2]], self.C))

    def unique(self, m):
        ix = np.flatnonzero(m)
        return len(ix) > 0 and all((self.at["n%d" % k][ix] == self.at["n%d" % k][ix[0]]).all() for k in range(self.N)) and all(self.at["n%d" % k][ix[0]] == self.true["n%d" % k] for k in range(self.N))

    def all_of(self, lines, true=True):
        m = np.ones(self.M, bool)
        for l in lines:
            m &= self.mask(l) if true else ~self.mask(l)
        return m

    def left(self, recs):
        if len(recs) == 1:
            return self.all_of(recs[0])
        return (self.all_of(recs[0]) & self.all_of(recs[1], False)) | (self.all_of(recs[0], False) & self.all_of(recs[1]))

    def start(self):
        lost = {i for i, (_, seen) in enumerate(self.things) if not seen}
        return {e: set(range(self.Z)) for e in self.at if e[0] == "n"} | {e: set(lost) for e in self.at if e[0] == "t"} | {e: {i} for e, i in self.known.items()}

    def follow(self, dom, lines, want):
        """Thinks one line at a time as far as that goes: the rounds it took, and False if it broke."""
        lost = {i for i, (_, seen) in enumerate(self.things) if not seen}
        for r in range(1, 60):
            was = {e: set(s) for e, s in dom.items()}
            for a, op, b in lines:
                ok = [(x, y) for x in was[a] for y in was[b] if bool(holds(op, x, y, self.C)) == want]
                dom[a] &= {x for x, _ in ok}
                dom[b] &= {y for _, y in ok}
            for kind in "nt":
                es = [e for e in dom if e[0] == kind]
                for e in es:
                    if len(was[e]) == 1:
                        for o in es:
                            if o != e:
                                dom[o] -= was[e]
                    for z in was[e]:
                        if (kind == "n" or z in lost) and len(was[e]) > 1 and sum(z in was[o] for o in es) == 1:
                            dom[e] &= {z}
            if any(not s for s in dom.values()):
                return r, False
            if dom == was:
                return r - 1, True

    def think(self, lines, want=True, most=3):
        """(rounds, times something had to be supposed and broke, how it ended: 1 all named, -1 broke, 0 not enough)"""
        dom, rounds = self.start(), 0
        for supposed in range(most + 1):
            r, fine = self.follow(dom, lines, want)
            rounds += r
            if not fine:
                return rounds, supposed, -1
            if all(len(dom["n%d" % k]) == 1 for k in range(self.N)):
                return rounds, supposed, 1
            broke = []
            for e in dom:
                for z in dom[e] if len(dom[e]) > 1 else ():
                    q = {k: set(v) for k, v in dom.items()} | {e: {z}}
                    if not self.follow(q, lines, want)[1]:
                        broke.append((e, z))
            if not broke:
                break
            for e, z in broke:
                dom[e] -= {z}
        return rounds, most, 0

    def pool(self):
        named = ["n%d" % k for k in range(self.N)]
        ents = named + [e for e in self.true if e[0] != "n"]
        out = []
        for a, b in itertools.permutations(ents, 2):
            fixed = (a in self.known) + (b in self.known)
            for op in "=!>~.^":
                if fixed == 2 or op in "=!~" and a > b or op in "=!" and a[0] == b[0] or fixed and op not in "!.":
                    continue
                out.append((a, op, b))
        return out

    def text(self, recs):
        out = ["grid %d %d %d" % (self.C, self.Z // self.C, self.N)]
        out.append("names " + " ".join(str(n) if n < self.N else "." for n in self.names))
        out.append("things " + " ".join("%d%s" % (t, "" if seen else "?") for t, seen in self.things))
        if self.voices:
            out.append("voices " + " ".join(map(str, self.voices)))
        return "\n".join(out + ["record " + " ".join("".join(l) for l in r) for r in recs])


def make(h, rng, twist):
    C, R, N, wiped, voices, records, most = h
    Z = C * R
    names, things = rng.sample(range(Z), Z), rng.sample(range(8), Z)
    gone = rng.sample(range(Z), wiped)
    H = Hall(C, R, N, [(t, i not in gone) for i, t in enumerate(things)], rng.sample(range(Z), Z) if voices else [], names)
    weight = {"=": 0.7, "!": 0.35, ">": 0.8, "~": 1.0, ".": 0.8, "^": 0.9}
    lines = sorted(H.pool(), key=lambda l: rng.random() / weight[l[1]] * (1.6 if l[0] in H.known or l[2] in H.known else 1))
    true, m = [], np.ones(H.M, bool)
    for l in lines:
        if H.is_true(l) and (m & ~H.mask(l)).any():
            m &= H.mask(l)
            true.append(l)
            if H.unique(m):
                break
        if len(true) > most + 4:
            return None
    if not H.unique(m):
        return None
    for l in list(true):
        true.remove(l)
        if not true or not H.unique(H.all_of(true)):
            true.append(l)
    if len(true) > most:
        return None
    r, supposed, end = H.think(true)
    if end != 1 or supposed > (0 if twist < 4 else 3 if twist == 7 else 2):
        return None
    score = r + 5 * supposed
    if twist == 7 and sum("n7" in l for l in true) != 1:        # the secret hall: name 7 is the Wanderer, and the record speaks of him once
        return None
    if records == 1:
        return score, H.text([true])
    # the other record: false in every line, and believed, it breaks as late as can be found
    wrong = [l for l in lines if not H.is_true(l) and l[1] != "="]
    best = None
    for _ in range(25):
        lie = rng.sample(wrong, len(true))
        r, supposed, end = H.think(lie, True, 1)
        if end == -1 and H.unique(H.left([true, lie])) and (best is None or r + 5 * supposed > best[0]):
            best = (r + 5 * supposed, lie)
    if best is None:
        return None
    recs = [true, best[1]]
    rng.shuffle(recs)
    return score + best[0], H.text(recs)


def read(text):
    rows = [l.split() for l in text.strip().split("\n") if l.strip() and l[0] != "#"]
    C, R, N = map(int, rows[0][1:])
    Z, spare = C * R, N
    d = {r[0]: r[1:] for r in rows if r[0] != "record"}
    names = [int(x) if x != "." else -1 for x in d["names"]]
    for i, x in enumerate(names):
        if x < 0:
            names[i] = spare
            spare += 1
    H = Hall(C, R, N, [(int(t.strip("?")), "?" not in t) for t in d["things"]], [int(v) for v in d.get("voices", [])], names)
    return H, [[(w[:2], w[2], w[3:]) for w in r[1:]] for r in rows if r[0] == "record"]


if __name__ == "__main__":
    if sys.argv[1] == "check":
        H, recs = read(sys.stdin.read())
        spare = [l for r in recs for l in r if H.unique(H.left([[x for x in q if x is not l] for q in recs]))]
        print("one answer" if H.unique(H.left(recs)) else "NOT one answer", "| lines", sum(map(len, recs)), "| to spare", len(spare), "| steps", [H.think(r) for r in recs])
    else:
        k, rng, end, best, tried = int(sys.argv[1]), random.Random(int(sys.argv[3]) if len(sys.argv) > 3 else 1), time.time() + float(sys.argv[2]), None, 0
        while time.time() < end:
            got = make(HALLS[k], rng, k)
            tried += 1
            if got and (best is None or got[0] > best[0]) :
                best = got
        print(best[1] if best else "none", "\n# score %.1f of %d" % (best[0], tried) if best else "")
