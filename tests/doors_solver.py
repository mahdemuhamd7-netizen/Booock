"""Book 4, the two doors: every way through, by half seconds. He and his shadow run on two streets; each
stands on stones that open the other's doors. A step is half a second, four cells of 30 px. The same layout
as worlds/books/living_shadow/two_doors.gd."""
from collections import deque

HIS_STONES, HIS_DOORS = (4, 23), (18, 34)
SHADE_STONES, SHADE_DOORS = (21, 41), (18, 30)
END = 46


def on(x, stone):
    return x in (stone, stone + 1)


def step(a, b, da, db):
    for _ in range(4):
        na, nb = max(0, a + da), min(END, max(0, b + db))
        for k in (0, 1):
            # his doors yield to him leftward, so no room can shut him in
            if na == HIS_DOORS[k] and da > 0 and not (on(b, SHADE_STONES[k]) or a == HIS_DOORS[k]):
                na = a
            if nb == SHADE_DOORS[k] and not (on(a, HIS_STONES[k]) or b == SHADE_DOORS[k]):
                nb = b
        a, b = na, nb
        if a >= END:
            break
    return a, b


def shortest(late):
    """the fewest half seconds to the end with a shadow `late` half seconds behind, or None"""
    start = (0, 0, (0,) * late)
    seen, todo = {start}, deque([(start, "")])
    while todo:
        (a, b, did), way = todo.popleft()
        for c, d in (("S", 0), ("R", 1), ("L", -1)):
            na, nb = step(a, b, d, did[0])
            if na >= END:
                return way + c
            n = (na, nb, did[1:] + (d,))
            if n not in seen:
                seen.add(n)
                todo.append((n, way + c))
    return None


if __name__ == "__main__":
    assert shortest(2) is None, "the one-second lamp must leave no way"
    way = shortest(6)
    assert way and "L" in way and len(way) == 25, way
    print("one second: no way; three seconds:", way)
