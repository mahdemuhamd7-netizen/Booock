class_name Textures
extends RefCounted
## Surface textures made once, in code, so every stone wall, plank and page has grain instead of a flat
## fill. Each is a seamless tile of light and dark specks with alpha, laid over the flat colour already
## drawn, so the colours and the style stay exactly as they were; only the surface gains detail.
## Laid at world coordinates (see paint), so neighbouring shapes meet without seams. The tiles are made
## by tools/make_textures.py.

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
	c.draw_texture_rect_region(t, r, Rect2(r.position, r.size), Color(1, 1, 1, strength))

## draw_rect, and the grain over it when it is a solid surface big enough to show one
static func rect(c: CanvasItem, r: Rect2, col: Color, strength := 0.6) -> void:
	c.draw_rect(r, col)
	if col.a > 0.95 and absf(r.size.x * r.size.y) > 2400.0 and minf(absf(r.size.x), absf(r.size.y)) > 10.0:
		if c.texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED:
			c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		paint(c, r.abs(), for_colour(col), strength)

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
