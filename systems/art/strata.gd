class_name Strata
extends RefCounted
## What each book's region stands on, cut open: the earth of yesterday in layers with older doorways buried in
## it, the timbers that carry a town still being built, the polished dark that the town of shadows hangs down
## into. Laid at world coordinates, so blocks that touch show one ground. Small ledges and walls stay plain.

enum Kind { EARTH, TIMBER, MIRROR }

static func lay(c: CanvasItem, sk: Sketch, r: Rect2, col: Color, kind: Kind) -> void:
	if r.size.x < 100.0 or r.size.y < 60.0:
		if kind == Kind.EARTH:
			Textures.rect(c, r, col, 0.6, sk)
			return
		sk.rect(r, col)
		sk.rect(Rect2(r.position, Vector2(2.0, r.size.y)), col.lightened(0.12))
		sk.rect(Rect2(r.end.x - 4.0, r.position.y, 4.0, r.size.y), col.darkened(0.3))
		return
	sk.rect(r, col)
	match kind:
		Kind.EARTH:
			_earth(sk, r, col)
		Kind.TIMBER:
			_timber(sk, r, col)
		Kind.MIRROR:
			_mirror(sk, r, col)
	sk.rect(Rect2(r.end.x - 2.0, r.position.y, 2.0, r.size.y), Color(0, 0, 0, 0.25))

## a wall standing in the street, in the way that region builds: clay with its beam ends showing, panels bolted
## to a frame, or smooth black stone. Drawn straight on `c`; cheap enough for a place that redraws itself.
static func wall(c: CanvasItem, r: Rect2, col: Color, kind: Kind) -> void:
	c.draw_rect(r, col)
	match kind:
		Kind.EARTH:
			for k in 5:            # hand-laid coats of clay, each a little off
				var y := r.position.y + r.size.y * (0.12 + k * 0.19)
				c.draw_rect(Rect2(r.position.x, y, r.size.x, r.size.y * 0.075), Color(col.lightened(0.07), 0.45))
			var x := r.position.x + 16.0
			while x < r.end.x - 8.0:
				c.draw_rect(Rect2(x, r.position.y + 22, 8, 7), col.darkened(0.45))
				var y := r.position.y + 50.0 + _n(int(x), 8) * (r.size.y - 80.0)
				c.draw_rect(Rect2(x, y, 9.0 + _n(int(x), 9) * 16.0, 1.5), col.darkened(0.28))
				x += 34.0
			c.draw_rect(Rect2(r.position, Vector2(r.size.x, 8)), col.lightened(0.09))
		Kind.TIMBER:
			var n := maxi(1, int(r.size.x / 96.0))
			var m := maxi(1, int(r.size.y / 74.0))
			var step := Vector2(r.size.x / n, r.size.y / m)
			for i in n:
				for j in m:
					var f := Rect2(r.position + Vector2(i, j) * step, step).grow(-3.0)
					c.draw_rect(f, col.lightened(0.045) if (i + j) % 2 else col.darkened(0.07))
			for i in n + 1:
				c.draw_rect(Rect2(r.position.x + i * step.x - 3, r.position.y, 6, r.size.y), col.lightened(0.13))
			for j in m + 1:
				c.draw_rect(Rect2(r.position.x, r.position.y + j * step.y - 3, r.size.x, 5), col.lightened(0.09))
		Kind.MIRROR:
			c.draw_rect(Rect2(r.position, Vector2(2, r.size.y)), col.lightened(0.18))
			if r.size.x < 100.0:
				c.draw_rect(Rect2(r.position.x + r.size.x * 0.68, r.position.y, r.size.x * 0.32, r.size.y), col.darkened(0.3))
			var y := r.end.y - 34.0
			var seam := ceilf(r.position.x / 160.0) * 160.0
			while r.size.x >= 100.0 and seam < r.end.x:       # a wide wall: tall slabs, a hair apart
				c.draw_rect(Rect2(seam, r.position.y, 2, r.size.y), col.darkened(0.35))
				c.draw_rect(Rect2(seam + 2, r.position.y, 1, r.size.y), col.lightened(0.1))
				seam += 160.0
			while y > r.position.y and r.size.x < 100.0 and r.size.x > 30.0:      # a closed eye every so often
				var m := Vector2(r.get_center().x, y)
				c.draw_colored_polygon(PackedVector2Array([m + Vector2(-12, 0), m + Vector2(0, 5), m + Vector2(12, 0), m + Vector2(0, 9)]), col.darkened(0.55))
				y -= 150.0

## the same number for the same cell, every time
static func _n(i: int, salt: int) -> float:
	return (hash(Vector2i(i, salt)) & 0xffff) / 65535.0

static func _poly(sk: Sketch, r: Rect2, p: PackedVector2Array, col: Color) -> void:
	var box := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for part in Geometry2D.intersect_polygons(p, box):
		sk.poly(part, col)

static func _line(sk: Sketch, r: Rect2, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var box := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), box):
		sk.polyline(part, col, w)

static func _earth(sk: Sketch, r: Rect2, col: Color) -> void:
	# beds of earth, one above another, none of them level
	for k in range(int(r.position.y / 58.0), int(r.end.y / 58.0) + 1):
		var shade := col.lightened(0.05) if k % 2 == 0 else col.darkened(0.16)
		var x := floorf(r.position.x / 60.0) * 60.0
		while x < r.end.x:
			var a := k * 58.0 + sin(x * 0.006 + k * 1.9) * 13.0
			var b := k * 58.0 + sin((x + 60.0) * 0.006 + k * 1.9) * 13.0
			_poly(sk, r, PackedVector2Array([Vector2(x, a), Vector2(x + 60, b), Vector2(x + 60, b + 30), Vector2(x, a + 30)]), shade)
			_line(sk, r, Vector2(x, a), Vector2(x + 60, b), col.lightened(0.14), 1.5)
			x += 60.0
	for i in range(int(r.position.x / 46.0), int(r.end.x / 46.0) + 1):
		# pebbles and shards
		var p := Vector2(i * 46.0 + _n(i, 1) * 40.0, r.position.y + 26.0 + _n(i, 2) * (r.size.y - 40.0))
		if r.grow(-8.0).has_point(p):
			sk.poly(PackedVector2Array([p + Vector2(-6, 0), p + Vector2(-1, -4), p + Vector2(5, -1), p + Vector2(3, 4)]), col.lightened(0.17))
	for i in range(int(r.position.x / 420.0) - 1, int(r.end.x / 420.0) + 1):
		# a doorway of a street that was here before this one, filled in
		var d := Rect2(i * 420.0 + 60.0 + _n(i, 3) * 220.0, r.position.y + 78.0 + _n(i, 4) * 50.0, 62.0, 96.0)
		if not r.grow(-8.0).encloses(d):
			continue
		var c := Vector2(d.get_center().x, d.position.y + 31.0)
		for ring: Array in [[31.0, col.lightened(0.16)], [22.0, col.darkened(0.5)]]:
			var rad: float = ring[0]
			var arch := PackedVector2Array([Vector2(c.x + rad, d.end.y), Vector2(c.x - rad, d.end.y)])
			for j in 11:
				arch.append(c + Vector2.from_angle(PI + j * PI / 10.0) * rad)
			sk.poly(arch, ring[1])
		sk.poly(PackedVector2Array([Vector2(c.x - 22, d.end.y), Vector2(c.x - 22, d.end.y - 30), Vector2(c.x + 22, d.end.y - 12), Vector2(c.x + 22, d.end.y)]), col.darkened(0.12))

static func _timber(sk: Sketch, r: Rect2, col: Color) -> void:
	var beam := col.lightened(0.13)
	var dark := col.darkened(0.45)
	sk.rect(Rect2(r.position + Vector2(0, 30), r.size - Vector2(0, 30)), dark)
	const W := 150.0
	const H := 120.0
	var top := r.position.y + 30.0
	for i in range(int(floorf(r.position.x / W)), int(r.end.x / W) + 1):
		var x := i * W
		for j in int(ceilf((r.end.y - top) / H)):
			var y := top + j * H
			var way := (i + j) % 2 == 0
			_line(sk, r, Vector2(x, y if way else y + H), Vector2(x + W, y + H if way else y), beam.darkened(0.3), 7.0)
			_line(sk, r, Vector2(x, y + H), Vector2(x + W, y + H), beam.darkened(0.12), 11.0)
		_line(sk, r, Vector2(x, top), Vector2(x, r.end.y), beam, 13.0)
		_line(sk, r, Vector2(x - 5, top), Vector2(x - 5, r.end.y), beam.lightened(0.1), 1.5)
	# the deck: short pale boards, laid on end
	sk.rect(Rect2(r.position, Vector2(r.size.x, 30)), beam)
	var x := ceilf(r.position.x / 38.0) * 38.0
	while x < r.end.x:
		sk.rect(Rect2(x, r.position.y + 4, 2, 24), dark)
		x += 38.0
	sk.rect(Rect2(r.position.x, r.position.y + 28, r.size.x, 3), dark.darkened(0.3))

static func _mirror(sk: Sketch, r: Rect2, col: Color) -> void:
	# the towers again, upside down, longer than they stand
	for i in range(int(r.position.x / 74.0) - 2, int(r.end.x / 74.0) + 1):
		var x := i * 74.0 + _n(i, 5) * 40.0
		var w := 26.0 + _n(i, 6) * 46.0
		var deep := 110.0 + _n(i, 7) * 260.0
		var lean := 30.0 + deep * 0.12
		var y := r.position.y
		_poly(sk, r, PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w * 0.78 + lean * 0.6, y + deep * 0.6), Vector2(x + w * 0.5 + lean, y + deep), Vector2(x + w * 0.22 + lean * 0.6, y + deep * 0.6)]),
			col.darkened(0.42) if i % 3 else col.lightened(0.055))
	# wide slabs, their joints a hair of violet
	for i in range(int(r.position.x / 240.0), int(r.end.x / 240.0) + 1):
		_line(sk, r, Vector2(i * 240.0, r.position.y), Vector2(i * 240.0 - 26.0, r.position.y + 40.0), col.lightened(0.16), 1.5)
	sk.rect(Rect2(r.position + Vector2(0, 40), Vector2(r.size.x, 1.5)), col.lightened(0.12))
