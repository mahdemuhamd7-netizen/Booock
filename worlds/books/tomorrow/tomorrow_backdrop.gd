class_name TomorrowBackdrop
extends YesterdayBackdrop
## The town of tomorrow at first light: the same kind of roofs as the town of yesterday, but the sky is the
## sky before sunrise, deep blue above, warming to gold at the hills, and the sun is coming up on the right,
## the way the book's cover shows it.

const MORNING := Color(1.0, 0.8, 0.52)

func _draw() -> void:
	if not sky:
		super()
		return
	var r := Rect2(-600, -500, length + 1200, 1600)
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, 560), Vector2(r.position.x, 560)]),
		PackedColorArray([Color(0.07, 0.08, 0.17), Color(0.07, 0.08, 0.17), Color(0.86, 0.6, 0.48), Color(0.86, 0.6, 0.48)]))
	draw_rect(Rect2(r.position.x, 560, r.size.x, 600), Color(0.34, 0.26, 0.34))
	# the last stars, fading toward the light
	for k in 40:
		var p := Vector2(fmod(k * 263.0, r.size.x) + r.position.x, -400.0 + fmod(k * 97.0, 500.0))
		draw_circle(p, 1.2, Color(1, 1, 1, 0.5 * (1.0 - (p.y + 400.0) / 600.0)))
	# the sun coming up behind the hills, and the light running ahead of it
	var c := Vector2(2400, 590)
	SoftGlow.paint(self, c, 700.0, Color(MORNING, 0.28))
	draw_circle(c, 96.0, MORNING, true, -1.0, true)
	for k in 9:
		var a := -PI + k * PI / 8.0
		draw_line(c + Vector2.from_angle(a) * 120.0, c + Vector2.from_angle(a) * 190.0, Color(MORNING, 0.25), 3.0)
	var hills := PackedVector2Array([Vector2(r.position.x, 600)])
	var x := r.position.x
	while x < r.end.x:
		hills.append(Vector2(x, 562 + sin(x * 0.004 + 1.3) * 22.0 + sin(x * 0.012) * 9.0))
		x += 40.0
	hills.append(Vector2(r.end.x, 600))
	hills.append(Vector2(r.end.x, 1100))
	hills.append(Vector2(r.position.x, 1100))
	draw_colored_polygon(hills, Color(0.2, 0.17, 0.27))
