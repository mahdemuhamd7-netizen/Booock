extends SideRoom
## The way round the stair of the self: the shadows' chess. The pale piece moves as it is told; the dark one is
## its shadow, and makes the same move two moves later. Each has squares it cannot enter, marked in its own
## colour. Both must stand on their own squares at once: nineteen moves at the fewest (tests/chess_solver.py).

const N := Vector2i(7, 4)
const START := [Vector2i(2, 0), Vector2i(6, 1)]
const GOALS := [Vector2i(6, 3), Vector2i(0, 0)]
const PALE_WALLS := [Vector2i(0, 3), Vector2i(1, 1), Vector2i(2, 3), Vector2i(4, 2), Vector2i(5, 3), Vector2i(6, 0)]
const DARK_WALLS := [Vector2i(1, 1), Vector2i(2, 3), Vector2i(3, 0), Vector2i(4, 0), Vector2i(4, 1), Vector2i(4, 2)]
const WAYS := [Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT]
const LEVERS := [420.0, 520.0, 620.0, 720.0]
const CELL := 62.0
const CORNER := Vector2(360, -390)
const PALE := Color(1.0, 0.86, 0.62)
const DARK := Color(0.62, 0.48, 0.95)
var pieces: Array = START.duplicate()
var told: Array = []                      # the moves the dark one has still to make, at most two
var _seen: Array = [Vector2.ZERO, Vector2.ZERO]
var _pull := [0.0, 0.0, 0.0, 0.0]

func _build() -> void:
	guide("chess", 150.0)
	spot(Vector2(270, 0), "رجّع القطع", func(): again(), 30.0)
	for k in 4:
		spot(Vector2(LEVERS[k], 0), ["يسار", "فوق", "جوه", "يمين"][k], func(): move(k), 34.0)
	if is_solved():
		pieces = GOALS.duplicate()
	_seen = pieces.map(func(p): return Vector2(p))

func again() -> void:
	if is_solved():
		return
	pieces = START.duplicate()
	told.clear()
	Sound.play(&"lever", global_position + Vector2(270, -40))

func _step(p: Vector2i, way: Vector2i, walls: Array) -> Vector2i:
	var n := p + way
	return n if Rect2i(Vector2i.ZERO, N).has_point(n) and not n in walls else p

func move(k: int) -> void:
	_pull[k] = 1.0
	Sound.play(&"step_wood", global_position + Vector2(LEVERS[k], -40), 0.05)
	if is_solved():
		return
	pieces[0] = _step(pieces[0], WAYS[k], PALE_WALLS)
	told.append(k)
	if told.size() > 2:
		pieces[1] = _step(pieces[1], WAYS[told.pop_front()], DARK_WALLS)
	if pieces == GOALS:
		solve()

func _tick(delta: float) -> void:
	for i in 2:
		_seen[i] = _seen[i].move_toward(Vector2(pieces[i]), delta * 7.0)
	for k in 4:
		_pull[k] = move_toward(_pull[k], 0.0, delta * 4.0)

func _at(c: Vector2) -> Vector2:
	return CORNER + (c + Vector2(0.5, 0.5)) * CELL

func _arrow(c: Vector2, way: Vector2, s: float, col: Color) -> void:
	var n := way.orthogonal()
	Painted.cut(self, PackedVector2Array([c + way * s, c - way * s * 0.6 + n * s * 0.8, c - way * s * 0.6 - n * s * 0.8]), col)

func _paint() -> void:
	Painted.slab(self, Rect2(CORNER, Vector2(N) * CELL).grow(12), Color(0.09, 0.065, 0.14))
	for x in N.x:
		for y in N.y:
			var c := Vector2i(x, y)
			var r := Rect2(CORNER + Vector2(c) * CELL, Vector2.ONE * CELL).grow(-1.5)
			Painted.slab(self, r, Color(0.27, 0.22, 0.36) if (x + y) % 2 == 0 else Color(0.18, 0.14, 0.26))
			# a corner struck out for each piece that cannot stand there
			if c in PALE_WALLS:
				draw_line(r.position + Vector2(8, 8), r.end - Vector2(8, 8), PALE, 5.0)
			if c in DARK_WALLS:
				draw_line(Vector2(r.end.x - 8, r.position.y + 8), Vector2(r.position.x + 8, r.end.y - 8), DARK, 5.0)
	for i in 2:
		var g := _at(Vector2(GOALS[i]))
		draw_arc(g, 24.0, 0, TAU, 28, [PALE, DARK][i], 3.5, true)
		var c := _at(_seen[i]) + Vector2(0, 4)
		var body: Color = [PALE, Color(0.03, 0.015, 0.07)][i]
		SoftGlow.paint(self, c, 46.0, Color([PALE, DARK][i], 0.5))
		var shape := PackedVector2Array([c + Vector2(-15, 18), c + Vector2(15, 18), c + Vector2(8, -4), c + Vector2(12, -20), c + Vector2(0, -13), c + Vector2(-12, -20), c + Vector2(-8, -4)])
		Painted.cut(self, shape, body)
		shape.append(shape[0])
		draw_polyline(shape, [PALE.darkened(0.4), DARK][i], 2.0)
	# the moves on their way to the shadow
	for k in 2:
		var c := Vector2(CORNER.x + N.x * CELL + 50, -330.0 + k * 52.0)
		draw_arc(c, 19.0, 0, TAU, 24, Color(DARK, 0.6), 2.0, true)
		if k < told.size():
			_arrow(c, Vector2(WAYS[told[k]]), 11.0, DARK)
	for k in 4:
		var x: float = LEVERS[k]
		Painted.slab(self, Rect2(x - 3, -62 + _pull[k] * 14.0, 6, 62 - _pull[k] * 14.0), Color(0.2, 0.17, 0.26))
		_arrow(Vector2(x, -74 + _pull[k] * 14.0), Vector2(WAYS[k]), 13.0, PALE)
	draw_line(Vector2(270, -640), Vector2(270, -62), Color(0.3, 0.26, 0.36), 2.0)
	draw_arc(Vector2(270, -54), 9.0, 0, TAU, 16, Color(PALE, 0.7), 4.0)
