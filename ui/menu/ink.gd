class_name Ink
## The look every menu shares: ink, paper and old gold, and the brush stroke that marks a choice.

const NIGHT := Color(0.03, 0.028, 0.025)
const INK := Color(0.13, 0.11, 0.26)
const PAPER := Color(0.95, 0.91, 0.82)
const GOLD := Color(0.97, 0.76, 0.44)
const LETTERS := Fx.LETTERS

static func bold() -> Font:
	return load("res://resources/fonts/text_bold.tres")

static func regular() -> Font:
	return load("res://resources/fonts/text.tres")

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

## The frame every panel shares: a shadow under it, night ink with a faint paper grain, a fine line of old
## gold and a fainter one inside it, a curl of the pen at each corner and a small mark at the top's middle.
static func frame(on: CanvasItem, r: Rect2, alpha := 1.0, t := 0.0) -> void:
	on.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	on.draw_rect(r.grow(6.0), Color(0, 0, 0, 0.28 * alpha))
	on.draw_rect(r.grow(2.0), Color(0, 0, 0, 0.35 * alpha))
	on.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([Color(0.06, 0.05, 0.055, 0.95 * alpha), Color(0.06, 0.05, 0.055, 0.95 * alpha), Color(0.02, 0.018, 0.02, 0.95 * alpha), Color(0.02, 0.018, 0.02, 0.95 * alpha)]))
	Textures.paint(on, r, Textures.paper(), 0.05 * alpha)
	var gold := Color(GOLD, 0.8 * alpha)
	var faint := Color(GOLD, 0.25 * alpha)
	on.draw_rect(r.grow(-7.0), gold, false, 1.4)
	on.draw_rect(r.grow(-12.0), faint, false, 1.0)
	for k in 4:
		var sx := 1.0 if k % 2 == 0 else -1.0
		var sy := 1.0 if k < 2 else -1.0
		var c := Vector2(r.position.x if sx > 0 else r.end.x, r.position.y if sy > 0 else r.end.y) + Vector2(sx, sy) * 7.0
		diamond(on, c, 7.0, gold)
		# the pen's curl along each side from the corner
		var pts := PackedVector2Array()
		for i in 9:
			var u := i / 8.0
			pts.append(c + Vector2(sx * (10.0 + u * 34.0), sy * (5.0 + sin(u * PI) * 5.0)))
		on.draw_polyline(pts, faint, 1.2, true)
		var pts2 := PackedVector2Array()
		for i in 9:
			var u := i / 8.0
			pts2.append(c + Vector2(sx * (5.0 + sin(u * PI) * 5.0), sy * (10.0 + u * 24.0)))
		on.draw_polyline(pts2, faint, 1.2, true)
	# a small mark at the top's middle: a diamond between two short strokes, breathing a little
	var top := Vector2(r.get_center().x, r.position.y + 7.0)
	var glow := 0.75 + 0.25 * sin(t * 2.0)
	on.draw_line(top + Vector2(-46, 0), top + Vector2(-12, 0), Color(GOLD, 0.6 * alpha), 1.5, true)
	on.draw_line(top + Vector2(12, 0), top + Vector2(46, 0), Color(GOLD, 0.6 * alpha), 1.5, true)
	diamond(on, top, 6.0, Color(GOLD, glow * alpha))
