"""Book 4, the stair of the self: every way to bring him and his shadow each to his own stone with one set
of steps. A cell is 60 px; a step is a walk of one cell or a leap of two or three. The same layout as
worlds/books/living_shadow/breath_stair.gd."""
from collections import deque

N = 20
HIS = ({4, 5, 9, 10}, {12, 15})        # holes, and the cells a wall stands after
SHADE = ({4, 5, 13, 14}, {2})
STONES = (19, 17)
STEPS = {"r": 1, "l": -1, "h": 2, "g": -2, "R": 3, "L": -3}


def land(x, by, street):
    """where a step from x ends: the same cell at a wall, None in a hole or off the street"""
    holes, walls = street
    if abs(by) == 1 and (x if by > 0 else x - 1) in walls:
        return x
    y = min(N - 1, x + by)
    return None if y < 0 or y in holes else y


def ways():
    seen, todo = {(0, 0)}, deque([(0, 0, "")])
    while todo:
        a, b, way = todo.popleft()
        if (a, b) == STONES:
            return way, len(seen)
        for c, by in STEPS.items():
            n = land(a, by, HIS), land(b, by, SHADE)
            if None not in n and n not in seen:
                seen.add(n)
                todo.append((*n, way + c))
    return None, len(seen)


if __name__ == "__main__":
    way, seen = ways()
    assert way and len(way) == 14, way
    print("fourteen steps:", way, "states", seen)
