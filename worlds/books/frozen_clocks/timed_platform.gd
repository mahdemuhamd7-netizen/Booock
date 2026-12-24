class_name TimedPlatform
extends AnimatableBody2D
## A part of the town's machinery that moves by the clock of a TimeSwitch: a lift, a bridge plate rising
## from the canal, a beam sliding out of a wall. Stopped, it holds where it is. It stands on `base` at
## amount 0 and on base + travel at amount 1. Thin and one-way, so it never crushes the Wanderer.

enum Profile { LIFT, PLATE, BEAM }
enum Look { LIFT, PLATE, BEAM }

const BRASS := Color(0.66, 0.54, 0.36)
const IRON := Color(0.16, 0.17, 0.21)
const FROST := Color(0.72, 0.84, 0.95)
const WOOD := Color(0.17, 0.13, 0.1)

@export var switch_path: NodePath
@export var size := Vector2(140, 16)
@export var travel := Vector2(0, -290)
@export var period := 6.0
@export var phase := 0.0
@export var profile := Profile.LIFT
@export var look := Look.LIFT
@export var fixed_key := ""      ## once this puzzle is solved it rests at amount 1
@export var appear_key := ""     ## until this puzzle is solved it stays at amount 0, not solid
@export var clip_x := -INF       ## nothing is drawn left of this world x (the wall it slides out of)

var amount := 0.0
var base := Vector2.ZERO
var _switch: TimeSwitch
var _shape: CollisionShape2D

func _ready() -> void:
	base = position
	sync_to_physics = true
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.position = size * 0.5
	_shape.one_way_collision = true
	add_child(_shape)
	_switch = get_node_or_null(switch_path) as TimeSwitch
	amount = _target()
	position = base + travel * amount

func _solved(key: String) -> bool:
	return key != "" and ProgressManager.has(WorldManager.current_id(), "puzzles", key)

func _target() -> float:
	if appear_key != "":
		return 1.0 if _solved(appear_key) else 0.0
	if _solved(fixed_key):
		return 1.0
	return shape_at(fposmod((_switch.clock if _switch else 0.0) / period + phase, 1.0), profile)

## how far along it is at a point u (0..1) of its cycle
static func shape_at(u: float, p: int) -> float:
	match p:
		Profile.LIFT:   # waits below, rises, waits above, comes down
			if u < 0.2: return 0.0
			if u < 0.5: return smoothstep(0.0, 1.0, (u - 0.2) / 0.3)
			if u < 0.7: return 1.0
			return 1.0 - smoothstep(0.0, 1.0, (u - 0.7) / 0.3)
		Profile.PLATE:
			if u < 0.15: return smoothstep(0.0, 1.0, u / 0.15)
			if u < 0.55: return 1.0
			if u < 0.7: return 1.0 - smoothstep(0.0, 1.0, (u - 0.55) / 0.15)
			return 0.0
		_:
			if u < 0.12: return smoothstep(0.0, 1.0, u / 0.12)
			if u < 0.62: return 1.0
			if u < 0.74: return 1.0 - smoothstep(0.0, 1.0, (u - 0.62) / 0.12)
			return 0.0

func _physics_process(delta: float) -> void:
	var t := _target()
	if appear_key != "" or _solved(fixed_key):
		amount = move_toward(amount, t, delta * 1.2)
	else:
		amount = t
	position = base + travel * amount
	_shape.disabled = appear_key != "" and amount < 0.9
	if OnScreen.near(self, 700.0):
		queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var cut := clip_x - global_position.x
	if cut > 0.0:
		r = Rect2(Vector2(cut, 0), Vector2(size.x - cut, size.y))
		if r.size.x <= 0.0:
			return
	match look:
		Look.LIFT:
			# hung on two chains from the dark above
			for x in [10.0, size.x - 10.0]:
				draw_line(Vector2(x, 0), Vector2(x, -420), IRON.lightened(0.15), 2.0)
			draw_rect(r, BRASS.darkened(0.35))
			draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), BRASS.lightened(0.1))
			for k in int(r.size.x / 22.0):
				draw_circle(r.position + Vector2(11 + k * 22.0, 10), 2.0, BRASS.darkened(0.1))
		Look.PLATE:
			# an iron plate on a ram that comes up out of the ice
			draw_rect(Rect2(size.x * 0.5 - 10, size.y, 20, 240), IRON.darkened(0.2))
			draw_rect(Rect2(size.x * 0.5 - 4, size.y, 3, 240), IRON.lightened(0.1))
			draw_rect(r, IRON)
			draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), FROST.darkened(0.35))
			for k in int(r.size.x / 18.0):
				var x := 9.0 + k * 18.0
				draw_colored_polygon(PackedVector2Array([Vector2(x - 6, size.y), Vector2(x + 6, size.y), Vector2(x, size.y + 8)]), IRON.darkened(0.3))
			draw_circle(Vector2(12, 9), 2.2, BRASS)
			draw_circle(Vector2(size.x - 12, 9), 2.2, BRASS)
		Look.BEAM:
			draw_rect(r, WOOD)
			draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), WOOD.lightened(0.35))
			draw_rect(Rect2(Vector2(size.x - 10, 0), Vector2(10, size.y)), BRASS.darkened(0.25))
