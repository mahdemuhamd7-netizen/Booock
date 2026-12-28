class_name ClockFace
## Draws a clock face: rim, twelve marks, two hands. Shared by the still paintings and the moving clocks.

static func draw_on(on: CanvasItem, c: Vector2, r: float, rim: Color, face: Color, hour: float, minute: float) -> void:
	if r > 20.0:
		Painted.mid(on, Painted.city("face"), c, r * 2.0, Color(1, 1, 1, face.a))
		hands(on, c, r, Color(Painted.INK, face.a), hour, minute)
		return
	on.draw_circle(c, r, rim.darkened(0.45))
	on.draw_circle(c, r * 0.9, face)
	on.draw_arc(c, r * 0.9, 0.0, TAU, maxi(16, int(r)), rim, maxf(1.5, r * 0.06))
	for k in 12:
		var a := k * TAU / 12.0
		var d := Vector2(cos(a), sin(a))
		on.draw_line(c + d * r * 0.8, c + d * r * (0.62 if k % 3 == 0 else 0.7), rim, maxf(1.0, r * (0.06 if k % 3 == 0 else 0.03)))
	hands(on, c, r, rim.lightened(0.25), hour, minute)

static func hands(on: CanvasItem, c: Vector2, r: float, col: Color, hour: float, minute: float) -> void:
	var am := minute / 60.0 * TAU - PI * 0.5
	var ah := (fmod(hour, 12.0) + minute / 60.0) / 12.0 * TAU - PI * 0.5
	on.draw_line(c, c + Vector2(cos(ah), sin(ah)) * r * 0.45, col, maxf(2.0, r * 0.09))
	on.draw_line(c, c + Vector2(cos(am), sin(am)) * r * 0.72, col, maxf(1.5, r * 0.05))
	on.draw_circle(c, maxf(2.0, r * 0.08), col)
