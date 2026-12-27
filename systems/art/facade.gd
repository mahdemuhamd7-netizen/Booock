class_name Facade
extends RefCounted
## The parts that turn a dark block on the skyline into a house: corner stones, a ledge between the
## floors, a plinth, a tiled roof, and windows with a frame, a sill and the stain the rain leaves under it.
## All in the building's own dark tint, a shade lighter or darker, so the skyline keeps its look and only
## gains the build of real walls. Drawn once, with the backdrop, into its Sketch.

## corner stones up both sides, a ledge across part way up, and a darker plinth at the foot
static func wall(sk: Sketch, r: Rect2, base: float, tint: Color, rng: RandomNumberGenerator) -> void:
	var light := tint.lightened(0.07)
	var y := r.position.y + 4.0
	var k := 0
	while y < base - 14.0:
		var w := 10.0 if k % 2 == 0 else 6.0
		sk.rect(Rect2(r.position.x, y, w, 11.0), light)
		sk.rect(Rect2(r.end.x - w, y, w, 11.0), tint.darkened(0.12))
		y += 13.0
		k += 1
	var h := base - r.position.y
	if h > 140.0:
		var ly := r.position.y + h * rng.randf_range(0.3, 0.45)
		sk.rect(Rect2(r.position.x - 3, ly, r.size.x + 6, 4), tint.lightened(0.1))
		sk.rect(Rect2(r.position.x, ly + 4, r.size.x, 4), Color(0, 0, 0, 0.18))
	sk.rect(Rect2(r.position.x - 2, base - 16.0, r.size.x + 4, 16.0), tint.darkened(0.18))
	sk.rect(Rect2(r.position.x - 2, base - 16.0, r.size.x + 4, 2.0), tint.lightened(0.06))

## a pitched roof of overlapping tiles: rows across, the joints staggered, the ridge and the eave edged
static func roof(sk: Sketch, left: float, right: float, eave: float, peak: float, col: Color) -> void:
	var mid := (left + right) * 0.5
	sk.poly(PackedVector2Array([Vector2(left, eave), Vector2(right, eave), Vector2(mid, peak)]), col)
	var row := 0
	var y := eave - 7.0
	while y > peak + 6.0:
		var u := (eave - y) / (eave - peak)
		var a := lerpf(left, mid, u)
		var b := lerpf(right, mid, u)
		sk.line(Vector2(a, y), Vector2(b, y), col.darkened(0.3), 1.0)
		var x := a + (5.0 if row % 2 == 0 else 0.0)
		while x < b - 3.0:
			sk.line(Vector2(x, y), Vector2(x, y + 6.0), col.darkened(0.25), 1.0)
			x += 10.0
		y -= 7.0
		row += 1
	sk.line(Vector2(left, eave), Vector2(mid, peak), col.lightened(0.14), 2.0)
	sk.line(Vector2(mid, peak), Vector2(right, eave), col.darkened(0.2), 2.0)
	sk.rect(Rect2(left, eave, right - left, 5.0), Color(0, 0, 0, 0.25))

## a window set in the wall: lintel above, a frame round it, a sill below with the rain's stain under it,
## and, when lit, the cross of its glazing bars
static func window(sk: Sketch, r: Rect2, glass: Color, tint: Color, lit: bool) -> void:
	sk.rect(r, glass)
	sk.frame(r.grow(1.0), tint.darkened(0.35), 2.0)
	if lit:
		sk.line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), tint.darkened(0.3), 1.0)
		sk.line(Vector2(r.position.x, r.position.y + r.size.y * 0.45), Vector2(r.end.x, r.position.y + r.size.y * 0.45), tint.darkened(0.3), 1.0)
	sk.rect(Rect2(r.position.x - 3, r.position.y - 5, r.size.x + 6, 3), tint.lightened(0.08))
	sk.rect(Rect2(r.position.x - 3, r.end.y + 2, r.size.x + 6, 3), tint.lightened(0.12))
	sk.rect(Rect2(r.position.x + 1, r.end.y + 5, r.size.x - 2, 16), Color(0, 0, 0, 0.1))
