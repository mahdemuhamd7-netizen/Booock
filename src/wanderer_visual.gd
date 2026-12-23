extends Node2D
## Placeholder drawing of the Wanderer: a small hooded cloak with a lamp-lit rim.
## Real art replaces this once movement feels right.

const INK := Color(0.07, 0.062, 0.055)
const SHADE := Color(0.16, 0.135, 0.11)
const RIM := Color(0.95, 0.72, 0.42)
const EDGE := Color(0.93, 0.88, 0.78)
const SCARF := Color(0.86, 0.46, 0.22)
const EYE := Color(1.0, 0.86, 0.6)

@onready var body: Wanderer = get_parent()

var _squash := Vector2.ONE
var _stride := 0.0
var _t := 0.0
var _tail: PackedVector2Array = []

func _ready() -> void:
	body.jumped.connect(func(): _squash = Vector2(0.78, 1.25))
	body.landed.connect(func(impact: float): _squash = Vector2(1.0 + clampf(impact / 2200.0, 0.08, 0.32), 1.0 - clampf(impact / 2600.0, 0.06, 0.26)))
	for i in 6:
		_tail.append(Vector2(0, -34))

func _process(delta: float) -> void:
	_t += delta
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-14.0 * delta))
	var speed := absf(body.velocity.x)
	if body.is_on_floor() and speed > 10.0:
		_stride += delta * speed / 22.0
	else:
		_stride = lerpf(_stride, roundf(_stride / PI) * PI, 1.0 - exp(-10.0 * delta))
	# scarf tail: each point follows the one before, trailing behind motion
	var anchor := Vector2(-4 * body.facing, -34)
	_tail[0] = anchor
	var drift := Vector2(-body.velocity.x * 0.02 - 3.0 * body.facing, -body.velocity.y * 0.012 + 1.2)
	for i in range(1, _tail.size()):
		var target := _tail[i - 1] + Vector2(-4.0 * body.facing, 2.4) + drift * 0.6 + Vector2(0, sin(_t * 3.0 + i) * 0.8)
		_tail[i] = _tail[i].lerp(target, 1.0 - exp(-18.0 * delta))
	queue_redraw()

func _draw() -> void:
	var f := float(body.facing)
	var air := not body.is_on_floor()
	var lean := clampf(body.velocity.x / Wanderer.RUN_SPEED, -1.0, 1.0) * 3.0
	var breathe := sin(_t * 2.2) * 0.6 if absf(body.velocity.x) < 10.0 else 0.0
	draw_set_transform(Vector2.ZERO, 0.0, _squash * 1.15)

	# legs
	var swing := sin(_stride) * 6.0
	if air:
		draw_line(Vector2(-3, -10), Vector2(-5 - 2 * f, -1), INK, 3.0)
		draw_line(Vector2(3, -10), Vector2(4 + 3 * f, -4), INK, 3.0)
	else:
		draw_line(Vector2(-3, -10), Vector2(-3 + swing, 0), INK, 3.0)
		draw_line(Vector2(3, -10), Vector2(3 - swing, 0), INK, 3.0)

	# scarf
	var tail := PackedVector2Array()
	for p in _tail:
		tail.append(p)
	draw_polyline(tail, SCARF, 3.2, true)

	# cloak
	var hem_sway := sin(_t * 3.0) * 1.0 - body.velocity.x * 0.012
	var top := Vector2(lean * 0.5, -46 + breathe)
	var cloak := PackedVector2Array([
		top,
		Vector2(8 + lean, -37 + breathe),
		Vector2(12 + hem_sway, -9),
		Vector2(5 + hem_sway, -7),
		Vector2(-3 + hem_sway, -9),
		Vector2(-11 + hem_sway, -8),
		Vector2(-8 + lean, -37 + breathe),
	])
	draw_colored_polygon(cloak, INK)
	# thin pale outline so the small figure reads against the dark shelves
	var outline := cloak.duplicate()
	outline.append(cloak[0])
	draw_polyline(outline, EDGE * Color(1, 1, 1, 0.55), 1.2, true)
	# lamp light catches the side facing forward
	var rim := PackedVector2Array([cloak[0], cloak[1], cloak[2]]) if f > 0 else PackedVector2Array([cloak[0], cloak[6], cloak[5]])
	draw_polyline(rim, RIM.darkened(0.15), 1.6, true)
	# hood opening and eyes
	var face := Vector2(3.5 * f + lean * 0.5, -38 + breathe)
	draw_circle(face, 4.2, Color(0.02, 0.018, 0.016))
	draw_circle(face + Vector2(1.6 * f, -0.4), 1.0, EYE)
	draw_circle(face + Vector2(-0.6 * f, -0.4), 0.8, EYE.darkened(0.3))
	draw_set_transform(Vector2.ZERO)
