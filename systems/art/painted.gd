class_name Painted
extends RefCounted
## The painted pictures, cut from the sheets in art_src/ by tools/cut_art.py, and the few ways they are laid
## down. Pictures are kept at twice their size in the world, so they stay sharp on a phone.

const CITY := "res://worlds/books/stopped_clocks/art/%s.png"
const FX := "res://effects/art/%s.png"
const UI := "res://ui/art/%s.png"
const GOLD := Color(0.97, 0.74, 0.44)      # the light on every edge he can stand on, and down his own cloak
const LINE := Color(0.085, 0.055, 0.055)
const DUSK := Color(0.66, 0.54, 0.48)      # stone in that light
const INK := Color(0.13, 0.085, 0.07)

static var _kept := {}

static func of(where: String, name: String) -> Texture2D:
	var path := where % name
	if not _kept.has(path):
		_kept[path] = load(path)
	return _kept[path]

## Lets go of the library's and the books' own pictures, or every world visited would stay in memory. What the interface and all
## the worlds share is kept.
static func forget() -> void:
	for path: String in _kept.keys():
		if path.begins_with("res://worlds/") and not path.begins_with(CITY.get_base_dir()):
			_kept.erase(path)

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

## Many round dots as one piece: each draw_circle would be a drawing of its own for the phone, every frame.
## `sizes` and `cols` go round again when there are more dots than of them.
static func dots(c: CanvasItem, at: PackedVector2Array, sizes: PackedFloat32Array, cols: PackedColorArray) -> void:
	if at.is_empty():
		return
	if _round.is_empty():
		for i in ROUND:
			_round.append(Vector2.from_angle(TAU * i / ROUND))
	var n := at.size() * (ROUND - 2) * 3
	while _fans.size() < n:                  # the triangles of so many dots, kept for the next time
		var q := _fans.size() / ((ROUND - 2) * 3) * ROUND
		for i in range(1, ROUND - 1):
			_fans.append_array([q, q + i, q + i + 1])
	var pts := PackedVector2Array()
	var tints := PackedColorArray()
	var one := PackedColorArray()
	one.resize(ROUND)
	for i in at.size():
		var r := sizes[i % sizes.size()]
		pts.append_array(Transform2D(0.0, Vector2(r, r), 0.0, at[i]) * _round)
		one.fill(cols[i % cols.size()])
		tints.append_array(one)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _fans.slice(0, n), pts, tints)

const ROUND := 24
static var _round := PackedVector2Array()
static var _fans := PackedInt32Array()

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

## Anything made of wood, painted: `col` is the flat colour it would have had. A wide piece is laid as boards.
static func beam(c: CanvasItem, r: Rect2, col: Color) -> void:
	r = r.abs()
	var thin := minf(r.size.x, r.size.y)
	if thin < 5.0:
		c.draw_rect(r, col)
		return
	var tint := Color(col.r / 0.42, col.g / 0.31, col.b / 0.24, col.a)
	var n := maxi(1, roundi(thin / 18.0))
	if r.size.x >= r.size.y:
		for k in n:
			plank(c, Rect2(r.position + Vector2(0, k * r.size.y / n), Vector2(r.size.x, r.size.y / n)), tint)
		return
	var t := city("pole")
	var s := t.get_size()
	var w := r.size.x / n
	var cap := minf(w * 1.05, r.size.y * 0.5)
	var from := s.x * 1.05
	for k in n:
		var x := r.position.x + k * w
		c.draw_texture_rect_region(t, Rect2(x, r.position.y + cap, w, r.size.y - cap * 2.0), Rect2(0, from, s.x, minf(s.y - from * 2.0, (r.size.y - cap * 2.0) * s.x / w)), tint)
		c.draw_texture_rect_region(t, Rect2(x, r.position.y, w, cap), Rect2(0, 0, s.x, from), tint)
		c.draw_texture_rect_region(t, Rect2(x, r.end.y - cap, w, cap), Rect2(0, s.y - from, s.x, from), tint)

## draw_rect for a made thing: an inked line round it, its lit edge and its shadow side. What is too thin, too
## dark or see-through is only filled.
static func slab(c: CanvasItem, r: Rect2, col: Color) -> void:
	r = r.abs()
	if col.a < 0.95 or minf(r.size.x, r.size.y) < 7.0 or col.v < 0.13:
		c.draw_rect(r, col)
		return
	c.draw_rect(r.grow(1.3), LINE)
	c.draw_rect(r, col)
	if r.get_area() > 700.0 and c.texture_repeat == CanvasItem.TEXTURE_REPEAT_ENABLED:
		Textures.paint(c, r, Textures.for_colour(col), 0.7)
	var side := minf(r.size.x * 0.22, 14.0)
	c.draw_rect(Rect2(r.end.x - side, r.position.y, side, r.size.y), Color(0, 0, 0, 0.26))
	c.draw_rect(Rect2(r.position, Vector2(1.4, r.size.y)), Color(GOLD, 0.55))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 1.4)), Color(GOLD, 0.4))

## draw_colored_polygon for a made thing, inked round.
static func cut(c: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if col.a > 0.95 and col.v > 0.12:
		var ring := pts.duplicate()
		ring.append(pts[0])
		c.draw_polyline(ring, LINE, 2.6, true)
	c.draw_colored_polygon(pts, col)

## The spine of a book, one of sixteen, in the colour given.
static func book(c: CanvasItem, r: Rect2, col: Color) -> void:
	var k := absi(hash(Vector2i(r.position.round()))) % 16
	c.draw_texture_rect_region(of("res://worlds/library_heart/art/%s.png", "spines"), r, Rect2(4 + k * 40, 3, 36, 118), Color(col.r * 1.55, col.g * 1.55, col.b * 1.55, col.a))

## A sky painting, two and a half screens wide, and its own top colour above it for the high places.
static func sky(c: CanvasItem, t: Texture2D, top: Color, y := -480.0) -> void:
	c.draw_rect(Rect2(-600, y - 1200, 4000, 1210), top)
	c.draw_texture_rect(t, Rect2(-120, y, 2700, 2700.0 * t.get_height() / t.get_width()), false, Color(0.88, 0.86, 0.88))
	# below the street the sky goes out, so a pit looks down into the dark
	var night := Color(0.03, 0.02, 0.03)
	c.draw_polygon(PackedVector2Array([Vector2(-600, 600), Vector2(3400, 600), Vector2(3400, 700), Vector2(-600, 700)]), PackedColorArray([Color(night, 0.0), Color(night, 0.0), night, night]))
	c.draw_rect(Rect2(-600, 700, 4000, 1400), night)

## A row of houses along a street that runs past behind the walk, their feet in the dark of it.
static func row(c: CanvasItem, kinds: Array, rng: RandomNumberGenerator, base: float, tallest: float, length: float, tint: Color, gap: float, behind := Callable()) -> void:
	var x := -300.0
	var last := -1
	while x < length:
		var k := rng.randi_range(0, kinds.size() - 1)
		if k == last:
			k = (k + 1) % kinds.size()
		last = k
		var t: Texture2D = kinds[k]
		var h := t.get_height() / 740.0 * tallest * rng.randf_range(0.88, 1.12)
		var w := t.get_width() * h / t.get_height()
		var foot := Vector2(x + w * 0.5, base)
		if behind.is_valid():
			behind.call(t, foot, h)
		stand(c, t, foot, h, tint, rng.randf() < 0.5)
		x += w + rng.randf_range(-14.0, gap)

static func ground(c: CanvasItem, r: Rect2, from := CITY, under := "brick", wall := "stone", tint := DUSK) -> void:
	if r.size.y < 20.0:
		plank(c, Rect2(r.position, Vector2(r.size.x, maxf(r.size.y, 16.0))), Color(tint.r * 1.3, tint.g * 1.37, tint.b * 1.37))
		edge(c, r.position, r.size.x)
		return
	var pillar := r.size.x < 100.0
	tile(c, of(from, wall if pillar else under), r, tint)
	if not pillar:
		# the wall sinks into the dark below the street
		var deep := Color(0.04, 0.03, 0.034, 0.9)
		var clear := Color(deep, 0.0)
		var low := minf(r.size.y, 240.0)
		c.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.position + Vector2(r.size.x, low), r.position + Vector2(0, low)]), PackedColorArray([clear, clear, deep, deep]))
		if r.size.y > low:
			c.draw_rect(Rect2(r.position + Vector2(0, low), r.size - Vector2(0, low)), deep)
	var t := of(from, "ground")
	var h := minf(t.get_height() * 0.5, r.size.y)
	c.draw_texture_rect_region(t, Rect2(r.position, Vector2(r.size.x, h)), Rect2(r.position.x * 2.0, 0, r.size.x * 2.0, h * 2.0), tint)
	edge(c, r.position, r.size.x)

## The gold line along the top of what can be stood on.
static func edge(c: CanvasItem, at: Vector2, wide: float) -> void:
	c.draw_rect(Rect2(at, Vector2(wide, 2.5)), GOLD)
	c.draw_rect(Rect2(at + Vector2(0, 2.5), Vector2(wide, 2.0)), Color(0.5, 0.32, 0.18, 0.8))

## A painted being, `h` tall on `foot`, the picture facing left. It bends as it stands: `bend` gives how far each
## height is moved, from 0 at the crown to 1 at the hem.
static func body(c: CanvasItem, t: Texture2D, foot: Vector2, h: float, facing: float, bend: Callable, tint := Color.WHITE) -> void:
	var half := t.get_width() * h / t.get_height() * 0.5 * facing
	var cols := PackedColorArray([tint, tint, tint, tint])
	var n := 9
	for k in n:
		var u0 := float(k) / n
		var u1 := float(k + 1) / n
		var a: Vector2 = foot + Vector2(0, (u0 - 1.0) * h) + bend.call(u0)
		var b: Vector2 = foot + Vector2(0, (u1 - 1.0) * h) + bend.call(u1)
		c.draw_polygon(PackedVector2Array([a - Vector2(half, 0), a + Vector2(half, 0), b + Vector2(half, 0), b - Vector2(half, 0)]), cols,
			PackedVector2Array([Vector2(1, u0), Vector2(0, u0), Vector2(0, u1), Vector2(1, u1)]), t)
