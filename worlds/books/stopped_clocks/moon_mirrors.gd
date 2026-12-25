class_name MoonMirrors
extends Node2D
## The room under the tower's dial. Moonlight falls through a slit in the roof onto a mirror, and seven
## mirrors on posts stand between it and the glass eye that lights the dial from behind. A slash turns a
## mirror a quarter round (/ or \). The light runs along the rows and columns, turning at each mirror.

const KEY := "moon_mirrors"
const QUARTER := 10
const ROWS := [-200.0, -120.0, -40.0]
const COLS := [140.0, 250.0, 360.0, 470.0, 580.0]
const CELLS := [Vector2i(0, 0), Vector2i(0, 2), Vector2i(0, 4), Vector2i(1, 1), Vector2i(1, 4), Vector2i(2, 1), Vector2i(2, 2)]   # (row, column)
const ANSWER := [-1, -1, 1, 1, 1, -1, 1]     # 1 is /, -1 is \
const EYE := Vector2(690, -200)
const SLIT := Vector2(140, -470)
const LEFT := 30.0
const MOON := Color(0.78, 0.86, 1.0)
const SILVER := Color(0.8, 0.84, 0.9)

var state := [1, 1, 1, 1, 1, 1, 1]
var _turn := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]     # drawn angle, easing toward the state
var _strike := StrikeSpot.new()
var _lit := 0.0
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	if solved():
		state = ANSWER.duplicate()
	for i in CELLS.size():
		_turn[i] = _angle(state[i])

func solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func _angle(s: int) -> float:
	return -PI * 0.25 if s > 0 else PI * 0.25

func at(i: int) -> Vector2:
	return Vector2(COLS[CELLS[i].y], ROWS[CELLS[i].x])

## the light's path: points from the slit to where it ends, and whether it ends in the eye
func trace() -> Array:
	var pts := [SLIT]
	var r := 0
	var c := 0
	var d := Vector2i(1, 0)      # (row step, column step): falling
	for _n in 40:
		if r < 0 or r >= ROWS.size() or c < 0 or c >= COLS.size():
			var last: Vector2 = pts[-1]
			if d == Vector2i(0, 1):
				pts.append(Vector2(EYE.x, last.y))
				return [pts, r == 0]
			if d == Vector2i(0, -1):
				pts.append(Vector2(LEFT, last.y))
			elif d == Vector2i(1, 0):
				pts.append(Vector2(last.x, 0.0))
			else:
				pts.append(Vector2(last.x, SLIT.y))
			return [pts, false]
		var i := CELLS.find(Vector2i(r, c))
		if i >= 0:
			pts.append(at(i))
			if state[i] > 0:
				d = Vector2i(-d.y, -d.x)
			else:
				d = Vector2i(d.y, d.x)
		r += d.x
		c += d.y
	return [pts, false]

func _physics_process(delta: float) -> void:
	if not solved():
		var pts: Array = []
		for i in CELLS.size():
			pts.append(global_position + at(i))
		var k := _strike.struck(city.wanderer, pts, 20.0)
		if k >= 0:
			state[k] = -state[k]
			Sound.play(&"tap", global_position + at(k), 0.05, -2.0, 1100.0)
		if trace()[1]:
			ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
			Sound.play(&"reveal", global_position + EYE)
	for i in CELLS.size():
		_turn[i] = lerp_angle(_turn[i], _angle(state[i]), 1.0 - exp(-delta * 14.0))
	_lit = move_toward(_lit, 1.0 if trace()[1] else 0.0, delta * 1.5)
	if OnScreen.near(self, 900.0, Vector2(350, -200)):
		queue_redraw()

func _draw() -> void:
	# the slit in the roof, and the eye of glass at the far end
	draw_rect(Rect2(SLIT + Vector2(-18, -16), Vector2(36, 12)), Color(MOON, 0.8))
	SoftGlow.paint(self, SLIT, 70.0, Color(MOON, 0.3))
	var t: Array = trace()
	var pts: Array = t[0]
	for k in pts.size() - 1:
		draw_line(pts[k], pts[k + 1], Color(MOON, 0.18), 10.0, true)
		draw_line(pts[k], pts[k + 1], Color(MOON, 0.85), 2.5, true)
	draw_circle(pts[-1], 6.0, Color(MOON, 0.6))
	# posts and mirrors
	var wrong := -1
	if city.hinting(QUARTER):   # the first mirror on the light's way that is turned wrong
		for p in pts:
			var i := -1
			for j in CELLS.size():
				if at(j) == p:
					i = j
			if i >= 0 and state[i] != ANSWER[i]:
				wrong = i
				break
	for i in CELLS.size():
		var c := at(i)
		draw_line(c + Vector2(0, 10), Vector2(c.x, 0), Color(0.12, 0.1, 0.09), 4.0)
		draw_circle(c, 13.0, Color(0.1, 0.09, 0.1))
		var v := Vector2.from_angle(_turn[i]) * 16.0
		draw_line(c - v, c + v, SILVER, 5.0, true)
		draw_line(c - v * 0.8, c + v * 0.8, Color(1, 1, 1, 0.8), 1.5, true)
		if i == wrong:
			draw_arc(c, 22.0, 0, TAU, 20, Color(MOON, 0.45), 1.5, true)
	draw_circle(EYE, 18.0, Color(0.1, 0.1, 0.14))
	draw_circle(EYE, 18.0, Color(MOON, 0.5 + 0.5 * _lit), false, 3.0, true)
	draw_circle(EYE, 10.0, Color(MOON, 0.15 + 0.8 * _lit))
	if _lit > 0.0:
		SoftGlow.paint(self, EYE, 120.0, Color(MOON, 0.4 * _lit))
