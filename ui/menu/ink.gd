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

## Three tilted rings round an open book: the library's sign. `spin` turns them, `show` draws them in.
static func emblem(on: CanvasItem, at: Vector2, r: float, spin: float, show := 1.0) -> void:
	if show <= 0.0:
		return
	SoftGlow.paint(on, at, r * 2.3, Color(GOLD, 0.42 * show))
	for front in [false, true]:
		for k in 3:
			var flat: float = [0.34, 0.92, 0.55][k] * (0.75 + 0.25 * sin(spin * [0.5, 0.37, 0.61][k] + k * 2.0))
			var tilt: float = [0.35, -0.5, 1.25][k] + spin * [0.12, -0.09, 0.07][k]
			var rr: float = r * [1.0, 0.86, 1.13][k]
			var pts := PackedVector2Array()
			for i in 25:
				var a := (0.0 if front else PI) + PI * i / 24.0
				if i / 24.0 > show:
					break
				pts.append(at + Vector2(cos(a) * rr, sin(a) * rr * flat).rotated(tilt))
			if pts.size() > 1:
				on.draw_polyline(pts, Color(GOLD, 0.95 if front else 0.42), 3.0 if front else 1.8, true)
		if not front:
			_book(on, at, r * 0.46, show)

static func _book(on: CanvasItem, at: Vector2, w: float, open: float) -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * w * open
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -w * 0.38), at + Vector2(x * 0.5, -w * 0.52), at + Vector2(x, -w * 0.4), at + Vector2(x, w * 0.36), at + Vector2(x * 0.5, w * 0.24), at + Vector2(0, w * 0.4)]) if absf(x) > 1.0 else PackedVector2Array([at, at + Vector2(1, 0), at + Vector2(1, 1)]), PAPER if side > 0.0 else PAPER.darkened(0.1))
		if open > 0.8:
			for k in 4:
				var y := -w * 0.24 + k * w * 0.14
				on.draw_line(at + Vector2(x * 0.18, y), at + Vector2(x * (0.86 - 0.2 * (k % 2)), y - w * 0.05), Color(INK, 0.6), 1.3, true)
	on.draw_line(at + Vector2(0, -w * 0.4), at + Vector2(0, w * 0.42), Color(0.45, 0.25, 0.14), 2.0, true)
