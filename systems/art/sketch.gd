class_name Sketch
extends RefCounted
## Gathers flat shapes into one mesh and the surface grain into one run of texture draws, so a layer with
## hundreds of stones, tiles and sills costs a handful of draw calls instead of one for every piece.
## Shapes keep the order they were added in; the grain goes over them all, then flush() is done.

var _v := PackedVector2Array()
var _c := PackedColorArray()
var _grain: Array = []     # [rect, texture, strength]
var _to: CanvasItem         # when set, every piece is drawn on it at once instead of gathered

## a sketch that draws each piece straight away, for a single shape drawn on its own
static func direct(c: CanvasItem) -> Sketch:
	var sk := Sketch.new()
	sk._to = c
	if c.texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED:
		c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	return sk

func rect(r: Rect2, col: Color) -> void:
	r = r.abs()
	if _to:
		pour()
		_to.draw_rect(r, col)
		return
	poly(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)

## a convex shape, filled. Drawn straight away, those that follow one another still go as one piece: the last
## of them wait for pour().
func poly(p: PackedVector2Array, col: Color) -> void:
	for i in range(1, p.size() - 1):
		_v.append_array([p[0], p[i], p[i + 1]])
		_c.append_array([col, col, col])

func line(a: Vector2, b: Vector2, col: Color, w := 1.0) -> void:
	var n := (b - a).orthogonal().normalized() * w * 0.5
	poly(PackedVector2Array([a + n, b + n, b - n, a - n]), col)

func polyline(p: PackedVector2Array, col: Color, w := 1.0) -> void:
	for i in p.size() - 1:
		line(p[i], p[i + 1], col, w)

## an unfilled rectangle, its edge `w` wide and centred on the rect's edge
func frame(r: Rect2, col: Color, w: float) -> void:
	var h := w * 0.5
	rect(Rect2(r.position.x - h, r.position.y - h, r.size.x + w, w), col)
	rect(Rect2(r.position.x - h, r.end.y - h, r.size.x + w, w), col)
	rect(Rect2(r.position.x - h, r.position.y + h, w, r.size.y - w), col)
	rect(Rect2(r.end.x - h, r.position.y + h, w, r.size.y - w), col)

func pour() -> void:
	if _v.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(_to.get_canvas_item(), PackedInt32Array(range(_v.size())), _v, _c)
	_v.clear()
	_c.clear()

func grain(r: Rect2, t: Texture2D, strength: float) -> void:
	if _to:
		pour()
		Textures.paint(_to, r, t, strength)
		return
	_grain.append([r, t, strength])

## draws what was gathered. The mesh is kept on the canvas under `slot` (the one before it in that slot is
## let go), because a canvas only holds a mesh while something else keeps it alive.
func flush(c: CanvasItem, slot := "sketch") -> void:
	if not _v.is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _v
		arr[Mesh.ARRAY_COLOR] = _c
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		c.set_meta("_mesh_" + slot, m)
		c.draw_mesh(m, null)
	if not _grain.is_empty() and c.texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED:
		c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for g in _grain:
		Textures.paint(c, g[0], g[1], g[2])
	_v.clear()
	_c.clear()
	_grain.clear()
