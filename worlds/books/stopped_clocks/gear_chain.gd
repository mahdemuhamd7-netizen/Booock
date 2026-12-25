class_name GearChain
extends Node2D
## The tower's clockwork. The motor turns one way for ever; the door's gear must turn the same way to wind
## the door up. Between them sit five gears, each pushed into the train or pulled out of it by a slash.
## Gears that touch turn opposite ways, so three that all touch one another lock fast and nothing moves.

const KEY := "gear_chain"
const QUARTER := 9
const R := 38.0
const NAMES := ["M", "A", "B", "C", "E", "F", "D"]
const AT := [Vector2(-119, -94), Vector2(-42, -125), Vector2(0, -53), Vector2(41, -125), Vector2(118, -93), Vector2(-78, -22), Vector2(77, -21)]
const MESH := [[0, 1], [0, 5], [1, 2], [1, 3], [2, 3], [2, 5], [2, 6], [3, 4], [4, 6]]
const LOOSE := [1, 2, 3, 4, 5]     # the five that can be moved; 0 is the motor, 6 the door's gear
const SPEED := 1.2
const BRASS := Color(0.86, 0.66, 0.36)
const IRON := Color(0.16, 0.14, 0.13)

var engaged := [true, true, true, true, true, true, true]
var spin := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _push := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]     # 1 in the train, 0 pulled out: eases
var _jam := 0.0
var _strike := StrikeSpot.new()
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	if solved():
		engaged = [true, true, false, true, true, false, true]
		_push = [1.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0]

func solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

## 1 or -1 for each gear the motor turns, 0 for the still; all 0 when the train has locked fast
func turning() -> Array:
	var dir := [0, 0, 0, 0, 0, 0, 0]
	dir[0] = 1
	var todo := [0]
	while not todo.is_empty():
		var i: int = todo.pop_back()
		for m in MESH:
			var j: int = m[1] if m[0] == i else (m[0] if m[1] == i else -1)
			if j < 0 or not engaged[j]:
				continue
			if dir[j] == 0:
				dir[j] = -dir[i]
				todo.append(j)
			elif dir[j] == dir[i]:
				return [0, 0, 0, 0, 0, 0, 0]
	return dir

func locked() -> bool:
	return turning()[0] == 0

func door_right() -> bool:
	return turning()[6] == 1

func toggle(i: int) -> void:
	engaged[i] = not engaged[i]
	Sound.play(&"lift_stop", global_position + AT[i], 0.05, -4.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(global_position + AT[i], 40.0)
		if locked():
			fx.shake(2.0)

func _physics_process(delta: float) -> void:
	if not solved():
		var pts: Array = []
		for i in LOOSE:
			pts.append(global_position + AT[i])
		var k := _strike.struck(city.wanderer, pts, R * 0.6)
		if k >= 0:
			toggle(LOOSE[k])
	var dir := turning()
	var runs := AbilityManager.time_runs()
	for i in 7:
		_push[i] = move_toward(_push[i], 1.0 if engaged[i] else 0.0, delta * 4.0)
		if runs:
			spin[i] += dir[i] * SPEED * delta
	_jam = move_toward(_jam, 1.0 if dir[0] == 0 else 0.0, delta * 3.0)
	if runs and not solved() and dir[6] == 1:
		ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
		Sound.play(&"reveal", global_position + AT[6])
	if OnScreen.near(self, 800.0):
		queue_redraw()

func _gear(c: Vector2, r: float, a: float, col: Color, teeth: int) -> void:
	var pts := PackedVector2Array()
	for k in teeth * 2:
		var u := a + k * PI / teeth
		pts.append(c + Vector2.from_angle(u) * (r + (5.0 if k % 2 == 0 else 0.0)))
	draw_colored_polygon(pts, col.darkened(0.45))
	draw_polyline(pts + PackedVector2Array([pts[0]]), col, 2.0, true)
	draw_circle(c, r * 0.62, col.darkened(0.6))
	for k in 4:
		draw_line(c, c + Vector2.from_angle(a + k * TAU / 4.0) * r * 0.62, col.darkened(0.2), 3.0)
	draw_circle(c, 6.0, col)

func _draw() -> void:
	# the back plate, and the axle slots the loose gears ride in
	draw_rect(Rect2(-170, -180, 340, 190), IRON)
	draw_rect(Rect2(-170, -180, 340, 4), BRASS.darkened(0.5))
	var dir := turning()
	var shake := Vector2(sin(Time.get_ticks_msec() * 0.06), 0) * 1.5 * _jam
	for i in 7:
		var out: float = 1.0 - _push[i]
		var c: Vector2 = AT[i] + Vector2(0, -10.0 * out) + (shake if engaged[i] else Vector2.ZERO)
		var col := BRASS.lerp(BRASS.darkened(0.55), out)
		if i == 0:
			col = Color(0.95, 0.55, 0.3)
		elif i == 6:
			col = Color(0.72, 0.84, 0.95)
		if city.hinting(QUARTER) and i in [1, 3, 4]:
			SoftGlow.paint(self, c, 70.0, Color(1.0, 0.75, 0.42, 0.22))
		_gear(c, R * (1.0 - 0.12 * out), spin[i] + float(i) * 0.3, col, 10)
		if dir[i] != 0 and i in [0, 6]:   # which way: an arrow round the motor and the door's gear
			_arrow(c, R + 12.0, dir[i], Color(col, 0.8))
	# the door's want: the way it must turn, painted on the plate beside it
	_arrow(AT[6] + Vector2(72, -14), 16.0, 1, Color(0.72, 0.84, 0.95, 0.9))

## an arc with a head, turning the way `s` says (1 the way a clock's hands go)
func _arrow(c: Vector2, r: float, s: int, col: Color) -> void:
	draw_arc(c, r, -2.4, -0.4, 12, col, 2.5, true)
	var a := -0.4 if s > 0 else -2.4
	var tip := c + Vector2.from_angle(a) * r
	var ahead := Vector2(-sin(a), cos(a)) * float(s)
	var side := Vector2.from_angle(a)
	draw_colored_polygon(PackedVector2Array([tip + ahead * 8.0, tip + side * 5.0, tip - side * 5.0]), col)
