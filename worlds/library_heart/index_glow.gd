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
	if OnScreen.near(self, 1000.0):
		queue_redraw()

func _draw() -> void:
	# lanterns over the upper galleries of the hall
	var i := 0
	for l in [1, 2]:
		for x in [LibraryHeart.HALL_X0 + 300.0, LibraryHeart.HALL_X1 - 300.0]:
			var p := Vector2(x, LibraryHeart.LEVELS[l] - 200.0)
			var f := 1.0 + 0.08 * sin(_t * 8.0 + i * 2.1) + 0.05 * sin(_t * 21.0 + i)
			draw_line(Vector2(p.x, p.y - 300.0), p - Vector2(0, 14), Color(0.08, 0.07, 0.06), 2.0)
			for k in 3:
				draw_circle(p, (40.0 + k * 50.0) * f, GOLD * Color(1, 1, 1, 0.07 - k * 0.018))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -14), p + Vector2(10, -14), p + Vector2(13, 12), p + Vector2(-13, 12)]), Color(0.1, 0.08, 0.06))
			draw_circle(p, 6.0 * f, GOLD.lightened(0.35))
			i += 1
	var glow := 0.85 + 0.15 * sin(_t * 0.9)
	for n in _names:
		var c := GOLD * Color(1, 1, 1, n[3] * glow)
		var x: float = n[1]
		while x < n[2]:
			var w := 8.0 + fmod(x * 13.7, 14.0)
			draw_line(Vector2(x, n[0]), Vector2(minf(x + w, n[2]), n[0]), c, 2.0)
			x += w + 5.0
