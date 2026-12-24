extends Node2D
## One background layer of the library heart, drawn in code (placeholder art).
## depth 0 = far (columns and distant stacks), 1 = middle (the six corridors meeting), 2 = near foreground.

@export_range(0, 2) var depth := 0

const FAR := Color(0.085, 0.072, 0.062)
const MID := Color(0.12, 0.1, 0.085)
const NEAR := Color(0.025, 0.022, 0.02)
const GOLD := Color(0.95, 0.72, 0.42)

var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _items: Array = []

func _ready() -> void:
	_rng.seed = 11 + depth
	match depth:
		0:
			for i in 40:
				_items.append([-900.0 + i * 180.0 + _rng.randf_range(-30, 30), _rng.randf_range(80, 170), _rng.randf_range(0.6, 1.0)])
		1:
			for i in 24:
				_items.append(_rng.randf_range(0, 1))
		2:
			for i in 16:
				_items.append([-500.0 + i * 760.0 + _rng.randf_range(-120, 120), _rng.randf_range(80, 140), _rng.randf() < 0.5])

func _process(delta: float) -> void:
	_t += delta
	if depth >= 1:
		queue_redraw()

func _draw() -> void:
	match depth:
		0: _draw_far()
		1: _draw_mid()
		2: _draw_near()

func _draw_far() -> void:
	draw_rect(Rect2(-1500, -1700, 14000, 3100), Color(0.045, 0.04, 0.035))
	for it in _items:
		var x: float = it[0]
		var w: float = it[1]
		var shade := FAR * Color(it[2], it[2], it[2])
		draw_rect(Rect2(x, -1300, w, 2200), shade)
		for row in range(-25, 14):
			draw_line(Vector2(x, row * 52.0), Vector2(x + w, row * 52.0), shade.darkened(0.35), 2.0)
	# columns rising out of sight
	for i in 14:
		var x := -700.0 + i * 520.0
		draw_rect(Rect2(x, -1700, 46, 2700), FAR.darkened(0.3))

func _draw_mid() -> void:
	# six corridor mouths meeting in the heart, three each side of the index
	var centres := []
	for i in 18:
		centres.append(-500.0 + i * 340.0)
	for dy in [0.0, -560.0, -1120.0]:
		_draw_mouths(centres, dy)

func _draw_mouths(centres: Array, dy: float) -> void:
	for i in centres.size():
		var cx: float = centres[i] + 200.0
		var w := 150.0
		var top := 170.0 + dy
		var arch := PackedVector2Array()
		arch.append(Vector2(cx - w / 2, 760 + dy))
		for k in 13:
			var a := PI + PI * k / 12.0
			arch.append(Vector2(cx + cos(a) * w / 2, top + w / 2 + sin(a) * w / 2))
		arch.append(Vector2(cx + w / 2, 760 + dy))
		draw_colored_polygon(arch, Color(0.015, 0.013, 0.012))
		draw_polyline(arch, MID.lightened(0.08), 6.0)
		# a faint light deep in each corridor
		var flicker := 0.5 + 0.5 * sin(_t * (0.7 + _items[i] * 0.6) + i)
		draw_circle(Vector2(cx, 420 + dy), 10.0 + 3.0 * flicker, GOLD * Color(1, 1, 1, 0.08 + 0.06 * flicker))
	if dy != 0.0:
		return
	# pale patches of the Blankness on the walls between corridors (PDF ch.1)
	for i in 12:
		var px := 150.0 + i * 520.0
		var py := 120.0 + fmod(i * 97.0, 160.0)
		var s := 1.0 + 0.06 * sin(_t * 0.8 + i)
		for k in 6:
			var off := Vector2(cos(k * 1.7 + i) * 18.0, sin(k * 2.3 + i) * 12.0) * s
			draw_circle(Vector2(px, py) + off, (16.0 - k * 1.6) * s, Color(0.9, 0.88, 0.84, 0.10))

func _draw_near() -> void:
	for it in _items:
		var x: float = it[0]
		var w: float = it[1]
		if it[2]:
			# a pillar passing close by: it thins to nothing toward the middle of the screen, so it frames
			# the view but never hides the Wanderer, a door or a ledge
			var sx := (get_global_transform_with_canvas() * Vector2(x + w * 0.5, 0)).x / get_viewport_rect().size.x
			var a := smoothstep(0.3, 0.52, absf(sx - 0.5)) * 0.8
			if a > 0.01:
				draw_rect(Rect2(x, -1700, w, 3600), Color(NEAR, a))
		else:
			# a chain hanging into view
			for k in 50:
				draw_arc(Vector2(x, -1150 + k * 14.0), 5.0, 0, TAU, 8, NEAR, 3.0)
