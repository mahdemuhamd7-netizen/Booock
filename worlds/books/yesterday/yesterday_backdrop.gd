class_name YesterdayBackdrop
extends Node2D
## One still layer of the town of yesterday: the sun half gone under the hills (the book's own sign), and
## the low clay town, its domes and wind towers, standing dark against it. Some windows show a pale shape, a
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
	var sk := Sketch.new()
	_town(rng, sk)
	sk.flush(self)

## low houses of clay: flat roofs with a parapet, a dome here and there, towers that catch the wind, and a
## lattice of wood leaning out over the street
func _town(rng: RandomNumberGenerator, sk: Sketch) -> void:
	var clay := tint.lightened(0.05)
	var x := -300.0
	while x < length:
		var w := rng.randf_range(130.0, 250.0)
		var h := rng.randf_range(0.28, 0.66) * tallest
		var top := base - h
		var kind := rng.randf()
		if kind < 0.4:
			var r := w * rng.randf_range(0.24, 0.36)
			_dome(sk, Vector2(x + w * rng.randf_range(0.4, 0.6), top), r)
		elif kind < 0.75:
			_wind_tower(sk, Vector2(x + w * rng.randf_range(0.15, 0.65), top), rng.randf_range(70.0, 150.0))
		sk.rect(Rect2(x, top, w, h + 400.0), clay)
		sk.poly(PackedVector2Array([Vector2(x + w - 26, top), Vector2(x + w, top), Vector2(x + w, base + 400), Vector2(x + w - 26, base + 400)]), clay.darkened(0.18))
		sk.rect(Rect2(x - 4, top - 9, w + 8, 9), clay.lightened(0.07))
		var b := x + 14.0
		while b < x + w - 10.0:                    # the ends of the roof beams
			sk.rect(Rect2(b, top + 9, 6, 5), clay.darkened(0.4))
			b += 24.0
		# straw and rain in the clay
		for k in int(w / 30.0):
			var at := Vector2(x + rng.randf_range(8.0, w - 20.0), rng.randf_range(top + 20.0, base))
			sk.rect(Rect2(at, Vector2(rng.randf_range(6.0, 16.0), 1.5)), clay.darkened(0.2))
		if h > 110.0 and rng.randf() < 0.6:
			_lattice(sk, Rect2(x + w * 0.5 - 34, top + 26, 68, 58), clay, rng.randf() < 0.55)
		var wx := x + 22.0
		while wx < x + w - 26.0:
			var lit := rng.randf()
			var c := Vector2(wx, base - 74.0)
			if lit < 0.24:
				_arch(sk, c, 9.0, 22.0, Color(0.98, 0.66, 0.38, 0.6))
			else:
				_arch(sk, c, 9.0, 22.0, clay.darkened(0.45))
				if lit < 0.3:
					# a pale shape at a window: someone who stood there, yesterday
					sk.poly(_disc(c + Vector2(0, 2), 3.5), Color(TRACE, 0.4))
					sk.rect(Rect2(c + Vector2(-3, 6), Vector2(6, 15)), Color(TRACE, 0.35))
			wx += rng.randf_range(40.0, 62.0)
		# the long evening shadow each house throws down the street
		sk.poly(PackedVector2Array([Vector2(x + w, base), Vector2(x + w + h * 0.5, base + 40), Vector2(x + h * 0.5, base + 40), Vector2(x, base)]), Color(0, 0, 0, 0.18))
		x += w + rng.randf_range(-20.0, 60.0)

func _dome(sk: Sketch, at: Vector2, r: float) -> void:
	var col := tint.lightened(0.1)
	sk.rect(Rect2(at.x - r * 0.95, at.y - 22, r * 1.9, 24), col.darkened(0.2))
	var p := PackedVector2Array([at + Vector2(r, -20), at + Vector2(-r, -20)])
	for k in 15:            # drawn to a soft point
		var a := PI + k * PI / 14.0
		p.append(at + Vector2(cos(a) * r, -20 + sin(a) * r * (0.95 + 0.25 * pow(absf(sin(a)), 6.0))))
	sk.poly(p, col)
	sk.line(at + Vector2(0, -20 - r * 1.2), at + Vector2(0, -44 - r * 1.2), col.darkened(0.2), 3.0)
	sk.poly(_disc(at + Vector2(0, -34 - r * 1.2), 4.5), col.lightened(0.1))
	for side: float in [0.45, 0.72]:
		sk.line(at + Vector2(r * side, -22), at + Vector2(r * side * 0.7, -20 - r * 0.8), col.darkened(0.16), 2.0)

func _wind_tower(sk: Sketch, at: Vector2, tall: float) -> void:
	var col := tint.lightened(0.03)
	var r := Rect2(at.x, at.y - tall, 46, tall + 4)
	sk.rect(r, col)
	sk.rect(Rect2(r.end.x - 12, r.position.y, 12, r.size.y), col.darkened(0.2))
	sk.rect(Rect2(r.position + Vector2(-5, -7), Vector2(56, 8)), col.lightened(0.09))
	for k in 4:
		sk.rect(Rect2(r.position + Vector2(6 + k * 10, 8), Vector2(5, minf(46.0, tall * 0.5))), col.darkened(0.55))
	for side: float in [-9.0, 46.0]:            # the poles left in its sides
		sk.rect(Rect2(r.position + Vector2(side, 62), Vector2(9, 3)), col.darkened(0.3))

func _lattice(sk: Sketch, r: Rect2, clay: Color, lit: bool) -> void:
	var wood := clay.darkened(0.32)
	sk.poly(PackedVector2Array([Vector2(r.position.x, r.end.y), r.end, Vector2(r.end.x - 12, r.end.y + 12), Vector2(r.position.x + 12, r.end.y + 12)]), wood.darkened(0.25))
	sk.rect(r, wood)
	sk.rect(Rect2(r.position + Vector2(-5, -6), Vector2(r.size.x + 10, 7)), wood.lightened(0.12))
	for k in 3:
		var w := Rect2(r.position + Vector2(5 + k * 21, 8), Vector2(16, r.size.y - 16))
		sk.rect(w, Color(0.98, 0.62, 0.34, 0.6) if lit else wood.darkened(0.5))
		for i in 5:
			sk.line(w.position + Vector2(0, i * 8.5), w.position + Vector2(16, i * 8.5 + 8), wood, 1.5)
			sk.line(w.position + Vector2(16, i * 8.5), w.position + Vector2(0, i * 8.5 + 8), wood, 1.5)

static func _arch(sk: Sketch, c: Vector2, r: float, down: float, col: Color) -> void:
	var p := PackedVector2Array([c + Vector2(r, down), c + Vector2(-r, down)])
	for k in 9:
		p.append(c + Vector2.from_angle(PI + k * PI / 8.0) * r)
	sk.poly(p, col)

static func _disc(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 10:
		p.append(c + Vector2.from_angle(k * TAU / 10.0) * r)
	return p

## the nearest layer: clay jars left standing, a stretch of low broken wall, all below the walking line
func _front(rng: RandomNumberGenerator) -> void:
	const INK := Color(0.04, 0.025, 0.03)
	var x := 200.0
	while x < length:
		if rng.randf() < 0.55:
			for k in rng.randi_range(2, 3):
				var s := rng.randf_range(0.8, 1.25)
				var c := Vector2(x + k * 62.0, 772.0 - 46.0 * s)
				var p := PackedVector2Array()
				for v: Vector2 in [Vector2(-9, -46), Vector2(9, -46), Vector2(8, -34), Vector2(24, -14), Vector2(26, 6), Vector2(12, 46), Vector2(-12, 46), Vector2(-26, 6), Vector2(-24, -14), Vector2(-8, -34)]:
					p.append(c + v * s)
				draw_colored_polygon(p, INK)
				draw_rect(Rect2(x - 44, 770, 218, 300), INK)
				draw_rect(Rect2(c + Vector2(-13, -50) * s, Vector2(26, 6) * s), INK)
		else:
			var p := PackedVector2Array([Vector2(x, 1070)])
			for k in 8:
				p.append(Vector2(x + k * 34.0, 706.0 + rng.randf_range(-16.0, 26.0) + absf(k - 3.5) * 12.0))
			p.append(Vector2(x + 238, 1070))
			draw_colored_polygon(p, INK)
		x += rng.randf_range(700.0, 1200.0)
