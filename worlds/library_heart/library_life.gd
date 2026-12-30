class_name LibraryLife
extends Node2D
## What ties the library together and keeps it awake. Veins of gold run in its stone from the index to every wing
## and on to the wing's three books: dull while the wing is sealed, alight and running once it opens. Three lamps
## on each door's arch are lit one by one as its books are finished. Books cross the hall on their own, from shelf
## to shelf, and light falls from each wing's round window onto its last book.
## The veins are drawn once and again only when a wing opens; the rest only while it is in view.

const DULL := Color(0.24, 0.17, 0.1)
const GOLD := Color(0.98, 0.76, 0.4)
const L := preload("res://resources/library/library_layout.gd")

var paths := {}            # wing -> the points of its vein, from the index out
var _open := {}

func _ready() -> void:
	light_mask = 2
	for id: int in L.WINGS:
		paths[id] = _path(id)
		_open[id] = LibraryManager.wing_open(id)
	var beams := Beams.new()
	Fx.finery(beams, 1)
	add_child(beams)
	var flow := Flow.new()
	flow.life = self
	add_child(flow)

## out of the index along the floor, up or down the wall by the doors, and in under the wing's floor
func _path(id: int) -> PackedVector2Array:
	var wd: Array = L.WINGS[id]
	var side: float = wd[1]
	var y: float = L.storey_y(wd[0]) + 27.0
	var floor_y := LibraryHeart.FLOOR_Y + 27.0
	var wall: float = wd[2] + side * 12.0
	var pts := PackedVector2Array([Vector2(LibraryHeart.INDEX_X + side * 60.0, floor_y)])
	if absf(y - floor_y) > 1.0:
		pts.append(Vector2(wall, floor_y))
		pts.append(Vector2(wall, y))
	pts.append(Vector2(wd[2] + side * WingSection.STATIONS[2][0], y))
	return pts

func wing_opened(id: int) -> void:
	_open[id] = true
	queue_redraw()

func is_open(id: int) -> bool:
	return _open[id]

func _draw() -> void:
	for id: int in paths:
		var c: Color = GOLD.lerp(BookManager.wing(id).colour, 0.35).darkened(0.12) if _open[id] else DULL
		var p: PackedVector2Array = paths[id]
		for k in p.size() - 1:
			_run(p[k], p[k + 1], c, _open[id])
		var wd: Array = L.WINGS[id]          # a branch up to each book
		for st in WingSection.STATIONS:
			var foot := Vector2(wd[2] + wd[1] * st[0], p[-1].y)
			draw_line(foot, foot - Vector2(0, 18), c, 2.5, true)
			Ink.diamond(self, foot, 6.0, c)

## the open places a vein stops at and goes on from: the well, the broken floor, the lift's shaft, the doorways
static func openings() -> Array[Rect2]:
	var out: Array[Rect2] = [LibraryHeart.WELL, L.HIDDEN.fallen_floor[0], LibraryHeart.SHAFT]
	for id: int in L.WINGS:
		var wd: Array = L.WINGS[id]
		out.append(Rect2(wd[2] - 60.0, L.storey_y(wd[0]) - WingSection.DOOR_H - 24.0, 120.0, WingSection.DOOR_H + 24.0))
	return out

## one straight stretch, cut at every opening it would cross
func _run(a: Vector2, b: Vector2, c: Color, lit: bool) -> void:
	var way := (b - a).normalized()
	var whole := a.distance_to(b)
	var cuts := []
	for r in openings():
		var g := r.grow(6.0)
		var hit := [whole, 0.0]
		for d in range(0, int(whole) + 1, 4):
			if g.has_point(a + way * d):
				hit = [minf(hit[0], d), maxf(hit[1], d)]
		if hit[1] > hit[0]:
			cuts.append(hit)
	cuts.sort()
	var from := 0.0
	for h: Array in cuts:
		if h[0] > from:
			_line(a + way * from, a + way * h[0], c, lit)
		from = maxf(from, h[1])
	if from < whole:
		_line(a + way * from, b, c, lit)

func _line(a: Vector2, b: Vector2, c: Color, lit: bool) -> void:
	draw_line(a, b, Color(0.03, 0.02, 0.02, 0.8), 6.0)
	draw_line(a, b, c, 2.5)
	if lit:
		draw_line(a, b, Color(c, 0.16), 11.0)
	var n := int(a.distance_to(b) / 140.0)
	for k in range(1, n):
		Ink.diamond(self, a.lerp(b, k / float(n)), 4.5, c)

## how far along a vein, from 0 at the index to 1 at the last book
static func along(p: PackedVector2Array, u: float) -> Vector2:
	var whole := 0.0
	for k in p.size() - 1:
		whole += p[k].distance_to(p[k + 1])
	var left := u * whole
	for k in p.size() - 1:
		var d := p[k].distance_to(p[k + 1])
		if left <= d:
			return p[k].lerp(p[k + 1], left / d)
		left -= d
	return p[-1]

## the light running in the open veins, the lamps on the doors, and the books on the wing
class Flow extends Node2D:
	var life: LibraryLife
	var _t := 0.0
	var _gaps := LibraryLife.openings()

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _seen() -> Rect2:
		return (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(120.0)

	func _draw() -> void:
		var seen := _seen()
		for id: int in life.paths:
			var wing := BookManager.wing(id)
			var lit := life.is_open(id)
			if lit:
				for k in 4:
					var at := LibraryLife.along(life.paths[id], fposmod(_t * 0.035 + k * 0.25 + id * 0.11, 1.0))
					if seen.has_point(at) and not _in_gap(at):
						SoftGlow.paint(self, at, 40.0, Color(GOLD.lerp(wing.colour, 0.3), 0.75))
			var wd: Array = L.WINGS[id]
			var crown := Vector2(wd[2] - wd[1] * 4.0, L.storey_y(wd[0]) - LibraryHeart.DOOR_RING)
			if seen.has_point(crown):
				for k in 3:
					var p := crown + Vector2.from_angle(-PI * 0.5 + (k - 1) * 0.72) * 104.0
					var done: bool = ProgressManager.book(wing.books[k].id).completed
					draw_circle(p, 8.0, Color(0.06, 0.045, 0.04), true, -1.0, true)
					draw_arc(p, 8.0, 0, TAU, 20, GOLD.darkened(0.2 if lit else 0.6), 2.0, true)
					if done:
						SoftGlow.paint(self, p, 46.0, Color(wing.colour.lightened(0.2), 0.6 + 0.12 * sin(_t * 2.0 + k)))
						draw_circle(p, 5.0, wing.colour.lightened(0.5), true, -1.0, true)
		_books(seen)

	func _in_gap(p: Vector2) -> bool:
		return _gaps.any(func(r: Rect2) -> bool: return r.grow(6.0).has_point(p))

	## five books going back to their places by themselves, high over the hall, out of reach
	func _books(seen: Rect2) -> void:
		for k in 5:
			var u := fposmod(_t / (34.0 + k * 7.0) + k * 0.23, 1.0) * 1.5
			if u > 1.0:
				continue                    # shelved for a while
			var way := 1.0 if k % 2 else -1.0
			var y: float = [-660.0, -250.0, -110.0, 250.0, -820.0][k]
			var p := Vector2(LibraryHeart.CENTER_X + way * (u - 0.5) * 2100.0, y - sin(u * PI) * 130.0 + sin(_t * 1.7 + k) * 14.0)
			if not seen.has_point(p):
				continue
			var a := minf(1.0, minf(u, 1.0 - u) * 12.0)
			var flap := sin(_t * 5.5 + k * 1.3) * 0.55
			var col: Color = [Color(0.5, 0.2, 0.15), Color(0.22, 0.34, 0.42), Color(0.45, 0.34, 0.16), Color(0.3, 0.24, 0.42), Color(0.2, 0.36, 0.28)][k]
			SoftGlow.paint(self, p, 40.0, Color(1.0, 0.8, 0.5, 0.2 * a))
			for s: float in [-1.0, 1.0]:
				var tip := Vector2(s * 17.0 * cos(flap), -17.0 * sin(flap) - 4.0)
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + tip + Vector2(0, -9), p + tip + Vector2(0, 11), p + Vector2(0, 11)]), Color(col, a))
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8), p + tip * 0.86 + Vector2(0, -10), p + tip * 0.86 + Vector2(0, 7), p + Vector2(0, 8)]), Color(0.93, 0.88, 0.76, a))
			draw_line(p + Vector2(0, -8), p + Vector2(0, 11), Color(0.2, 0.13, 0.1, a), 2.0, true)

## the light of each wing's round window, slanting down to the stand of its last book
class Beams extends Node2D:
	var _mesh: ArrayMesh      # the canvas does not keep it alive by itself

	func _ready() -> void:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/light_shaft.gdshader")
		material = mat

	func _draw() -> void:
		var q := []
		for id: int in L.WINGS:
			var wd: Array = L.WINGS[id]
			var foot := Vector2(wd[2] + wd[1] * WingSection.STATIONS[2][0], L.storey_y(wd[0]) + WingSection.STATIONS[2][1])
			var c := BookManager.wing(id).colour.lightened(0.35)
			var top := foot.y - 400.0
			var s: float = wd[1]
			for b: Array in [[-84.0, 24.0], [34.0, 92.0]]:
				var x0: float = foot.x + s * b[0]
				var x1: float = foot.x + s * b[1]
				q.append([PackedVector2Array([Vector2(x0, top), Vector2(x1, top), Vector2(x1 - s * 130.0, foot.y), Vector2(x0 - s * 230.0, foot.y)]),
					PackedColorArray([Color(c, 0.2), Color(c, 0.2), Color(c, 0.03), Color(c, 0.03)])])
		_mesh = Atmosphere.quads(q)
		draw_mesh(_mesh, null)
