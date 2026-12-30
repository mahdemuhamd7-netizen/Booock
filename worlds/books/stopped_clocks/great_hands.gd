class_name GreatHands
extends Node2D
## The tower's great clock from behind, and the last thing the city waits for: both hands at midnight. The
## hands carry him. At six of the hours, and on the floor, a small wheel is set that turns the hands; he can
## reach an hour's wheel only while a hand holds him up at that hour, and what it turns is often the hand he
## stands on. Time held, a wheel can be wound and nothing moves until time runs, so he may be standing on the
## other hand by then. Five minutes are all that is missing, and it takes eleven wheels at the fewest; without
## holding time it cannot be done (tests/hands_solver.py searches every state).

const KEY := "clock_face"
const HUB := Vector2(0, -225)
const LONG := 190.0
const SHORT := 100.0
const START := [1, 0]                 # long, short: marks clockwise from the top as he sees them, from behind
const MARKS := {1: [-2, 2], 3: [0, -3], 4: [3, 0], 5: [-2, -2], 6: [4, 3], 10: [4, 0]}
const FLOOR := [[-3, 0], [3, 0]]
const FLOOR_X := [258.0, 328.0]
const WIDE := 64.0
const BEAT := 0.45                    # a hand's way from one hour to the next
const MOON := Color(0.78, 0.86, 1.0)
const STEEL := Color(0.62, 0.72, 0.88)
const BRONZE := StoppedClocks.BRONZE

var hands := START.duplicate()
var left := [0, 0]                    # hours each hand has still to go
var _go := 0.0                        # how far through the beat they are now making
var _bodies: Array[AnimatableBody2D] = []
var _wheel: Interactable
var _floor: Array[Interactable] = []
var _spin := 0.0
var _after := 0.0
var _font: Font
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	_font = load("res://resources/fonts/text_bold.tres")
	if solved():
		hands = [0, 0]
	for i in 2:
		var b := AnimatableBody2D.new()
		b.sync_to_physics = false
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(WIDE, 10)
		c.shape = s
		c.position = Vector2(0, 5)
		c.one_way_collision = true
		c.disabled = solved()
		b.add_child(c)
		b.position = tip(i)
		add_child(b)
		_bodies.append(b)
	_wheel = _spot(Vector2.ZERO, 60.0, func(): _wind(MARKS[hands[under()]]))
	for k in 2:
		_floor.append(_spot(Vector2(FLOOR_X[k], 0), 26.0, func(): _wind(FLOOR[k])))

func _spot(p: Vector2, reach: float, fn: Callable) -> Interactable:
	var s := Interactable.new()
	s.position = p
	s.prompt = "لفّ العجلة"
	s.reach = reach
	s.reach_up = 20.0
	add_child(s)
	s.used.connect(func(_by): fn.call())
	return s

func solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func still() -> bool:
	return left == [0, 0]

static func _dir(m: float) -> Vector2:
	return Vector2.from_angle(m * TAU / 12.0 - PI * 0.5)

## where a hand points now, in hours
func _aim(i: int) -> float:
	return hands[i] + signi(left[i]) * smoothstep(0.0, 1.0, _go) - (_after * [1.0, 1.0 / 12.0][i] if solved() else 0.0)

func tip(i: int) -> Vector2:
	return HUB + _dir(_aim(i)) * [LONG, SHORT][i]

## the hand bearing him, or -1
func under() -> int:
	var w := city.wanderer
	if not w.is_on_floor():
		return -1
	for i in 2:
		var d := w.global_position - global_position - _bodies[i].position
		if absf(d.x) < WIDE * 0.5 + 9.0 and absf(d.y) < 6.0:
			return i
	return -1

func _wind(by: Array) -> void:
	if not still() or solved():
		return
	left = by.duplicate()
	_go = 0.0
	_spin += 1.0
	Sound.play(&"lever", city.wanderer.global_position, 0.05, -3.0)

func _physics_process(delta: float) -> void:
	var w := city.wanderer
	var runs := AbilityManager.time_runs()
	if runs and not still():
		_go += delta / BEAT
		if _go >= 1.0:
			_go = 0.0
			for i in 2:
				var s := signi(left[i])
				hands[i] = posmod(hands[i] + s, 12)
				left[i] -= s
			Sound.play(&"lift_stop", global_position + HUB, 0.05, -6.0)
			if still() and hands == [0, 0]:
				_midnight()
	if solved() and runs:
		_after += delta / 60.0
	for i in 2:
		_bodies[i].position = tip(i)
	var u := under() if still() and not solved() else -1
	_wheel.enabled = u >= 0 and MARKS.has(hands[u])
	if _wheel.enabled:
		_wheel.position = w.global_position - global_position
	for f in _floor:
		f.enabled = still() and not solved()
	if OnScreen.near(self, 800.0, HUB):
		queue_redraw()

func _midnight() -> void:
	ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
	Sound.play(&"reveal", global_position + HUB)
	for b in _bodies:
		b.get_child(0).set_deferred("disabled", true)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(global_position + HUB, 200.0, MOON)
		fx.motes(global_position + HUB, 24, MOON)

## what a wheel turns: a needle for each hand it moves, long or short, and an arrow round it for every hour
func _sign(c: Vector2, by: Array, lit: bool) -> void:
	Painted.mid(self, Painted.city("lens"), c, 76.0, Color.WHITE if lit else Color(0.72, 0.72, 0.8))
	draw_circle(c, 29.0, Color(0.08, 0.07, 0.08))
	draw_arc(c, 31.0, 0, TAU, 28, Color(BRONZE, 0.9 if lit else 0.45), 2.0)
	if lit:
		SoftGlow.paint(self, c, 60.0, Color(MOON, 0.3))
	for i in 2:
		if by[i] == 0:
			continue
		var col := STEEL if i == 0 else BRONZE
		var r: float = [21.0, 9.0][i]
		var s := signi(by[i])
		for k in absi(by[i]):
			var a: float = (k - (absi(by[i]) - 1) * 0.5) * [0.95, 1.5][i] * s - PI * 0.5
			var p := c + Vector2.from_angle(a) * r
			var ahead := Vector2(-sin(a), cos(a)) * s
			var out := Vector2.from_angle(a)
			var z: float = [8.5, 6.5][i]
			draw_colored_polygon(PackedVector2Array([p + ahead * z, p - ahead * z * 0.7 + out * z * 0.8, p - ahead * z * 0.7 - out * z * 0.8]), col)

func _draw() -> void:
	# the face, lit from outside by the moonlight the eye lets in; its numbers read backwards from in here
	SoftGlow.paint(self, HUB, 320.0, Color(MOON, 0.2))
	Painted.mid(self, Painted.city("dial_glass"), HUB, 452.0, Color(0.95, 1.0, 1.15))
	draw_arc(HUB, 122.0, 0, TAU, 48, Color(BRONZE, 0.18), 2.0)
	# part of the face is wiped away: nothing is written there any more, and the page lies at its edge
	for w in 5:            # thinning out towards its edge, as a stain does
		var gone := PackedVector2Array()
		var a := 1.3 - w * 0.05
		var b := 2.72 + w * 0.05
		for k in 25:
			gone.append(HUB + _dir(lerpf(a, b, k / 24.0)) * 215.0)
		for k in 25:
			var v := 1.0 - k / 24.0
			gone.append(HUB + _dir(lerpf(a, b, v)) * (212.0 - (24.0 + w * 6.0 + 5.0 * sin(v * 9.0)) * pow(sin(PI * clampf(v, 0.02, 0.98)), 0.6)))
		draw_colored_polygon(gone, Color(0.88, 0.88, 0.9, 0.3))
	var u := under() if still() else -1
	for m in 12:
		var v := _dir(m)
		if m != 2:                                 # its mark went with that part
			draw_line(HUB + v * 204.0, HUB + v * 212.0, BRONZE, 4.0)
		var n := str(12 if m == 0 else 12 - m)
		var sz := _font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		draw_set_transform(HUB + v * 72.0, 0.0, Vector2(-1, 1))
		draw_string(_font, Vector2(-sz.x * 0.5, 7), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(MOON, 0.55))
		draw_set_transform(Vector2.ZERO)
	for m: int in MARKS:
		_sign(HUB + _dir(m) * 146.0, MARKS[m], u >= 0 and hands[u] == m)
	for i in 2:
		var at := tip(i)
		var col := STEEL if i == 0 else BRONZE
		var t := Painted.city("hand")
		var grow := HUB.distance_to(at) / (t.get_height() * 0.815)        # from the hole in its foot to its point
		draw_set_transform(HUB, (at - HUB).angle() + PI * 0.5, Vector2.ONE * grow)
		draw_texture(t, -Vector2(t.get_width() * 0.5, t.get_height() * 0.815), col.lightened(0.35))
		draw_set_transform(Vector2.ZERO)
		if not solved():
			Painted.plank(self, Rect2(at - Vector2(WIDE * 0.5, 0), Vector2(WIDE, 14)))
			draw_line(at - Vector2(WIDE * 0.5, 0), at + Vector2(WIDE * 0.5, 0), col.lightened(0.2), 3.0)
	Painted.mid(self, Painted.city("gear"), HUB, 34.0)
	for k in 2:
		var p := Vector2(FLOOR_X[k], -34)
		Painted.post(self, p + Vector2(-5, 8), 26.0, 10.0)
		_sign(p + Vector2(0, -16), FLOOR[k], _floor[k].highlighted)
