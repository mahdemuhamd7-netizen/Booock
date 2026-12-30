class_name WayBetween
extends Node2D
## The open rise or drop between two halls whose floors stand at different heights, climbed in the manner of its
## own book. Both ways can be gone: up it by its ledges, lift, stream or spring, and down it by those or a fall.
## It stands at the end of the first hall's floor, and is WIDE across.

enum Kind { STEPS, LIFT, STREAM, SPRING }

const WIDE := 320.0
const LEDGE := 80.0              ## from one ledge up to the next: a jump reaches 106
const LIFT_SPEED := 130.0
const LIFT_WAIT := 1.2
const STREAM_SPEED := 340.0
const SPARE := 70.0              ## how far over the upper floor a stream or a spring takes him

@export var rise := 0.0          ## from the first hall's floor to the next one's: up is less than 0, as y is
@export var kind := Kind.STEPS
@export var tint := Color(0.6, 0.85, 1.0)      ## of its water or its cloth
var low := 0.0
var high := 0.0
var _world: BookWorld
var _ledges: Array[Rect2] = []
var _lift: AnimatableBody2D
var _down := true                ## where the lift is going, or waits
var _wait := 0.0
var _press := 0.0                ## how far the spring is pressed in, 0 to 1
var _t := 0.0
var _back := Node2D.new()        ## the wall behind, seen from above: or it would look like a pit without a floor

func _ready() -> void:
	_world = get_parent() as BookWorld
	low = maxf(rise, 0.0)
	high = minf(rise, 0.0)
	_back.show_behind_parent = true
	_back.modulate.a = 0.0
	_back.draw.connect(func(): Strata.wall(_back, Rect2(-80 if rise < 0.0 else 0, high, WIDE + 80.0, low - high), Color(0.24, 0.24, 0.24), _world.call("region")))
	add_child(_back)
	match kind:
		Kind.STEPS:
			var j := 1
			while high + j * LEDGE < low - 30.0:
				_ledges.append(Rect2(from_cliff(70.0 if j % 2 else 200.0) - 55.0, high + j * LEDGE, 110, 14))
				j += 1
			var b := StaticBody2D.new()
			add_child(b)
			for r in _ledges:
				_thin(b, r)
		Kind.LIFT:
			_lift = AnimatableBody2D.new()
			_lift.position = Vector2(from_cliff(78.0), low)
			add_child(_lift)
			_thin(_lift, Rect2(-65, 0, 130, 14))

func _thin(b: PhysicsBody2D, r: Rect2) -> void:
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	c.one_way_collision = true
	b.add_child(c)

## x at this distance from the wall under the higher floor
func from_cliff(d: float) -> float:
	return WIDE - d if rise < 0.0 else d

func _physics_process(delta: float) -> void:
	if not AbilityManager.time_runs():
		return
	_t += delta
	_press = move_toward(_press, 0.0, delta * 4.0)
	var w := _world.wanderer
	var p := w.global_position - global_position
	var near := absf(p.x - from_cliff(60.0)) < 45.0
	match kind:
		Kind.LIFT:
			if _wait > 0.0:
				_wait -= delta
			else:
				var to := low if _down else high
				_lift.position.y = move_toward(_lift.position.y, to, LIFT_SPEED * delta)
				if _lift.position.y == to:
					_down = not _down
					_wait = LIFT_WAIT
		Kind.STREAM:
			if near and p.y < low + 4.0 and p.y > high - SPARE:
				w.velocity.y = move_toward(w.velocity.y, -STREAM_SPEED, 5200.0 * delta)
		Kind.SPRING:
			if near and w.is_on_floor() and absf(p.y - low) < 6.0:
				w.velocity.y = -sqrt(2.0 * Wanderer.GRAVITY_UP * (low - high + SPARE))
				_press = 1.0
				Sound.play(&"jump", w.global_position, 0.05)

func _process(delta: float) -> void:
	_back.modulate.a = move_toward(_back.modulate.a, 1.0 if _world.wanderer.global_position.y - position.y < high + 90.0 else 0.0, delta * 3.0)
	if kind != Kind.STEPS and OnScreen.near(self, 900.0):
		queue_redraw()

func _draw() -> void:
	var cliff := from_cliff(0.0)
	Painted.slab(self, Rect2(cliff - 6.0, high, 12, low - high), Color(0.2, 0.16, 0.16))       # the wall's edge, plain to see
	Painted.edge(self, Vector2(cliff - 10.0, high), 20.0)
	var at := from_cliff(60.0)
	match kind:
		Kind.STEPS:
			for r in _ledges:
				_board(r)
		Kind.LIFT:
			var x := from_cliff(78.0)
			for s: float in [-52.0, 52.0]:       # the ropes it hangs by, and the wheels they run on
				draw_line(Vector2(x + s, high - 150), Vector2(x + s, _lift.position.y), Color(0.12, 0.09, 0.08), 3.0)
				draw_circle(Vector2(x + s, high - 150), 13.0, Color(0.12, 0.09, 0.08))
				draw_circle(Vector2(x + s, high - 150), 9.0, Color(0.62, 0.44, 0.26))
			Painted.slab(self, Rect2(x - 72, high - 174, 144, 12), Color(0.36, 0.26, 0.19))
			_board(Rect2(x - 65, _lift.position.y, 130, 14))
		Kind.STREAM:
			var top := high - SPARE
			draw_polygon(PackedVector2Array([Vector2(at - 45, top), Vector2(at + 45, top), Vector2(at + 45, low), Vector2(at - 45, low)]), PackedColorArray([Color(tint, 0.12), Color(tint, 0.12), Color(tint, 0.55), Color(tint, 0.55)]))
			for k in 14:                         # threads of it and drops, all going up
				var u := fposmod(k * 0.37 + _t * (0.42 + 0.06 * (k % 3)), 1.0)
				var q := Vector2(at - 38.0 + fposmod(k * 29.0, 76.0) + 4.0 * sin(_t * 3.0 + k), lerpf(low, top, u))
				draw_line(q, q + Vector2(0, 26.0 + 9.0 * (k % 3)), Color(1, 1, 1, 0.5 * sin(u * PI)), 2.0, true)
			for k in 5:
				draw_arc(Vector2(at - 36.0 + k * 18.0, top + 3.0 * sin(_t * 4.0 + k)), 10.0, PI, TAU, 8, Color(1, 1, 1, 0.65), 2.5, true)
			Painted.slab(self, Rect2(at - 52, low - 8, 104, 8), Color(0.45, 0.42, 0.44))
		Kind.SPRING:
			var tall := 26.0 - 16.0 * _press
			var pad := PackedVector2Array()
			for i in 13:
				var a := PI + i * PI / 12.0
				pad.append(Vector2(at + cos(a) * 46.0, low - tall * 0.55 + sin(a) * tall * 0.55))
			pad.append_array([Vector2(at + 50, low), Vector2(at - 50, low)])
			Painted.cut(self, pad, tint)
			for k in 3:
				draw_circle(Vector2(at - 22.0 + k * 22.0, low - tall * 0.6), 2.6, tint.darkened(0.45))
			for k in 3:                          # what it does, shown over it
				var y := low - 60.0 - k * 26.0 - fposmod(_t * 20.0, 26.0)
				draw_polyline(PackedVector2Array([Vector2(at - 12, y + 8), Vector2(at, y), Vector2(at + 12, y + 8)]), Color(tint.lightened(0.4), 0.55 - k * 0.15), 3.0, true)

func _board(r: Rect2) -> void:
	Strata.wall(self, r, Color(0.3, 0.3, 0.3), _world.call("region"))
	Painted.edge(self, r.position, r.size.x)
