class_name IndexGlow
extends Node2D
## The names carved on the stone index: some clear, some faint, some almost erased (PDF ch.1),
## and the lanterns of the upper galleries.
## Kept apart from the room so only these few lines are redrawn each frame.

const GOLD := Color(0.95, 0.72, 0.42)
var _t := 0.0
var _names: Array = []    # [y, x0, x1, clarity]

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ix := LibraryHeart.INDEX_X
	for row in 13:
		var y := 300.0 + row * 19.0
		_names.append([y, ix - 100.0 + rng.randf_range(0, 18), ix + 100.0 - rng.randf_range(0, 50), [1.0, 0.55, 0.15][rng.randi() % 3]])

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self, 1400.0, Vector2(LibraryHeart.CENTER_X, 0.0)):
		queue_redraw()

func _draw() -> void:
	# lanterns over the upper galleries and over the bridge under the dome, swaying a little on their chains
	var i := 0
	var lamps: Array = []
	for l in [1, 2]:
		for x in [LibraryHeart.HALL_X0 + 300.0, LibraryHeart.HALL_X1 - 300.0]:
			lamps.append([Vector2(x, LibraryHeart.LEVELS[l] - 200.0), 300.0])
	for x in [LibraryHeart.CENTER_X - 400.0, LibraryHeart.CENTER_X + 400.0]:
		lamps.append([Vector2(x, LibraryHeart.LEVELS[2] - 150.0), 330.0])
	for lamp in lamps:
		var hang: Vector2 = lamp[0]
		var chain: float = lamp[1]
		var top := hang - Vector2(0, chain)
		var sway := sin(_t * 0.6 + i * 1.7) * 0.025
		var p := top + Vector2(0, chain).rotated(sway)
		var f := 1.0 + 0.08 * sin(_t * 8.0 + i * 2.1) + 0.05 * sin(_t * 21.0 + i)
		draw_line(top, p - Vector2(0, 14).rotated(sway), Color(0.08, 0.07, 0.06), 2.0)
		for k in 3:
			draw_circle(p, (40.0 + k * 50.0) * f, GOLD * Color(1, 1, 1, 0.07 - k * 0.018))
		draw_set_transform(p, sway, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-12, -18), Vector2(12, -18), Vector2(8, -24), Vector2(-8, -24)]), GOLD.darkened(0.55))
		draw_colored_polygon(PackedVector2Array([Vector2(-10, -14), Vector2(10, -14), Vector2(13, 12), Vector2(-13, 12)]), Color(0.1, 0.08, 0.06))
		draw_colored_polygon(PackedVector2Array([Vector2(-6, -9), Vector2(6, -9), Vector2(8, 7), Vector2(-8, 7)]), GOLD * Color(1, 1, 1, 0.5 * f))
		draw_rect(Rect2(-13, 12, 26, 4), GOLD.darkened(0.55))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(p, 5.0 * f, GOLD.lightened(0.35))
		i += 1
	var glow := 0.85 + 0.15 * sin(_t * 0.9)
	for n in _names:
		var c := GOLD * Color(1, 1, 1, n[3] * glow)
		var x: float = n[1]
		while x < n[2]:
			var w := 8.0 + fmod(x * 13.7, 14.0)
			draw_line(Vector2(x, n[0]), Vector2(minf(x + w, n[2]), n[0]), c, 2.0)
			x += w + 5.0
