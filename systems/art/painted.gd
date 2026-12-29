class_name Painted
extends RefCounted
## The painted pictures, cut from the sheets in art_src/ by tools/cut_art.py, and the few ways they are laid
## down. Pictures are kept at twice their size in the world, so they stay sharp on a phone.

const CITY := "res://worlds/books/stopped_clocks/art/%s.png"
const FX := "res://effects/art/%s.png"
const UI := "res://ui/art/%s.png"
const GOLD := Color(0.97, 0.74, 0.44)      # the light on every edge he can stand on, and down his own cloak
const DUSK := Color(0.66, 0.54, 0.48)      # stone in that light
const INK := Color(0.13, 0.085, 0.07)

static var _kept := {}

static func of(where: String, name: String) -> Texture2D:
	var path := where % name
	if not _kept.has(path):
		_kept[path] = load(path)
	return _kept[path]

static func city(name: String) -> Texture2D:
	return of(CITY, name)

## Standing on the point `foot`, `tall` high.
static func stand(c: CanvasItem, t: Texture2D, foot: Vector2, tall: float, tint := Color.WHITE, flip := false) -> void:
	var s := t.get_size() * tall / t.get_height()
	_lay(c, t, Rect2(foot - Vector2(s.x * 0.5, s.y), s), tint, flip)

## Centred on a point, `tall` high.
static func mid(c: CanvasItem, t: Texture2D, at: Vector2, tall: float, tint := Color.WHITE, flip := false) -> void:
	var s := t.get_size() * tall / t.get_height()
	_lay(c, t, Rect2(at - s * 0.5, s), tint, flip)

static func _lay(c: CanvasItem, t: Texture2D, r: Rect2, tint: Color, flip: bool) -> void:
	if flip:
		r.size.x = -r.size.x      # Godot mirrors a picture laid with a negative width, in the same place
	c.draw_texture_rect(t, r, false, tint)

## A tile over `r`, anchored to the world so neighbours meet. The canvas must repeat its textures.
static func tile(c: CanvasItem, t: Texture2D, r: Rect2, tint := Color.WHITE) -> void:
	c.draw_texture_rect_region(t, r, Rect2(r.position * 2.0, r.size * 2.0), tint)

## A beam or plank: its two ends keep their shape and only the middle stretches.
static func plank(c: CanvasItem, r: Rect2, tint := Color.WHITE) -> void:
	var t := city("plank")
	var s := t.get_size()
	var cap := minf(r.size.y * 1.05, r.size.x * 0.5)
	var from := s.y * 1.05
	c.draw_texture_rect_region(t, Rect2(r.position + Vector2(cap, 0), r.size - Vector2(cap * 2.0, 0)), Rect2(from, 0, minf(s.x - from * 2.0, (r.size.x - cap * 2.0) * s.y / r.size.y), s.y), tint)
	c.draw_texture_rect_region(t, Rect2(r.position, Vector2(cap, r.size.y)), Rect2(0, 0, from, s.y), tint)
	c.draw_texture_rect_region(t, Rect2(Vector2(r.end.x - cap, r.position.y), Vector2(cap, r.size.y)), Rect2(s.x - from, 0, from, s.y), tint)

## The same beam stood on its end, from `top` down.
static func post(c: CanvasItem, top: Vector2, tall: float, wide: float, tint := Color.WHITE) -> void:
	c.draw_set_transform(top + Vector2(wide * 0.5, 0), PI * 0.5)
	plank(c, Rect2(0, 0, tall, wide), tint)
	c.draw_set_transform(Vector2.ZERO)

## Frame `k` of a strip of `n` equal frames, laid centred on `at`.
static func frame(c: CanvasItem, t: Texture2D, k: int, n: int, at: Vector2, tall: float, tint := Color.WHITE) -> void:
	var s := Vector2(t.get_width() / float(n), t.get_height())
	var size := s * tall / s.y
	c.draw_texture_rect_region(t, Rect2(at - size * 0.5, size), Rect2(s.x * clampi(k, 0, n - 1), 0, s.x, s.y), tint)

static func ground(c: CanvasItem, r: Rect2) -> void:
	if r.size.y < 20.0:
		plank(c, Rect2(r.position, Vector2(r.size.x, maxf(r.size.y, 16.0))), Color(0.86, 0.74, 0.66))
		edge(c, r.position, r.size.x)
		return
	var pillar := r.size.x < 100.0
	tile(c, city("stone" if pillar else "brick"), r, DUSK)
	if not pillar:
		# the wall sinks into the dark below the street
		var deep := Color(0.04, 0.03, 0.034, 0.9)
		var clear := Color(deep, 0.0)
		var low := minf(r.size.y, 240.0)
		c.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.position + Vector2(r.size.x, low), r.position + Vector2(0, low)]), PackedColorArray([clear, clear, deep, deep]))
		if r.size.y > low:
			c.draw_rect(Rect2(r.position + Vector2(0, low), r.size - Vector2(0, low)), deep)
	var t := city("ground")
	var h := minf(t.get_height() * 0.5, r.size.y)
	c.draw_texture_rect_region(t, Rect2(r.position, Vector2(r.size.x, h)), Rect2(r.position.x * 2.0, 0, r.size.x * 2.0, h * 2.0), DUSK)
	edge(c, r.position, r.size.x)

## The gold line along the top of what can be stood on.
static func edge(c: CanvasItem, at: Vector2, wide: float) -> void:
	c.draw_rect(Rect2(at, Vector2(wide, 2.5)), GOLD)
	c.draw_rect(Rect2(at + Vector2(0, 2.5), Vector2(wide, 2.0)), Color(0.5, 0.32, 0.18, 0.8))
