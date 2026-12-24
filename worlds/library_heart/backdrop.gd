extends Node2D
## One background layer of the library heart, drawn in code (placeholder art).
## depth 0 = far (columns and distant stacks), 1 = middle (the six corridors meeting), 2 = near foreground.

@export_range(0, 2) var depth := 0

const FAR := Color(0.085, 0.072, 0.062)
const MID := Color(0.12, 0.1, 0.085)
const NEAR := Color(0.025, 0.022, 0.02)
const GOLD := Color(0.95, 0.72, 0.42)
## Every layer reaches from above the roof to below the deep archive's floor (the library runs from
## -1150 to 1800), so nothing ends in mid-air when the camera goes down. They used to stop at about
## 1100, and a foreground pillar showed as a black strip cut short in the archive.
const TALL := 3500.0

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

## Drawn once: every layer here is still, so nothing is redrawn frame by frame (that kept phones busy).

func _draw() -> void:
	match depth:
		0: _draw_far()
		1: _draw_mid()
		2: _draw_near()

func _draw_far() -> void:
	# the sky behind everything is the screen's clear colour (set by the library), so no full-screen fill here
	for it in _items:
		var x: float = it[0]
		var w: float = it[1]
		var shade := FAR * Color(it[2], it[2], it[2])
		draw_rect(Rect2(x, -1300, w, TALL), shade)
	for it in _items:
		var x: float = it[0]
		var w: float = it[1]
		var line := (FAR * Color(it[2], it[2], it[2])).darkened(0.35)
		for row in range(-25, int((-1300.0 + TALL) / 52.0)):
			draw_rect(Rect2(x, row * 52.0 - 1.0, w, 2.0), line)
	# columns rising out of sight
	for i in 14:
		var x := -700.0 + i * 520.0
		draw_rect(Rect2(x, -1700, 46, TALL + 400.0), FAR.darkened(0.3))

func _draw_mid() -> void:
	# six corridor mouths meeting in the heart, three each side of the index
	var centres := []
	for i in 18:
		centres.append(-500.0 + i * 340.0)
	# one row of mouths per storey: top, upper, ground, the archive and the deep archive
	for dy in [-1120.0, -560.0, 0.0, 560.0, 1120.0]:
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
		var flicker: float = _items[i % _items.size()]
		draw_circle(Vector2(cx, 420 + dy), 10.0 + 3.0 * flicker, GOLD * Color(1, 1, 1, 0.08 + 0.06 * flicker))
	if dy != 0.0:
		return
	# pale patches of the Blankness on the walls between corridors (PDF ch.1)
	for i in 12:
		var px := 150.0 + i * 520.0
		var py := 120.0 + fmod(i * 97.0, 160.0)
		var s := 1.0 + 0.06 * sin(i * 1.3)
		for k in 6:
			var off := Vector2(cos(k * 1.7 + i) * 18.0, sin(k * 2.3 + i) * 12.0) * s
			draw_circle(Vector2(px, py) + off, (16.0 - k * 1.6) * s, Color(0.9, 0.88, 0.84, 0.10))

func _draw_near() -> void:
	for it in _items:
		var x: float = it[0]
		var w: float = it[1]
		if it[2]:
			# a slim column close to the eye, a little see-through so nothing behind it is lost,
			# with a ring of old gold where each storey's floor would meet it
			var cw := 18.0 + w * 0.12
			draw_rect(Rect2(x, -1700, cw, TALL + 400.0), NEAR * Color(1, 1, 1, 0.7))
			draw_rect(Rect2(x + cw - 3.0, -1700, 3.0, TALL + 400.0), Color(0.09, 0.075, 0.06, 0.6))
			for y in [-500.0, 60.0, 620.0, 1180.0, 1740.0]:
				draw_rect(Rect2(x - 4.0, y - 10.0, cw + 8.0, 10.0), Color(0.05, 0.04, 0.03, 0.9))
				draw_rect(Rect2(x - 4.0, y - 10.0, cw + 8.0, 2.0), GOLD.darkened(0.7))
		else:
			# a chain hanging into view: links side on and face on, in turn
			for k in 50:
				var y := -1150.0 + k * 14.0
				if k % 2 == 0:
					draw_rect(Rect2(x - 3, y - 6, 6, 12), NEAR)
				else:
					draw_rect(Rect2(x - 6, y - 3, 12, 6), NEAR)
