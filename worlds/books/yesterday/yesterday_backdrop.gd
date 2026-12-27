class_name YesterdayBackdrop
extends Node2D
## One still layer of the town of yesterday: the sun half gone under the hills (the book's own sign), and
## roofs with their chimneys and lit windows standing dark against it. Some windows show a pale shape, a
## memory of someone who stood there. Drawn once; Parallax2D parents move the layers.

@export var tint := Color(0.16, 0.1, 0.11)
@export var base := 640.0
@export var tallest := 320.0
@export var length := 6000.0
@export var seed := 5
@export var sky := false
@export var front := false

const SUN := Color(1.0, 0.62, 0.36)
const TRACE := Yesterday.TRACE

func _draw() -> void:
	if sky:
		var r := Rect2(-600, -500, length + 1200, 1600)
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, 560), Vector2(r.position.x, 560)]),
			PackedColorArray([Color(0.1, 0.06, 0.13), Color(0.1, 0.06, 0.13), Color(0.62, 0.3, 0.22), Color(0.62, 0.3, 0.22)]))
		draw_rect(Rect2(r.position.x, 560, r.size.x, 600), Color(0.3, 0.14, 0.13))
		# the setting sun, a band of cloud across it, the hills it sinks behind
		var c := Vector2(900, 540)
		SoftGlow.paint(self, c, 520.0, Color(SUN, 0.3))
		draw_circle(c, 92.0, SUN, true, -1.0, true)
		draw_rect(Rect2(c.x - 220, c.y - 30, 440, 9), Color(0.55, 0.26, 0.22, 0.75))
		draw_rect(Rect2(c.x - 160, c.y - 6, 300, 6), Color(0.55, 0.26, 0.22, 0.6))
		var hills := PackedVector2Array([Vector2(r.position.x, 600)])
		var x := r.position.x
		while x < r.end.x:
			hills.append(Vector2(x, 560 + sin(x * 0.004) * 22.0 + sin(x * 0.011) * 9.0))
			x += 40.0
		hills.append(Vector2(r.end.x, 600))
		hills.append(Vector2(r.end.x, 1100))
		hills.append(Vector2(r.position.x, 1100))
		draw_colored_polygon(hills, Color(0.22, 0.11, 0.12))
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	if front:
		_front(rng)
		return
	var art := RandomNumberGenerator.new()      # the finer build, kept apart so the skyline stays as it was
	art.seed = seed + 7919
	var sk := Sketch.new()
	var smoke := []
	var x := -300.0
	while x < length:
		var w := rng.randf_range(110.0, 200.0)
		var h := rng.randf_range(0.4, 1.0) * tallest
		var top := base - h
		Textures.rect(self, Rect2(x, top, w, h + 400.0), tint, 0.3, sk)
		Facade.wall(sk, Rect2(x, top, w, h), base, tint, art)
		# a pitched roof, or a flat one with a parapet; a chimney on most
		if rng.randf() < 0.7:
			Facade.roof(sk, x - 10, x + w + 10, top, top - w * 0.45, tint.darkened(0.15))
		else:
			Textures.rect(self, Rect2(x - 6, top - 10, w + 12, 12), tint.lightened(0.05), 0.6, sk)
		if rng.randf() < 0.75:
			var cx := x + rng.randf_range(0.2, 0.7) * w
			var ctop := top - w * 0.3 - rng.randf_range(10.0, 40.0)
			Textures.rect(self, Rect2(cx, ctop, 16, top - ctop + 10), tint.darkened(0.1), 0.6, sk)
			smoke.append(Vector2(cx, ctop))
		for wy in range(int(top + 30), int(base), 50):
			for wx in range(int(x + 18), int(x + w - 18), 34):
				var lit := rng.randf()
				if lit < 0.2:
					Facade.window(sk, Rect2(wx, wy, 12, 18), Color(0.98, 0.66, 0.38, 0.55), tint, true)
				elif lit < 0.24:
					# a pale shape at a window: someone who stood there, yesterday
					sk.rect(Rect2(wx, wy, 12, 18), Color(0.14, 0.1, 0.12))
					sk.poly(_disc(Vector2(wx + 6, wy + 6), 3.0), Color(TRACE, 0.4))
					sk.rect(Rect2(wx + 3, wy + 9, 6, 9), Color(TRACE, 0.35))
				elif art.randf() < 0.3:
					Facade.window(sk, Rect2(wx, wy, 12, 18), tint.darkened(0.4), tint, false)
		# the long evening shadow each house throws down the street
		sk.poly(PackedVector2Array([Vector2(x + w, base), Vector2(x + w + h * 0.5, base + 40), Vector2(x + h * 0.5, base + 40), Vector2(x, base)]), Color(0, 0, 0, 0.18))
		x += w + rng.randf_range(6.0, 50.0)
	sk.flush(self)
	for c in smoke:
		for s in 4:
			draw_circle(Vector2(c.x + 8 + s * 9 + sin(s) * 4, c.y - 12 - s * 16), 7.0 + s * 3.0, Color(0.5, 0.36, 0.38, 0.12 - s * 0.025))

static func _disc(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 10:
		p.append(c + Vector2.from_angle(k * TAU / 10.0) * r)
	return p

## the nearest layer: garden railings, a gate left open, a lamp post, all below the walking line
func _front(rng: RandomNumberGenerator) -> void:
	const INK := Color(0.04, 0.025, 0.03)
	var x := 200.0
	while x < length:
		match rng.randi() % 3:
			0:
				var w := rng.randf_range(150.0, 240.0)
				draw_rect(Rect2(x, 656, w, 5), INK)
				var k := 0.0
				while k <= w:
					draw_rect(Rect2(x + k, 656, 4, 110), INK)
					draw_colored_polygon(PackedVector2Array([Vector2(x + k - 3, 658), Vector2(x + k + 7, 658), Vector2(x + k + 2, 646)]), INK)
					k += 20.0
			1:
				draw_rect(Rect2(x, 640, 10, 140), INK)
				draw_rect(Rect2(x - 12, 630, 34, 12), INK)
				draw_circle(Vector2(x + 5, 622), 10.0, INK)
			_:
				# a garden gate standing open, as somebody left it
				draw_rect(Rect2(x, 646, 8, 130), INK)
				draw_colored_polygon(PackedVector2Array([Vector2(x + 8, 652), Vector2(x + 60, 670), Vector2(x + 60, 760), Vector2(x + 8, 760)]), INK)
		x += rng.randf_range(700.0, 1200.0)
