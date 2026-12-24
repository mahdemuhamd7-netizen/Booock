class_name FrozenWater
extends Node2D
## The fountain's water, stopped on its way down: arcs that never reach the basin and drops hanging in the
## air. Nothing falls; the drops only catch the cold light now and then.

const WATER := Color(0.62, 0.78, 0.92)
var _drops: Array = []   # [position, size, phase]
var _t := 0.0

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for side in [-1.0, 1.0]:
		for k in 14:
			var u := rng.randf_range(0.35, 0.95)
			_drops.append([_arc(side, u) + Vector2(rng.randf_range(-5, 5), rng.randf_range(-4, 4)), rng.randf_range(1.2, 2.6), rng.randf() * TAU])
	for k in 10:
		_drops.append([Vector2(rng.randf_range(-6, 6), rng.randf_range(-118, -96)), rng.randf_range(1.2, 2.2), rng.randf() * TAU])

## a point u (0..1) along the water's path from the bowl down towards the basin
func _arc(side: float, u: float) -> Vector2:
	return Vector2(side * (24.0 + u * 70.0), -82.0 - 30.0 * u + 95.0 * u * u)

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	for side in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for k in 15:
			pts.append(_arc(side, k / 14.0 * 0.72))
		draw_polyline(pts, Color(WATER, 0.35), 5.0)
		draw_polyline(pts, Color(WATER, 0.7), 1.5)
	# the jet out of the top bowl, stopped at its height
	draw_line(Vector2(0, -82), Vector2(0, -122), Color(WATER, 0.4), 4.0)
	for d in _drops:
		var a := 0.45 + 0.55 * maxf(0.0, sin(_t * 1.3 + float(d[2])))
		draw_circle(d[0], d[1], Color(WATER, a))
