class_name Ink
## The look every menu shares: ink, paper and old gold, and the brush stroke that marks a choice.

const NIGHT := Color(0.03, 0.028, 0.025)
const INK := Color(0.13, 0.11, 0.26)
const PAPER := Color(0.95, 0.91, 0.82)
const GOLD := Color(0.97, 0.76, 0.44)
const LETTERS := Fx.LETTERS

static func bold() -> Font:
	return load("res://resources/fonts/Amiri-Bold.ttf")

static func regular() -> Font:
	return load("res://resources/fonts/Amiri-Regular.ttf")

## A stroke of the brush across `r`, laid down from the right as `t` goes 0 to 1, with split hairs at its end.
static func stroke(on: CanvasItem, r: Rect2, t: float, colour: Color, edge: Color, seed := 1) -> void:
	if t <= 0.01:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var hairs := 9
	for k in hairs:
		var y := r.position.y + r.size.y * (k + 0.5) / hairs
		var from := r.end.x - rng.randf_range(0.0, 14.0) - absf(k - 4.0) * 2.0
		var to := lerpf(r.end.x, r.position.x + rng.randf_range(0.0, 0.16) * r.size.x, t)
		if to < from:
			var pts := PackedVector2Array()
			for i in 7:
				pts.append(Vector2(lerpf(from, to, i / 6.0), y + sin(i * 0.9 + k * 0.4) * 1.4))
			on.draw_polyline(pts, colour, r.size.y / hairs + 1.6)
	var line := PackedVector2Array()
	for i in 9:
		line.append(Vector2(lerpf(r.end.x - 6.0, lerpf(r.end.x, r.position.x + 0.1 * r.size.x, t), i / 8.0), r.end.y + 1.0 + sin(i * 0.8) * 1.2))
	on.draw_polyline(line, edge, 2.0, true)

static func diamond(on: CanvasItem, at: Vector2, size: float, colour: Color) -> void:
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size), at + Vector2(size * 0.75, 0), at + Vector2(0, size), at + Vector2(-size * 0.75, 0)]), colour)
