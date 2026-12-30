extends SideRoom
## Book 1, beside the moonlight mirrors. Here time goes by his feet: the floor is laid in strips joined to two
## clocks, and a hand turns only while he walks the strip that is joined to it, onward to the right and back
## to the left. In the air, or while time is held, nothing counts. Both hands must stand at midnight at once,
## so what the middle strip turns has to be foreseen, leapt over, or crossed with time held.

const BRASS := Color(0.92, 0.68, 0.36)
const SILVER := Color(0.7, 0.8, 0.94)
const FIRST := Vector2(220, 820)       # the brass clock's strips...
const SECOND := Vector2(560, 1080)     # ...and the silver one's: they share the middle, where silver runs back
const SHARED := Vector2(560, 820)
const TURN := 900.0                    # steps for a whole turn of a hand
const NEAR := 0.035
var hands := [0.55, 0.2]               # parts of a turn past midnight
var _last := NAN
var _still := 0.0

func _build() -> void:
	guide("counting", 130.0)
	if is_solved():
		hands = [0.0, 0.0]

func right(i: int) -> bool:
	return absf(wrapf(hands[i], -0.5, 0.5)) < NEAR

func _tick(delta: float) -> void:
	var w := world.wanderer
	var x := at().x
	var counts := _inside and w.is_on_floor() and AbilityManager.time_runs() and not is_solved()
	if counts and not is_nan(_last) and absf(x - _last) < 20.0:
		var d := (x - _last) / TURN
		if x > FIRST.x and x < FIRST.y:
			hands[0] = fposmod(hands[0] + d, 1.0)
		if x > SECOND.x and x < SECOND.y:
			hands[1] = fposmod(hands[1] + (-d if x < SHARED.y else d), 1.0)
	_last = x if counts else NAN
	_still = _still + delta if right(0) and right(1) and absf(w.velocity.x) < 5.0 else 0.0
	if _still > 0.4 and _inside and w.is_on_floor():
		solve()

func _clock(c: Vector2, i: int, col: Color) -> void:
	var ok: bool = right(i) or is_solved()
	SoftGlow.paint(self, c, 130.0, Color(col, 0.28 if ok else 0.1))
	draw_circle(c, 66.0, col.darkened(0.5))
	draw_circle(c, 58.0, Color(0.09, 0.08, 0.1))
	draw_arc(c, 60.0, 0, TAU, 40, col, 4.0)
	for k in 12:
		var v := Vector2.from_angle(k * TAU / 12.0 - PI * 0.5)
		draw_line(c + v * (42.0 if k == 0 else 50.0), c + v * 56.0, col, 5.0 if k == 0 else 2.0)
	var h := Vector2.from_angle((0.0 if is_solved() else hands[i]) * TAU - PI * 0.5)
	draw_line(c - h * 10.0, c + h * 44.0, col.lightened(0.3), 5.0)
	draw_circle(c, 6.0, col)

func _strip(x0: float, x1: float, y: float, col: Color, dir: float) -> void:
	Painted.slab(self, Rect2(x0, y, x1 - x0, 7), col.darkened(0.25))
	var x := x0 + 24.0
	while x < x1 - 10.0:         # which way walking to the right turns the hand
		Painted.cut(self, PackedVector2Array([Vector2(x + 7 * dir, y + 3.5), Vector2(x - 5 * dir, y), Vector2(x - 5 * dir, y + 7)]), Color(0.08, 0.07, 0.08))
		x += 40.0

func _paint() -> void:
	var a := Vector2(390, -300)
	var b := Vector2(950, -300)
	for p: Array in [[a, BRASS, 390.0], [b, SILVER, 950.0]]:       # the rod from each clock down to its strip
		draw_line(p[0], Vector2(p[2], 0), Color(p[1], 0.35), 4.0)
	draw_line(Vector2(390, -120), Vector2(690, 0), Color(BRASS, 0.35), 4.0)
	draw_line(Vector2(950, -120), Vector2(690, 0), Color(SILVER, 0.35), 4.0)
	_clock(a, 0, BRASS)
	_clock(b, 1, SILVER)
	_strip(FIRST.x, SHARED.x, 0.0, BRASS, 1.0)
	_strip(SHARED.x, SHARED.y, 0.0, BRASS, 1.0)
	_strip(SHARED.x, SHARED.y, 10.0, SILVER, -1.0)
	_strip(SHARED.y, SECOND.y, 0.0, SILVER, 1.0)
