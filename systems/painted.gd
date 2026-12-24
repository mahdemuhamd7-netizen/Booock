class_name Painted
extends Node2D
## A large still drawing painted once into tiles, so the screen only ever redraws the tiles in view and a
## light touches only what it reaches. Set `area`, call build() in _ready, and draw in paint() with the
## helpers below. A shape that crosses tiles belongs to the one tile holding its centre, so it is drawn once;
## rectangles are cut to each tile instead.

const TILE := Vector2(700, 600)
var area := Rect2()
var _canvas: CanvasItem
var _clip := Rect2()

class Tile extends Node2D:
	var painter: Painted
	var rect: Rect2
	func _draw() -> void:
		painter.paint_into(self, rect)

func build() -> void:
	for j in ceili(area.size.y / TILE.y):
		for i in ceili(area.size.x / TILE.x):
			var t := Tile.new()
			t.painter = self
			t.rect = Rect2(area.position + Vector2(i * TILE.x, j * TILE.y), TILE)
			t.name = "Tile%d_%d" % [i, j]
			add_child(t)

func paint() -> void:
	pass

func paint_into(c: CanvasItem, r: Rect2) -> void:
	_canvas = c
	_clip = r
	paint()

func _owns(p: Vector2) -> bool:
	return _clip.has_point(p.clamp(area.position, area.end - Vector2.ONE))

func rect(r: Rect2, col: Color) -> void:
	var k := r.abs().intersection(_clip)
	if k.has_area():
		_canvas.draw_rect(k, col)

func line(a: Vector2, b: Vector2, col: Color, w := -1.0) -> void:
	if _owns((a + b) * 0.5):
		_canvas.draw_line(a, b, col, w)

func circle(p: Vector2, r: float, col: Color) -> void:
	if _owns(p):
		_canvas.draw_circle(p, r, col)

func ring(p: Vector2, r: float, col: Color, w := 2.0, a0 := 0.0, a1 := TAU) -> void:
	if _owns(p):
		_canvas.draw_arc(p, r, a0, a1, maxi(12, int(r * 0.6)), col, w)

func glow(p: Vector2, r: float, col: Color) -> void:
	if _owns(p):
		SoftGlow.paint(_canvas, p, r, col)

func poly(pts: PackedVector2Array, col: Color) -> void:
	var lo := pts[0]
	var hi := pts[0]
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	if _owns((lo + hi) * 0.5):
		_canvas.draw_colored_polygon(pts, col)

func pline(pts: PackedVector2Array, col: Color, w := -1.0) -> void:
	if _owns(pts[pts.size() / 2]):
		_canvas.draw_polyline(pts, col, w)

## a toothed wheel, still
func gear(c: Vector2, r: float, teeth: int, col: Color, turn := 0.0) -> void:
	if not _owns(c):
		return
	var pts := PackedVector2Array()
	for k in teeth * 4:
		var a := turn + k * TAU / (teeth * 4)
		var rr := r if (k % 4) < 2 else r * 0.84
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	_canvas.draw_colored_polygon(pts, col)
	_canvas.draw_circle(c, r * 0.55, col.darkened(0.35))
	_canvas.draw_circle(c, r * 0.16, col.lightened(0.2))
	for k in 4:
		var a := turn + k * TAU / 4.0
		_canvas.draw_line(c, c + Vector2(cos(a), sin(a)) * r * 0.55, col, maxf(2.0, r * 0.08))

## a clock face whose hands stand at hour:minute
func clock(c: Vector2, r: float, rim: Color, face: Color, hour := 11.0, minute := 55.0) -> void:
	if not _owns(c):
		return
	ClockFace.draw_on(_canvas, c, r, rim, face, hour, minute)
