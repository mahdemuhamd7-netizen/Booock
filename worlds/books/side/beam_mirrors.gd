extends SideRoom
## The way round the statue's floor: one beam, and mirrors to bring it to the lighthouse drawn on the wall. Only a
## mirror the beam reaches can be turned, and the one the beam comes to next turns with it. Thirteen turns at the
## fewest, six of them back at a mirror already turned (tools/find_mirrors.cpp).

const BOARD := ["..#......", "..#.\\/\\..", "\\./../\\..", ".#....\\#.", "\\./.\\..#."]
const IN := 4
const OUT := 1
const ANSWER := [36, 18, 20, 20, 20, 40, 13, 14, 14, 14, 24, 24, 24]
const W := 9
const CELL := 58.0
const CORNER := Vector2(420, -396)
const SPOTS := [300.0, 560.0, 700.0]
var turned := {}                          # the mirrors that stand the other way, by cell
var chosen := 0                           ## the cell of the mirror his hand is on
var _seen := {}
var _pull := [0.0, 0.0, 0.0]

func _build() -> void:
	guide("mirrors", 150.0)
	spot(Vector2(SPOTS[0], 0), "أرجع المرايا", func(): again(), 34.0)
	spot(Vector2(SPOTS[1], 0), "المرآة التالية", func(): next(), 40.0)
	spot(Vector2(SPOTS[2], 0), "أدر المرآة", func(): turn(), 40.0)
	if is_solved():
		for c: int in ANSWER:
			_flip(c)
	else:
		chosen = reached()[0]

func _mirror(c: int) -> String:
	return BOARD[c / W][c % W]

## the beam as it runs now: the cells it goes through one after another, and whether it comes out where it should
func run() -> Dictionary:
	var at := Vector2i(0, IN)
	var way := Vector2i.RIGHT
	var cells: Array[Vector2i] = [Vector2i(-1, IN)]
	for k in 400:
		cells.append(at)
		if at == Vector2i(W, OUT):
			return {"cells": cells, "home": true}
		if at.x < 0 or at.y < 0 or at.x >= W or at.y >= BOARD.size() or BOARD[at.y][at.x] == "#":
			break
		var c := at.y * W + at.x
		if _mirror(c) in "/\\":
			var slash := (_mirror(c) == "/") != turned.has(c)
			way = Vector2i(-way.y, -way.x) if slash else Vector2i(way.y, way.x)
		at += way
	return {"cells": cells, "home": false}

## the mirrors it comes to, in that order
func reached() -> Array:
	var all := []
	for p: Vector2i in run().cells:
		if p.x >= 0 and p.y >= 0 and p.x < W and p.y < BOARD.size() and BOARD[p.y][p.x] in "/\\":
			all.append(p.y * W + p.x)
	return all

func _flip(c: int) -> void:
	var on := reached()
	var i := on.find(c)
	for m: int in ([c, on[i + 1]] if i + 1 < on.size() and on[i + 1] != c else [c]):
		if turned.has(m):
			turned.erase(m)
		else:
			turned[m] = true

func again() -> void:
	_pull[0] = 1.0
	if is_solved():
		return
	turned.clear()
	chosen = reached()[0]
	Sound.play(&"lever", global_position + Vector2(SPOTS[0], -40))

func next() -> void:
	_pull[1] = 1.0
	Sound.play(&"tap", global_position + Vector2(SPOTS[1], -40), 0.05)
	if not is_solved():
		var on := reached()
		chosen = on[(on.find(chosen) + 1) % on.size()]

func turn() -> void:
	_pull[2] = 1.0
	Sound.play(&"step_wood", global_position + Vector2(SPOTS[2], -40), 0.05)
	if is_solved():
		return
	_flip(chosen)
	if run().home:
		solve()

func _tick(delta: float) -> void:
	for k in 3:
		_pull[k] = move_toward(_pull[k], 0.0, delta * 4.0)
	for c in W * BOARD.size():
		_seen[c] = move_toward(_seen.get(c, 0.0), 1.0 if turned.has(c) else 0.0, delta * 6.0)

func _mid(p: Vector2i) -> Vector2:
	return CORNER + (Vector2(p) + Vector2(0.5, 0.5)) * CELL

func _paint() -> void:
	var board := Rect2(CORNER, Vector2(W, BOARD.size()) * CELL)
	Painted.slab(self, board.grow(12), Color(0.1, 0.17, 0.2))
	for c in W * BOARD.size():
		var p := Vector2i(c % W, c / W)
		var r := Rect2(CORNER + Vector2(p) * CELL, Vector2.ONE * CELL).grow(-1.0)
		if _mirror(c) == "#":
			Painted.tile(self, Painted.of(LastLight.ART, "slab"), r, Color(1.1, 1.1, 1.1))
			draw_rect(r, LastLight.INK, false, 2.0)
		else:
			draw_rect(r, Color(0.05, 0.1, 0.125) if (p.x + p.y) % 2 == 0 else Color(0.065, 0.125, 0.15))
	# where it comes from, and where it is wanted
	var from := _mid(Vector2i(-1, IN)) + Vector2(-14, 0)
	Painted.stand(self, Painted.of(LastLight.ART, "lantern"), from + Vector2(0, 42), 92.0)
	LastLight.flame(self, from + Vector2(0, 6), 0.8)
	var goal := _mid(Vector2i(W, OUT)) + Vector2(44, 52)
	var home: bool = run().home
	if home:
		SoftGlow.paint(self, goal + Vector2(0, -60), 130.0, Color(LastLight.FLAME, 0.6))
	Painted.stand(self, Painted.of(LastLight.ART, "promise0" if home else "promise2"), goal + Vector2(12, 0), 104.0, Color.WHITE if home else Color(0.6, 0.62, 0.66))
	# the beam
	var pts := PackedVector2Array()
	for p: Vector2i in run().cells:
		pts.append(_mid(p))
	pts[-1] -= (pts[-1] - pts[-2]) * (0.5 if not home else 0.15)
	for layer: Array in [[13.0, 0.16], [6.0, 0.4], [2.4, 1.0]]:
		draw_polyline(pts, Color(LastLight.FLAME.lightened(0.5 if layer[0] < 3.0 else 0.1), layer[1]), layer[0], true)
	var on := reached()
	var i := on.find(chosen)
	var with: int = on[i + 1] if i >= 0 and i + 1 < on.size() else -1
	for c in W * BOARD.size():
		if not _mirror(c) in "/\\":
			continue
		var m := _mid(Vector2i(c % W, c / W))
		if not is_solved() and c == chosen:
			SoftGlow.paint(self, m, 44.0, Color(GOLD, 0.5))
			draw_arc(m, 26.0, 0, TAU, 28, GOLD, 3.5, true)
		elif not is_solved() and c == with:      # the one that will turn with it
			for k in 8:
				draw_arc(m, 26.0, TAU * k / 8.0 + _t * 0.4, TAU * (k + 0.55) / 8.0 + _t * 0.4, 5, Color(GOLD, 0.8), 2.0, true)
		var a: float = (-PI * 0.25 if _mirror(c) == "/" else PI * 0.25) + _seen.get(c, 0.0) * PI * 0.5
		draw_set_transform(m, a)
		draw_rect(Rect2(-24, -5, 48, 10), LastLight.INK)
		draw_rect(Rect2(-22, -3.5, 44, 7), Color(0.62, 0.4, 0.25))
		draw_rect(Rect2(-22, -3.5, 44, 2.6), Color(0.86, 0.95, 0.95) if c in on else Color(0.45, 0.58, 0.6))
		draw_circle(Vector2.ZERO, 4.0, Color(0.3, 0.2, 0.13), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
	for k in 3:
		var x: float = SPOTS[k]
		Painted.slab(self, Rect2(x - 4, -56 + _pull[k] * 10.0, 8, 56 - _pull[k] * 10.0), Color(0.5, 0.34, 0.22))
		Painted.slab(self, Rect2(x - 16, -8, 32, 8), Color(0.5, 0.34, 0.22))
		var c := Vector2(x, -64 + _pull[k] * 10.0)
		draw_circle(c, 13.0, LastLight.INK, true, -1.0, true)
		draw_circle(c, 11.0, Color(0.72, 0.47, 0.28), true, -1.0, true)
		match k:
			0: draw_arc(c, 5.5, 0.6, TAU, 14, LastLight.INK, 2.4, true)
			1: draw_colored_polygon(PackedVector2Array([c + Vector2(6, 0), c + Vector2(-4, -6), c + Vector2(-4, 6)]), LastLight.INK)
			_: draw_line(c + Vector2(-5, 5), c + Vector2(5, -5), LastLight.INK, 3.0, true)
