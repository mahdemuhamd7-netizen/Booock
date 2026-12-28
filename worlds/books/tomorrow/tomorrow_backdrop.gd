class_name TomorrowBackdrop
extends YesterdayBackdrop
## The town of tomorrow at first light: a town still being built. Slender towers stand in their
## scaffolds, and above the finished storeys the ones to come are only drawn, in lines of light. The sky is the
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

func _town(rng: RandomNumberGenerator, sk: Sketch) -> void:
	var line := Color(MORNING.lerp(Color(0.75, 0.82, 1.0), 0.45), 0.5)
	var x := -300.0
	while x < length:
		var w := rng.randf_range(76.0, 130.0)
		var h := rng.randf_range(0.45, 0.95) * tallest
		var top := base - h
		var floors := int(h / 44.0)
		sk.rect(Rect2(x, top, w, h + 400.0), tint)
		sk.rect(Rect2(x + w * 0.72, top, w * 0.28, h + 400.0), tint.darkened(0.14))
		for k in floors:                              # wide bands of glass, storey over storey
			var y := top + 14.0 + k * 44.0
			sk.rect(Rect2(x + 9, y, w - 18, 20), tint.darkened(0.3))
			sk.rect(Rect2(x - 3, y + 26, w + 6, 4), tint.lightened(0.1))
			if rng.randf() < 0.3:
				var a := rng.randf_range(0.0, 0.5)
				sk.rect(Rect2(x + 9 + a * (w - 18), y, (w - 18) * 0.35, 20), Color(MORNING, 0.55))
			sk.line(Vector2(x + w * 0.5, y), Vector2(x + w * 0.5, y + 20), tint, 2.0)
		# the storeys to come: only their lines
		var more := rng.randi_range(1, 4)
		for k in more:
			var y := top - (k + 1) * 44.0
			sk.frame(Rect2(x + 3, y, w - 6, 44), Color(line, line.a * (1.0 - k * 0.2)), 1.5)
			sk.line(Vector2(x + 3, y + 44), Vector2(x + w - 3, y), Color(line, 0.16), 1.0)
		if rng.randf() < 0.6:
			_scaffold(sk, x + w, top - 24.0, tint.lightened(0.14))
		if rng.randf() < 0.4:
			_crane(sk, Vector2(x + w * 0.3, top), rng.randf_range(90.0, 160.0), 1.0 if rng.randf() < 0.5 else -1.0)
		var gap := rng.randf_range(30.0, 120.0)
		if gap > 70.0:                                  # a walk hung between two towers
			var y := base - 90.0
			sk.rect(Rect2(x + w, y, gap, 8), tint.lightened(0.05))
			sk.line(Vector2(x + w, y - 40), Vector2(x + w + gap * 0.5, y), tint.lightened(0.08), 2.0)
			sk.line(Vector2(x + w + gap, y - 40), Vector2(x + w + gap * 0.5, y), tint.lightened(0.08), 2.0)
		x += w + gap

func _scaffold(sk: Sketch, x: float, top: float, col: Color) -> void:
	for side: float in [4.0, 30.0]:
		sk.rect(Rect2(x + side, top, 3, base - top), col)
	var y := top + 14.0
	var k := 0
	while y < base:
		sk.rect(Rect2(x, y, 38, 4), col)
		var a := Vector2(x + 5, y + 4)
		var b := Vector2(x + 31, y + 44)
		if k % 2:
			sk.line(Vector2(b.x, a.y), Vector2(a.x, b.y), col.darkened(0.2), 1.5)
		else:
			sk.line(a, b, col.darkened(0.2), 1.5)
		y += 44.0
		k += 1

func _crane(sk: Sketch, foot: Vector2, tall: float, way: float) -> void:
	var col := tint.darkened(0.1)
	var top := foot + Vector2(0, -tall)
	sk.line(foot, top, col, 6.0)
	sk.line(top + Vector2(-44 * way, 4), top + Vector2(150 * way, 0), col, 5.0)
	sk.line(top + Vector2(0, -28), top + Vector2(150 * way, 0), col, 1.5)
	sk.line(top + Vector2(0, -28), top + Vector2(-44 * way, 4), col, 1.5)
	sk.line(top, top + Vector2(0, -28), col, 4.0)
	sk.rect(Rect2(top + Vector2(-44 * way - 9, 0), Vector2(18, 18)), col)
	var hook := top + Vector2(112 * way, 0)
	sk.line(hook, hook + Vector2(0, 52), col, 1.5)
	sk.rect(Rect2(hook + Vector2(-16, 52), Vector2(32, 9)), col.lightened(0.1))

## the nearest layer: posts with a rope from one to the next, and trestles, below the walking line
func _front(rng: RandomNumberGenerator) -> void:
	const INK := Color(0.03, 0.03, 0.06)
	var x := 200.0
	while x < length:
		if rng.randf() < 0.5:
			for k in 4:
				var px := x + k * 84.0
				draw_rect(Rect2(px, 684, 7, 390), INK)
				if k < 3:
					var rope := PackedVector2Array()
					for i in 9:
						rope.append(Vector2(px + 3 + i * 10.5, 692.0 + sin(i * PI / 8.0) * 22.0))
					draw_polyline(rope, INK, 3.0)
		else:
			draw_rect(Rect2(x, 690, 190, 10), INK)
			for side: float in [28.0, 162.0]:
				draw_line(Vector2(x + side, 696), Vector2(x + side - 50, 1070), INK, 8.0)
				draw_line(Vector2(x + side, 696), Vector2(x + side + 50, 1070), INK, 8.0)
		x += rng.randf_range(700.0, 1200.0)
