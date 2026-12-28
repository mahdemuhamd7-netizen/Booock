"""Book 4, the shadows' chess: a pale piece moves as it is told, its shadow makes the same move two moves
later. Both must stand on their own squares at once. Counts the fewest moves for the board in
worlds/books/side/shadow_chess.gd; with a number, searches for boards that need at least that many."""
import random
import re
import sys
from collections import deque
from pathlib import Path

W, H = 7, 4
MOVES = {"r": (1, 0), "l": (-1, 0), "u": (0, -1), "d": (0, 1)}


def step(p, m, walls):
    if m == "":
        return p
    x, y = p[0] + MOVES[m][0], p[1] + MOVES[m][1]
    return (x, y) if 0 <= x < W and 0 <= y < H and (x, y) not in walls else p


def fewest(start, goals, his, its):
    first = (*start, "", "")
    seen, todo = {first}, deque([(first, "")])
    while todo:
        (a, b, m2, m1), way = todo.popleft()
        if (a, b) == goals:
            return way
        for m in MOVES:
            n = step(a, m, his), step(b, m2, its), m1, m
            if n not in seen:
                seen.add(n)
                todo.append((n, way + m))
    return None


def board():
    src = (Path(__file__).parent.parent / "worlds/books/side/shadow_chess.gd").read_text()

    def cells(name):
        body = re.search(rf"const {name} := (.*)", src).group(1)
        return [(int(x), int(y)) for x, y in re.findall(r"Vector2i\((\d+), (\d+)\)", body)]
    return tuple(cells("START")), tuple(cells("GOALS")), set(cells("PALE_WALLS")), set(cells("DARK_WALLS"))


if __name__ == "__main__":
    if len(sys.argv) > 1:
        rng = random.Random(4)
        cells = [(x, y) for x in range(W) for y in range(H)]
        best = int(sys.argv[1])
        for _ in range(6000):
            pick = rng.sample(cells, 4)
            free = [c for c in cells if c not in pick]
            his, its = set(rng.sample(free, 6)), set(rng.sample(free, 6))
            way = fewest((pick[0], pick[1]), (pick[2], pick[3]), his, its)
            if way and len(way) > best:
                best = len(way)
                print(best, way, pick, sorted(his), sorted(its), flush=True)
    else:
        way = fewest(*board())
        assert way and len(way) >= 14, way
        print("fewest moves:", len(way), way)
