class_name Textures
extends RefCounted
## Surface textures made once, in code, so every stone wall, plank and page has grain instead of a flat
## fill. Each is a seamless tile of light and dark specks with alpha, laid over the flat colour already
## drawn, so the colours and the style stay exactly as they were; only the surface gains detail.
## Laid at world coordinates (see paint), so neighbouring shapes meet without seams. The tiles are made
## by tools/draw_art.py (stone and wood, at twice their size) and tools/make_textures.py (paper).

static var _cache := {}

static func stone() -> Texture2D:
	return _load("stone")

static func wood() -> Texture2D:
	return _load("wood")

static func paper() -> Texture2D:
	return _load("paper")

## Lays texture `t` over rect `r` of canvas `c`, anchored to the world so it never shows a seam.
## The canvas must repeat its textures (texture_repeat = enabled).
static func paint(c: CanvasItem, r: Rect2, t: Texture2D, strength := 1.0) -> void:
	var k := t.get_width() / 256.0
	c.draw_texture_rect_region(t, r, Rect2(r.position * k, r.size * k), Color(1, 1, 1, strength))

## draw_rect, and the grain and wear over it when it is a solid surface big enough to show them.
## With a Sketch, the shapes and grain go into it instead, to be drawn together by its flush().
static func rect(c: CanvasItem, r: Rect2, col: Color, strength := 0.6, sk: Sketch = null) -> void:
	var solid := col.a > 0.95 and absf(r.size.x * r.size.y) > 2400.0 and minf(absf(r.size.x), absf(r.size.y)) > 10.0
	if sk == null:
		if not solid or maxf(absf(r.size.x), absf(r.size.y)) < 200.0:
			Painted.slab(c, r, col)
			return
		sk = Sketch.direct(c)
	sk.rect(r, col)
	if solid:
		sk.grain(r.abs(), for_colour(col), strength)
		wear(sk, r.abs(), col)
	if sk._to:
		sk.pour()

## what makes a block read as a made thing and not a flat shape: its top lip catching the light with a
## shadow under it, darker sides, a few chips knocked out of the edge and, on big faces, a crack running
## down. Placed by the block's own position, so it is the same every time it is drawn.
static func wear(sk: Sketch, r: Rect2, col: Color) -> void:
	var lip := minf(2.0, r.size.y * 0.15)
	sk.rect(Rect2(r.position, Vector2(r.size.x, lip)), col.lightened(0.16))
	sk.rect(Rect2(r.position + Vector2(0, lip), Vector2(r.size.x, minf(4.0, r.size.y * 0.2))), Color(0, 0, 0, 0.16))
	sk.rect(Rect2(r.position + Vector2(0, lip), Vector2(1.5, r.size.y - lip)), col.lightened(0.07))
	sk.rect(Rect2(r.end.x - 2.0, r.position.y + lip, 2.0, r.size.y - lip), Color(0, 0, 0, 0.22))
	if r.size.x < 30.0 or r.size.y < 12.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(r.position.round()))
	var dent := col.darkened(0.45)
	var x := r.position.x + rng.randf_range(20.0, 90.0)
	while x < r.end.x - 16.0:
		var w := rng.randf_range(5.0, 13.0)
		var d := rng.randf_range(2.0, minf(6.0, r.size.y * 0.3))
		sk.poly(PackedVector2Array([Vector2(x, r.position.y), Vector2(x + w, r.position.y),
			Vector2(x + w * 0.7, r.position.y + d), Vector2(x + w * 0.2, r.position.y + d * 0.7)]), dent)
		x += rng.randf_range(70.0, 190.0)
	if r.size.y < 60.0 or r.size.x < 120.0:
		return
	var cx := r.position.x + rng.randf_range(30.0, 260.0)
	while cx < r.end.x - 30.0:
		var p := Vector2(cx, r.position.y + 3.0)
		var line := PackedVector2Array([p])
		for k in rng.randi_range(3, 5):
			p += Vector2(rng.randf_range(-7.0, 7.0), rng.randf_range(6.0, 13.0))
			line.append(p)
		sk.polyline(line, Color(0, 0, 0, 0.32), 1.2)
		cx += rng.randf_range(320.0, 700.0)

## stone for cool or grey fills, wood for warm, saturated ones
static func for_colour(col: Color) -> Texture2D:
	return wood() if col.s > 0.36 and col.h < 0.15 else stone()

static func _load(kind: String) -> Texture2D:
	if not _cache.has(kind):
		_cache[kind] = load("res://resources/textures/%s.png" % kind)
	return _cache[kind]

## a soft oval of shadow on the ground at `at`, under someone standing there
static func foot_shadow(c: CanvasItem, at: Vector2, width: float) -> void:
	c.draw_set_transform(at + Vector2(0, 1), 0.0, Vector2(1.0, 0.26))
	for i in 3:
		c.draw_circle(Vector2.ZERO, width - i * width * 0.27, Color(0, 0, 0, 0.13))
	c.draw_set_transform(Vector2.ZERO)
