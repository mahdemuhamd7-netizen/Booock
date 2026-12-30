class_name SeaHarbour
extends SideRoom
## A harbour under the turned sea. The sea hangs over it, cut in basins side by side, each filled from the top down to
## its own level. In the air he falls down and stands on floors; in the water he falls up and stands under them.
## A gate on a float is shut while its own basin has water at the gate's row, whichever basin it stands in.
## A tap pours one row of water from one basin into another, and what he stands in may change round him. The way
## opens once every light burns (tools/find_turned_sea.cpp).

const CELL := 100.0
const ROW := 120.0
const LEFT := 140.0
const ROWS := 4
const BED := -ROW * ROWS                ## the bottom of the sea, the highest place there is
const THICK := 12.0
const EYE := -192.0
const OUT := Vector2i(-9, -9)
const INK := Sleepers.INK
const SEA := Color(0.16, 0.5, 0.62)
const FOAM := Color(0.84, 0.97, 0.96)

@export var topic := ""
@export_multiline var map := ""
@export var page_key := ""              ## a hidden page close under the sea's bed, and the column it is in
@export var page_column := 0
var cols := 12
var level: Array[int] = []              ## by basin: the lowest row with water in it, ROWS for none
var boards: Array = []                  ## by row: # a floor
var things := {}                        ## by cell: [what, under the ceiling, from, into]
var walls := {}
var floats := {}                        ## by the cell on its left: the basin its float lies in
var _gates := {}
var _lift := {}                         ## how far each is seen drawn aside
var lit := {}
var cell := OUT                         ## (column, row) he stands in
var gate_x := 0.0
var _floors: Array[CollisionShape2D] = []
var _rungs: Array[CollisionShape2D] = []
var _spots := {}
var _gate: CollisionShape2D
var _face: Array[float] = []            ## where each basin's water is seen to end
var _dry := 0.0                         ## a tap that could not pour shakes
var _here := 0.0

func _build() -> void:
	gaze = 128.0
	boards.append("############")
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		match w[0]:
			"levels":
				for q in w.slice(1):
					level.append(int(q))
			"row": boards.insert(1, w[1])
			"wall": walls[Vector2i(int(w[2]), int(w[1]))] = true
			"float": floats[Vector2i(int(w[2]), int(w[1]))] = int(w[3])
			_: things[Vector2i(int(w[2]), int(w[1]))] = [w[0], w[3] == "1", int(w[4]) if w.size() > 4 else 0, int(w[5]) if w.size() > 5 else 0]
	for l in level:
		_face.append(face(l))
	gate_x = LEFT + cols * CELL
	length = maxf(length, gate_x + 60.0)
	if topic != "":
		guide(topic, 40.0)
	if topic == "sea_turned":
		guide("sea_pour", 100.0)
	for r in range(1, ROWS):
		for c in cols:
			if boards[r][c] == "#":
				_floors.append(box(_body(), Rect2(LEFT + c * CELL, -ROW * r, CELL, THICK)))
	box(_body(), Rect2(LEFT, BED - 400, cols * CELL, 400 + THICK))
	for c: Vector2i in walls:
		box(_body(), Rect2(LEFT + (c.x + 1) * CELL - 5, -ROW * (c.y + 1), 10, ROW))
	for c: Vector2i in floats:
		_gates[c] = box(_body(), Rect2(LEFT + (c.x + 1) * CELL - 5, -ROW * (c.y + 1), 10, ROW))
		_lift[c] = 0.0 if barred(c) else 1.0
	for c: Vector2i in things:
		var t: Array = things[c]
		_spots[c] = spot(foot(c, t[1]), "افتح الصنبور" if t[0] == "tap" else "أوقد الضوء", func(): pour(c) if t[0] == "tap" else _light(c), 36.0)
		_spots[c].reach_up = 40.0
	box(_body(), Rect2(LEFT - 20, -800, 20, 800 - ROW - 4))
	_gate = box(_body(), Rect2(gate_x, -800, 20, 800))
	if page_key != "" and not ProgressManager.has(world.book_id, "items", page_key):
		var p := Pickup.new()
		p.key = page_key
		p.position = foot(Vector2i(page_column, ROWS - 1), false) + Vector2(0, -58)
		add_child(p)
		for k in range(1, 7):            # shells to climb by once the sea has drawn back, so it can still be reached
			_rungs.append(box(_body(), Rect2(p.position.x - 30, -ROW * 0.5 * k, 60, 8), true))
	if is_solved():
		settle()
		for z in level.size():
			_face[z] = face(ROWS)
	_open()

func _body() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

## where the water of a basin ends when it stands at a level
func face(l: int) -> float:
	return -ROW * l + THICK * 0.5

## the middle of a cell, on its floor or under its ceiling
func foot(c: Vector2i, under := false) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * CELL, -ROW * (c.y + 1) + THICK if under else -ROW * c.y)

func basin(x: float) -> int:
	return floori((x - LEFT) / (cols * CELL) * level.size())

func wet(p: Vector2) -> bool:
	return p.x > LEFT and p.x < gate_x and p.y > BED and p.y < face(level[basin(p.x)])

func barred(c: Vector2i) -> bool:
	return not is_solved() and level[floats[c]] <= c.y

func settle() -> void:
	level.fill(ROWS)
	for c: Vector2i in things:
		if things[c][0] == "light":
			lit[c] = true

func _open() -> void:
	for f in _floors:
		f.set_deferred("one_way_collision", is_solved())
	for f in _rungs:
		f.set_deferred("disabled", not is_solved())
	for c: Vector2i in _gates:
		_gates[c].set_deferred("disabled", not barred(c))
	_gate.set_deferred("disabled", is_solved())

func pour(c: Vector2i) -> void:
	var a: int = things[c][2]
	var b: int = things[c][3]
	if is_solved() or level[a] >= ROWS or level[b] <= 0:
		_dry = 1.0
		Sound.play(&"tap", world.wanderer.global_position, 0.05)
		return
	level[a] += 1
	level[b] -= 1
	_open()
	Sound.play(&"ink", world.wanderer.global_position, 0.1)

func _light(c: Vector2i) -> void:
	if lit.has(c):
		return
	lit[c] = true
	Sound.play(&"lantern", global_position + _spots[c].position)
	if things.keys().all(func(k): return things[k][0] != "light" or lit.has(k)):
		solve()
		settle()
		_open()
		world.call("opened", self)

func _tick(delta: float) -> void:
	_dry = maxf(0.0, _dry - delta * 3.0)
	for z in level.size():
		_face[z] = move_toward(_face[z], face(level[z]), delta * maxf(420.0, absf(face(level[z]) - _face[z]) * 5.0))
	for c: Vector2i in floats:
		_lift[c] = move_toward(_lift[c], 0.0 if barred(c) else 1.0, delta * 5.0)
	var w := world.wanderer
	if not _inside:
		if cell != OUT:
			cell = OUT
			_here = 0.0
			w.turn_over(false)
			queue_redraw()
		return
	_here += delta
	var p := at()
	w.turn_over(wet(p - Vector2(0, Wanderer.TALL * 0.5 * w.fall)))
	if _here > 0.6:                      # the view holds still, the whole harbour in it
		var cam := w.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)
	if w.is_on_floor():
		p = at()
		cell = Vector2i(floori((p.x - LEFT) / CELL), roundi(-p.y / ROW) if w.fall > 0 else roundi((THICK - p.y) / ROW) - 1)
	elif cell == OUT:
		cell = Vector2i(-1, 0)
	for c: Vector2i in _spots:
		_spots[c].enabled = not is_solved() and things[c][1] == (w.fall < 0) and (things[c][0] == "tap" or not lit.has(c))

func _draw() -> void:
	draw_rect(Rect2(LEFT, BED, cols * CELL, -BED), Color(0.06, 0.08, 0.17, 0.64))
	for z in level.size():
		_water(z)
	for k in _rungs.size():
		if joined > 0.0:
			var r := Rect2(foot(Vector2i(page_column, 0)) + Vector2(-30, -ROW * 0.5 * (k + 1)), Vector2(60, 9))
			Painted.slab(self, r, Color(0.96, 0.82, 0.74, joined))
	for r in range(1, ROWS):
		for c in cols:
			if boards[r][c] == "#":
				_board(Vector2(LEFT + c * CELL, -ROW * r))
	draw_texture_rect_region(Painted.of(TurnedSea.ART, "bed"), Rect2(LEFT, BED - 128 + THICK, cols * CELL, 128), Rect2(0, 0, cols * CELL * 2, 256))
	for z in level.size():                # each basin's own mark on the bed over it
		_mark(z, Vector2(LEFT + (z + 0.5) * cols * CELL / level.size(), BED - 14), 9.0)
	for c: Vector2i in walls:
		Painted.slab(self, Rect2(LEFT + (c.x + 1) * CELL - 6, -ROW * (c.y + 1) + (THICK if boards_over(c) else 0.0), 12, ROW - (THICK if boards_over(c) else 0.0)), Color(0.86, 0.62, 0.56))
	for c: Vector2i in floats:
		_float(c)
	for c: Vector2i in things:
		_thing(c)
	Painted.slab(self, Rect2(LEFT - 20, -800, 20, 800 - ROW - 4), Color(0.62, 0.46, 0.46))
	var up := 800.0 * (1.0 - joined)
	Painted.slab(self, Rect2(gate_x, -up, 20, up), Color(0.62, 0.46, 0.46))

## a gate on a float: slats of its basin's own colour, a ball riding on that basin's water, and its mark on both
func _float(c: Vector2i) -> void:
	var z: int = floats[c]
	var hue: Color = Sleepers.HUES[z]
	var top := -ROW * (c.y + 1) + THICK
	var r := Rect2(LEFT + (c.x + 1) * CELL - 7, top, 14, ROW - THICK)
	var h: float = r.size.y * (1.0 - _lift[c])
	for s: float in [r.position.x, r.end.x]:
		draw_line(Vector2(s, top), Vector2(s, r.end.y), Color(hue.lightened(0.3), 0.7), 1.5)
	if h > 3.0:
		draw_rect(Rect2(r.position, Vector2(14, h)), hue.darkened(0.2))
		for y in range(8, int(h), 14):
			draw_line(r.position + Vector2(0, y), r.position + Vector2(14, y), INK, 2.0)
		draw_rect(Rect2(r.position, Vector2(14, h)), INK, false, 2.0)
	_mark(z, Vector2(r.position.x + 7, top + 40), 6.5)
	var b := Vector2(LEFT + (z + 0.5) * cols * CELL / level.size() + 26, _face[z] + 3.0 * sin(_t * 2.0))
	draw_line(Vector2(b.x, BED + THICK), b, Color(INK, 0.55), 1.5)
	draw_circle(b, 10.0, INK)
	draw_circle(b, 8.0, hue.lightened(0.15))
	draw_line(b + Vector2(-8, 0), b + Vector2(8, 0), Sleepers.PALE, 3.0)

func boards_over(c: Vector2i) -> bool:
	return c.y + 1 >= ROWS or boards[c.y + 1][c.x] == "#"

func _board(p: Vector2) -> void:
	draw_texture_rect(Painted.of(TurnedSea.ART, "deck"), Rect2(p, Vector2(CELL, THICK)), false)
	draw_line(p, p + Vector2(CELL, 0), Color(1, 0.94, 0.82, 0.9), 2.0)
	draw_line(p + Vector2(0, THICK), p + Vector2(CELL, THICK), Color(0.7, 0.95, 0.96, 0.8), 2.0)

func _water(z: int) -> void:
	var wide := cols * CELL / level.size()
	var x := LEFT + z * wide
	var y: float = _face[z]
	if y <= BED + THICK:
		return
	var pts := PackedVector2Array([Vector2(x, BED), Vector2(x + wide, BED)])
	var edge := PackedVector2Array()
	for k in 25:                          # its face hangs down in waves
		var q := wide * (1.0 - k / 24.0)
		edge.append(Vector2(x + q, y - 5.0 + 4.0 * sin((x + q) * 0.045 + _t * 2.2) + 2.0 * sin((x + q) * 0.11 - _t * 3.0)))
	pts.append_array(edge)
	draw_colored_polygon(pts, Color(SEA, 0.5))
	for k in 3:                           # light coming through it in slants
		var s := x + fposmod(k * wide / 3.0 + _t * 9.0, wide - 60.0)
		draw_colored_polygon(PackedVector2Array([Vector2(s, BED), Vector2(s + 34, BED), Vector2(s + 60, y - 10), Vector2(s + 12, y - 10)]), Color(FOAM, 0.07))
	draw_polyline(edge, Color(FOAM, 0.95), 4.0, true)
	for s: float in [0.0, wide]:
		draw_line(Vector2(x + s, BED), Vector2(x + s, y - 5), Color(FOAM, 0.45), 2.0)
	for k in int(wide / 40.0):            # bubbles, that fall up like everything else in it
		var high := y - BED
		draw_arc(Vector2(x + 20 + k * 40 + 6 * sin(_t + k), y - fposmod(_t * (26 + k * 7 % 20) + k * 83, high)), 2.0 + k % 3, 0, TAU, 10, Color(FOAM, 0.55), 1.4, true)

func _mark(z: int, p: Vector2, r: float) -> void:
	draw_circle(p, r * 1.75, Sleepers.PALE)
	draw_arc(p, r * 1.75, 0, TAU, 20, INK, 1.5, true)
	Sleepers.mark(self, z, p, r)

func _thing(c: Vector2i) -> void:
	var t: Array = things[c]
	var p := foot(c, t[1])
	var s := -1.0 if t[1] else 1.0
	var near: bool = _spots[c].highlighted
	SoftGlow.paint(self, p + Vector2(0, -34 * s), 60.0, Color(1.0, 0.9, 0.66, 0.6 if near or lit.has(c) else 0.0))
	draw_set_transform(p + Vector2(3.0 * sin(_t * 60.0) * _dry if near else 0.0, 0), 0.0, Vector2(1, s))
	if t[0] == "tap":
		Painted.stand(self, Painted.of(TurnedSea.ART, "tap"), Vector2(0, 2), 52.0)
	else:
		Painted.stand(self, Painted.of(TurnedSea.ART, "lamp_lit" if lit.has(c) else "lamp"), Vector2(0, 2), 56.0)
	draw_set_transform(Vector2.ZERO)
	if t[0] == "tap":
		var q := p + Vector2(0, -70 * s)
		draw_rect(Rect2(q - Vector2(36, 13), Vector2(72, 26)), Color(Sleepers.PALE, 0.95))
		draw_rect(Rect2(q - Vector2(36, 13), Vector2(72, 26)), INK, false, 1.5)
		Sleepers.mark(self, t[2], q + Vector2(-23, 0), 7.0)
		draw_colored_polygon(PackedVector2Array([q + Vector2(-7, -6), q + Vector2(7, 0), q + Vector2(-7, 6)]), INK)
		Sleepers.mark(self, t[3], q + Vector2(23, 0), 7.0)
