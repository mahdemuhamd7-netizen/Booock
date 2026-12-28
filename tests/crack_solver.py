"""The room of cracks (worlds/books/yesterday/crack_room.gd): counts the ways to reach the key and how many of
them leave a way back to the lock. Reads TILES from the script itself. Run: python3 tests/crack_solver.py"""
import re, pathlib
src = (pathlib.Path(__file__).parent.parent / "worlds/books/yesterday/crack_room.gd").read_text()
T = [None] + re.findall(r'"(\w?)"', re.search(r"const TILES := \[(.*?)\]", src)[1]) + [None]
END = len(T) - 1

def moves(s):
    at, up, held, key = s
    for to in (at - 2, at - 1, at + 1, at + 2):        # the beam keeps a jump to one tile
        if not 0 <= to <= END:
            continue
        if to in (0, END, held) or to in up:
            yield to, up - {at} if T[at] == "t" and at != held else up, held, key or to == END
        elif at != held:                               # sending another from the held tile drops him
            yield at, up, to, key

def reach(start, stop):
    seen, todo, ends = {start}, [start], []
    while todo:
        s = todo.pop()
        if stop(s):
            ends.append(s)
            continue
        for n in moves(s):
            if n not in seen:
                seen.add(n)
                todo.append(n)
    return ends

ways = reach((0, frozenset(i for i in range(1, END) if T[i] != "m"), 0, False), lambda s: s[3])
good = [w for w in ways if reach(w, lambda s: s[0] == 0)]
print(f"{len(ways)} ways to the key, {len(good)} with a way back")
assert good, "the room cannot be solved"
