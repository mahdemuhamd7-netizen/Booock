extends SideRoom
## The way round the hall the white eats: an owner whose name is four signs out of six, no sign twice. Each time it
## is called it answers with lights: a full one for a sign in its place, a hollow one for a sign that is elsewhere.
## It holds to no name until only one is left that fits its answers, so luck does not find it, only thinking.
## After eight calls the white takes them all and it begins anew.

const PLACES := 4
const MOST := 8
const SPOTS := 330.0
const GAP := 90.0
var called: Array[int] = []
var calls: Array = []                # [the four signs, full lights, hollow lights]
var left: Array = []                 # every name that still fits
var _white := 0.0

func _build() -> void:
	gaze = 60.0
	guide("calling", 150.0)
	spot(Vector2(240, 0), "ابدأ من جديد", func(): again(), 30.0)
	for k in NamesHall.SIGNS.size() - 2:
		var i := spot(Vector2(SPOTS + k * GAP, 0), "نادِ العلامة", func(): call_sign(k), 34.0)
		i.set_meta("sign", k)
	again()

static func every() -> Array:
	var out := []
	for a in 6:
		for b in 6:
			for c in 6:
				for d in 6:
					if a != b and a != c and a != d and b != c and b != d and c != d:
						out.append([a, b, c, d])
	return out

## [in their places, elsewhere in the name]
static func lights(name_: Array, call_: Array) -> Vector2i:
	var full := 0
	var hollow := 0
	for i in PLACES:
		if name_[i] == call_[i]:
			full += 1
		elif call_[i] in name_:
			hollow += 1
	return Vector2i(full, hollow)

## what the owner answers: whatever leaves the most names still open
static func answer(open: Array, call_: Array) -> Vector2i:
	var by := {}
	for n in open:
		by.get_or_add(lights(n, call_), []).append(n)
	var best := Vector2i(PLACES, 0)
	for k: Vector2i in by:
		if k.x < PLACES and (best.x == PLACES or by[k].size() > by[best].size()):
			best = k
	return best

func again() -> void:
	left = every()
	calls.clear()
	called.clear()
	_white = 1.0

func call_sign(k: int) -> void:
	if is_solved() or k in called:
		return
	called.append(k)
	Sound.play(&"tap", global_position + Vector2(SPOTS + k * GAP, -40), 0.05)
	if called.size() < PLACES:
		return
	var a := answer(left, called)
	left = left.filter(func(n): return lights(n, called) == a)
	calls.append([called.duplicate(), a.x, a.y])
	called.clear()
	if a.x == PLACES:
		solve()
	elif calls.size() == MOST:
		Sound.play(&"shuffle", global_position + Vector2(640, -200))
		again()

func _tick(delta: float) -> void:
	_white = move_toward(_white, 0.0, delta * 0.8)

func _paint() -> void:
	var on := is_solved()
	var near := roundi((at().x - SPOTS) / GAP)
	for k in 6:                                       # the six signs, each on its own stone
		var p := Vector2(SPOTS + k * GAP, 0)
		var used := k in called
		SoftGlow.paint(self, p + Vector2(0, -50), 50.0, Color(GOLD, 0.35 if near == k and not used else 0.0))
		Painted.stand(self, Painted.of(LostNames.ART, "tablet"), p + Vector2(0, 2), 70.0, Color(0.55, 0.5, 0.5) if used else Color.WHITE)
		stroke(k, p + Vector2(-2, -31), 17.0)
	Painted.slab(self, Rect2(236, -46, 8, 46), Color(0.42, 0.3, 0.29))
	draw_arc(Vector2(240, -56), 9.0, 0.6, TAU, 16, NamesHall.CHALK, 3.5, true)
	var o := Vector2(1010, 0)
	Painted.stand(self, Painted.of(LostNames.ART, "niche"), o + Vector2(0, 2), 230.0)
	Painted.stand(self, Painted.of(LostNames.ART, "awake" if on else "asleep"), o + Vector2(0, -16 + sin(_t * 1.3) * 4.0), 170.0)
	var board := Rect2(330, -456, 580, 316)            # what has been called, two rows of four
	Painted.slab(self, board.grow(9), Color(0.36, 0.25, 0.25))
	draw_rect(board, Color(0.87, 0.79, 0.69))
	for i in MOST:
		var c := board.position + Vector2(8 + (i % 2) * 288, 6 + (i / 2) * 77)
		draw_rect(Rect2(c, Vector2(276, 72)), Color(0.93, 0.87, 0.78, 1.0 if i <= calls.size() else 0.4))
		var row: Array = calls[i][0] if i < calls.size() else (called if i == calls.size() and not on else [])
		for j in row.size():
			stroke(row[j], c + Vector2(30 + j * 46, 36), 16.0)
		if i < calls.size():
			for j in PLACES:
				var at_ := c + Vector2(222 + (j % 2) * 28, 22 + (j / 2) * 28)
				if j < calls[i][1]:
					draw_circle(at_, 9.5, Color(0.86, 0.46, 0.1))
					draw_arc(at_, 9.5, 0, TAU, 20, Color(0.3, 0.19, 0.2), 2.0, true)
				elif j < calls[i][1] + calls[i][2]:
					draw_arc(at_, 8.5, 0, TAU, 20, Color(0.3, 0.19, 0.2), 3.0, true)
				else:
					draw_circle(at_, 2.0, Color(0.3, 0.19, 0.2, 0.5))
	if _white > 0.0 and _t > 1.5:
		draw_rect(board, Color(NamesHall.CHALK, _white))

func stroke(n: int, c: Vector2, r: float) -> void:
	for s: Array in NamesHall.SIGNS[n]:
		draw_polyline(PackedVector2Array(s.map(func(p): return c + p * r)), NamesHall.INKS[n], maxf(r * 0.22, 3.0), true)
