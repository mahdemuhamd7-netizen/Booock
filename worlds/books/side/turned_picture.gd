extends SideRoom
## The way round the hall of the empty mirror: the picture in nine pieces. A mirror slid along a row or a column
## turns it round: its order the other way about, and every piece in it. Eight at the fewest, the most this
## picture can ask for (tests/test_book6.gd counts it).

const N := 3
const START := [Vector2i(8, 3), Vector2i(7, 3), Vector2i(6, 3), Vector2i(5, 1), Vector2i(4, 3), Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 2), Vector2i(0, 3)]
const ANSWER := [0, 1, 3, 0, 3, 4, 2, 3]
const SPOTS := [310.0, 400.0, 490.0, 700.0, 790.0, 880.0]       ## the rows, from the top, then the columns, from the left
const SIZE := Vector2(318, 372)
const CORNER := Vector2(436, -478)
var pieces: Array = START.duplicate()       # in each place: which piece, and how it is turned: 1 left for right, 2 upside down
var _turning := -1
var _left := 0.0                            # of the turn being shown
var _pull := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

func _build() -> void:
	gaze = 72.0
	guide("turned", 150.0)
	spot(Vector2(230, 0), "أرجع الصورة", func(): again(), 30.0)
	for k in 6:
		spot(Vector2(SPOTS[k], 0), "اعكس الصف" if k < N else "اعكس العمود", func(): turn(k), 34.0)
	if is_solved():
		pieces = range(N * N).map(func(i): return Vector2i(i, 0))

static func line(k: int) -> Array:
	return range(N).map(func(i): return k * N + i if k < N else i * N + k - N)

static func turned(all: Array, k: int) -> Array:
	var out := all.duplicate()
	var at := line(k)
	for i in N:
		var p: Vector2i = all[at[N - 1 - i]]
		out[at[i]] = Vector2i(p.x, p.y ^ (1 if k < N else 2))
	return out

static func whole(all: Array) -> bool:
	return range(N * N).all(func(i): return all[i] == Vector2i(i, 0))

func again() -> void:
	if is_solved():
		return
	pieces = START.duplicate()
	_left = 0.0
	Sound.play(&"lever", global_position + Vector2(230, -40))

func turn(k: int) -> void:
	_pull[k] = 1.0
	Sound.play(&"step_wood", global_position + Vector2(SPOTS[k], -40), 0.05)
	if is_solved():
		return
	pieces = turned(pieces, k)
	_turning = k
	_left = 1.0
	if whole(pieces):
		solve()

func _tick(delta: float) -> void:
	_left = move_toward(_left, 0.0, delta * 3.2)
	for k in 6:
		_pull[k] = move_toward(_pull[k], 0.0, delta * 4.0)

func _paint() -> void:
	var t := Painted.of(BlackMirrors.ART, "threaded")
	var cell := SIZE / N
	Painted.slab(self, Rect2(CORNER, SIZE).grow(14), Color(0.42, 0.43, 0.52))
	draw_rect(Rect2(CORNER, SIZE), BlackMirrors.INK)
	var moving := line(_turning) if _left > 0.0 else []
	var u := cos(smoothstep(0.0, 1.0, 1.0 - _left) * PI)        # the line turns over about its middle: 1 as it was, -1 as it is
	var before := turned(pieces, _turning) if _left > 0.0 else pieces
	for i in N * N:
		var p: Vector2i = before[i] if i in moving and u > 0.0 else pieces[i]
		var c := CORNER + (Vector2(i % N, i / N) + Vector2(0.5, 0.5)) * cell
		var s := Vector2(-1.0 if p.y & 1 else 1.0, -1.0 if p.y & 2 else 1.0)
		if i in moving:
			var middle := CORNER + SIZE * 0.5
			if _turning < N:
				c.x = middle.x + (c.x - middle.x) * absf(u)
				s.x *= maxf(absf(u), 0.02)
			else:
				c.y = middle.y + (c.y - middle.y) * absf(u)
				s.y *= maxf(absf(u), 0.02)
		draw_set_transform(c, 0.0, s)
		draw_texture_rect_region(t, Rect2(-cell * 0.5, cell), Rect2(Vector2(p.x % N, p.x / N) * t.get_size() / N, t.get_size() / N))
		if not is_solved():
			draw_rect(Rect2(-cell * 0.5, cell).grow(-1.0), Color(BlackMirrors.SILVER, 0.55), false, 1.5)
		draw_set_transform(Vector2.ZERO)
	for k in 6:                                                 # a post for each line, and at the picture's edge its mark
		var x: float = SPOTS[k]
		var near := absf(at().x - x) < 34.0
		var col := Color(1.0, 0.72, 0.8) if near else BlackMirrors.SILVER
		Painted.slab(self, Rect2(x - 4, -56 + _pull[k] * 10.0, 8, 56 - _pull[k] * 10.0), Color(0.34, 0.33, 0.42))
		var head := Rect2(x - 17, -84 + _pull[k] * 10.0, 34, 30)
		Painted.slab(self, head, Color(0.14, 0.12, 0.18))
		for i in N * N:
			var on := i in line(k)
			draw_rect(Rect2(head.position + Vector2(5 + (i % N) * 8.5, 4 + (i / N) * 7.8), Vector2(7, 6.2)), Color(col, 1.0 if on else 0.18))
		if near and not is_solved():
			var r := Rect2(CORNER + (Vector2(0, k * cell.y) if k < N else Vector2((k - N) * cell.x, 0)), Vector2(SIZE.x, cell.y) if k < N else Vector2(cell.x, SIZE.y))
			draw_rect(r.grow(3.0), Color(BlackMirrors.ROSE, 0.7 + 0.25 * sin(_t * 5.0)), false, 4.0)
	Painted.slab(self, Rect2(226, -46, 8, 46), Color(0.34, 0.33, 0.42))
	draw_arc(Vector2(230, -56), 9.0, 0.6, TAU, 16, BlackMirrors.SILVER, 3.5, true)
