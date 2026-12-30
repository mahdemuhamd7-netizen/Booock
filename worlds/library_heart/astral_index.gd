class_name AstralIndex
extends Node2D
## The Astral Index: three golden rings turning slowly, each its own way, around an open book that
## floats high over the stone index (the story's index stays; this rides above it, out of the way).
## Few effects, by the design: 12 pages and 30 specks at most. The glow is a shader, the rest redraws
## only while it is on screen.

const GOLD := Color(0.95, 0.72, 0.42)
const PAGES := 12
const SPECKS := 30

var light: PointLight2D   # the hall's index light, breathing with the book
var _t := 0.0
var _pages: Array = []    # [radius, angle, speed, height, tilt]
var _specks: Array = []   # [x, y0, speed, phase]

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	for i in PAGES:
		_pages.append([rng.randf_range(170, 235), rng.randf() * TAU, rng.randf_range(0.05, 0.11) * (1 if i % 2 == 0 else -1),
			rng.randf_range(-40, 40), rng.randf_range(-0.6, 0.6)])
	for i in SPECKS:
		_specks.append([rng.randf_range(-150, 150), rng.randf_range(-120, 480), rng.randf_range(6, 16), rng.randf() * TAU])
	var glow := Sprite2D.new()
	glow.name = "Glow"
	var tex := GradientTexture2D.new()
	tex.width = 64
	tex.height = 64
	glow.texture = tex
	glow.scale = Vector2(9.0, 9.0)   # 576 px across
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/astral_glow.gdshader")
	glow.material = m
	glow.show_behind_parent = true
	add_child(glow)
	Sound.attach_loop(&"index", self, -6.0)

func _process(delta: float) -> void:
	_t += delta
	if light:
		light.energy = 1.45 + 0.18 * sin(_t * 0.7) + 0.05 * sin(_t * 2.3)
	if OnScreen.near(self, 500.0):
		queue_redraw()

## One ring: its centre, size, how flat it looks (turning toward us), and its slant.
func _ring_points(r: float, flat: float, slant: float, from: float, to: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n + 1:
		var u := lerpf(from, to, k / float(n))
		pts.append(Vector2(cos(u) * r, sin(u) * r * flat).rotated(slant))
	return pts

func _rings() -> Array:
	# outer: nearly level, rocking; middle: standing up, spinning about the upright; inner: turning flat the other way
	return [
		[140.0, 0.3 + 0.08 * sin(_t * 0.21), deg_to_rad(12.0) + 0.22 * sin(_t * 0.13), _t * 0.35],
		[108.0, cos(_t * 0.25), PI * 0.5 + 0.25 * sin(_t * 0.11), -_t * 0.5],
		[78.0, 0.45, -_t * 0.18, _t * 0.8],
	]

func _draw_half(ring: Array, back: bool) -> void:
	var r: float = ring[0]
	var flat: float = ring[1]
	var slant: float = ring[2]
	# the half that leans away from us is behind the book; which half that is flips with the turn
	var away_first := flat >= 0.0
	var from := PI if back == away_first else 0.0
	var pts := _ring_points(r, flat, slant, from, from + PI, 28)
	var a := 0.45 if back else 1.0
	draw_polyline(pts, GOLD.darkened(0.45) * Color(1, 1, 1, a), 6.0)
	draw_polyline(pts, GOLD * Color(1, 1, 1, a), 2.5)
	# marks round the ring, like the hours of an old dial
	for k in 7:
		var u := from + PI * (k + 0.5) / 7.0
		var p := Vector2(cos(u) * r, sin(u) * r * flat).rotated(slant)
		var q := Vector2(cos(u) * (r + 9.0), sin(u) * (r + 9.0) * flat).rotated(slant)
		draw_line(p, q, GOLD.lightened(0.1) * Color(1, 1, 1, a * 0.8), 2.0)
	# a bead of light running along the ring
	var bu := fposmod(ring[3], TAU)
	var on_this_half := fposmod(bu - from, TAU) < PI
	if on_this_half:
		var b := Vector2(cos(bu) * r, sin(bu) * r * flat).rotated(slant)
		draw_circle(b, 9.0, GOLD * Color(1, 1, 1, 0.18 * a))
		draw_circle(b, 3.5, Color(1.0, 0.95, 0.8, a))

func _draw() -> void:
	var bob := sin(_t * 0.8) * 6.0
	var rings := _rings()
	for ring in rings:
		_draw_half(ring, true)
	_draw_book(Vector2(0, bob))
	for ring in rings:
		_draw_half(ring, false)
	# pages drifting round the index
	for p in _pages:
		var ang: float = p[1] + _t * p[2]
		var pos := Vector2(cos(ang) * p[0], sin(ang) * p[0] * 0.28 + p[3] + sin(_t * 0.6 + ang) * 10.0)
		var front := sin(ang) > 0.0
		var tilt: float = p[4] + sin(_t * 0.9 + ang * 2.0) * 0.4
		var w := 13.0 * (0.6 + 0.4 * absf(cos(_t * 1.3 + ang)))   # pages turning over in the air
		var c := Color(0.92, 0.88, 0.78, 0.8 if front else 0.4)
		var d := Vector2(cos(tilt), sin(tilt))
		var e := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([pos - d * w * 0.5 - e * 8.0, pos + d * w * 0.5 - e * 8.0,
			pos + d * w * 0.5 + e * 8.0, pos - d * w * 0.5 + e * 8.0]), c)
	# specks of dust lit by the book, rising slowly through its light
	var specks := PackedVector2Array()
	var cols := PackedColorArray()
	for s in _specks:
		var y: float = s[1] - fposmod(_t * s[2], 600.0)
		if y < -140.0:
			y += 600.0
		var tw := 0.5 + 0.5 * sin(_t * 2.0 + s[3])
		var fade := clampf(1.0 - absf(y - 60.0) / 300.0, 0.0, 1.0)
		specks.append(Vector2(s[0] + sin(_t * 0.4 + s[3]) * 12.0, y))
		cols.append(GOLD.lightened(0.4) * Color(1, 1, 1, tw * fade * 0.8))
	Painted.dots(self, specks, [1.6], cols)

## The open book at the heart of the rings, its writing glowing, one leaf slowly turning now and then.
func _draw_book(c: Vector2) -> void:
	var tilt := sin(_t * 0.5) * 0.05
	draw_set_transform(c, tilt, Vector2.ONE)
	draw_circle(Vector2.ZERO, 46.0, GOLD * Color(1, 1, 1, 0.12))
	# covers
	Painted.cut(self, PackedVector2Array([Vector2(-48, 4), Vector2(0, 10), Vector2(48, 4), Vector2(46, -24), Vector2(0, -18), Vector2(-46, -24)]), Color(0.32, 0.12, 0.08))
	# pages, a little cupped
	var left := PackedVector2Array([Vector2(-43, 0), Vector2(0, 6), Vector2(0, -20), Vector2(-20, -27), Vector2(-42, -25)])
	var right := PackedVector2Array([Vector2(43, 0), Vector2(0, 6), Vector2(0, -20), Vector2(20, -27), Vector2(42, -25)])
	Painted.cut(self, left, Color(0.95, 0.9, 0.78))
	Painted.cut(self, right, Color(0.9, 0.85, 0.73))
	draw_line(Vector2(0, 6), Vector2(0, -20), Color(0.55, 0.45, 0.32), 1.5)
	var glow := 0.6 + 0.4 * sin(_t * 1.1)
	for k in 5:
		var y := -19.0 + k * 4.0
		draw_line(Vector2(-37, y - 1.0), Vector2(-6, y + 1.5), GOLD.darkened(0.2) * Color(1, 1, 1, glow), 1.4)
		draw_line(Vector2(6, y + 1.5), Vector2(37, y - 1.0), GOLD.darkened(0.2) * Color(1, 1, 1, glow), 1.4)
	# every 9 seconds one leaf lifts from the right and settles on the left
	var turn := fposmod(_t, 9.0) / 2.2
	if turn < 1.0:
		var e := ease(turn, -1.8)
		var x := cos(e * PI) * 40.0
		var lift := sin(e * PI) * 22.0
		draw_colored_polygon(PackedVector2Array([Vector2(0, 6), Vector2(0, -20), Vector2(x * 0.5, -24 - lift), Vector2(x, -22 - lift * 0.6), Vector2(x, 1 - lift * 0.5)]),
			Color(0.97, 0.93, 0.82, 0.95))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
