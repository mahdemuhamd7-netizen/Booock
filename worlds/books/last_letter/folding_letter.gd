class_name FoldingLetter
extends SideRoom
## A sheet of the last letter, as tall as a wall, with places to stand on it. Pulling a ribbon shuts a pleat of it:
## the columns between its two creases are gone, and what stood on either side of them meets. Two pleats with a
## column in common cannot both be shut. A line torn in two is read where its halves meet, and wet ink inside a
## pleat prints itself on the pleat's other half (tools/find_folded_letter.cpp).

const CELL := 100.0
const ROW := 120.0
const LEFT := 140.0
const STEP_UP := 60.0
const EYE := -192.0                     ## how high over the ground the middle of the view is
const TOP := -404.0                     ## the sheet's upper edge
const OUT := Vector2i(-9, -9)
const INK := Sleepers.INK
const PAPER_ := Color(0.98, 0.9, 0.74)
const WET := Color(0.13, 0.1, 0.22)
const WAX := [Color(0.76, 0.2, 0.2), Color(0.24, 0.42, 0.62), Color(0.32, 0.52, 0.28)]

@export var topic := ""
@export_multiline var map := ""
@export var page_key := ""              ## a hidden page over the sheet, and the column it is in
@export var page_column := 0
var cols := 0
var boards: Array = []                  ## by row, from the ground up: # a board, ~ one of wet ink
var pleats: Array[Vector2i] = []        ## the first column of each, and the one after its last
var things := {}                        ## by cell: [what, which]
var walls := {}                         ## by the cell on its left
var closed: Array[bool] = []
var printed: Array[bool] = []           ## by pleat: its wet ink has come off on its other half
var lines := {}                         ## the halves: by line, [left cell, right cell]
var read := {}
var cell := OUT                         ## (column, row) he stands in; the row is -1 in the air
var wide: Array[float] = []             ## how much of each column is left, while a pleat shuts or opens
var gate_x := 0.0
var _cols: Array[Node2D] = []
var _shapes := {}                       ## by cell
var _solid := {}                        ## by cell: a wall, or a step
var _spots := {}
var _edge := StaticBody2D.new()         ## the sheet's far edge: there is no way past it until all is read
var _end: CollisionShape2D
var _held := NAN                        ## where in his column he stood when the paper began to move
var _here := 0.0

func _build() -> void:
	gaze = 128.0
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		match w[0]:
			"grid": cols = int(w[1])
			"pleat": pleats.append(Vector2i(int(w[1]), int(w[2])))
			"row": boards.push_front(w[1])
			"wall": walls[Vector2i(int(w[2]), int(w[1]))] = true
			_:
				var c := Vector2i(int(w[2]), int(w[1]))
				things[c] = [w[0], int(w[3])]
				if w[0] in ["left", "right"]:
					var both: Array = lines.get_or_add(int(w[3]), [OUT, OUT])
					both[0 if w[0] == "left" else 1] = c
	closed.resize(pleats.size())
	printed.resize(pleats.size())
	gate_x = LEFT + cols * CELL
	length = maxf(length, gate_x + 60.0)
	if topic != "":
		guide(topic, 40.0)
	for c in cols:
		wide.append(1.0)
		var n := Node2D.new()
		add_child(n)
		_cols.append(n)
		for r in range(1, boards.size()):       # an empty place gets its board too: ink may be printed there
			_shapes[Vector2i(c, r)] = box(_body(n), Rect2(0, -ROW * r, CELL, 12), true)
	for c: Vector2i in walls:
		_solid[c] = box(_body(_cols[c.x]), _bar(c))
	for c: Vector2i in things:
		var p := Vector2(CELL * 0.5, -ROW * c.y)
		match things[c][0]:
			"step": _solid[c] = box(_body(_cols[c.x]), Rect2(p.x - 28, p.y - STEP_UP, 56, 10), true)
			"tab": _spots[c] = spot(p, "اطوِ الورقة", func(): fold(things[c][1]), 40.0)
			"left": _spots[c] = spot(p + Vector2(20, 0), "اقرأ السطر", func(): _read(things[c][1]), 56.0)
		if _spots.has(c):
			_spots[c].reach_up = 50.0
			_spots[c].reparent(_cols[c.x], false)
	box(_body(self), Rect2(LEFT - 20, -800, 20, 800 - ROW - 4))
	add_child(_edge)
	_end = box(_edge, Rect2(0, -800, 20, 800))
	if page_key != "" and not ProgressManager.has(world.book_id, "items", page_key):
		var p := Pickup.new()
		p.key = page_key
		p.position = Vector2(CELL * 0.5, -ROW * 2 - 84)
		_cols[page_column].add_child(p)
	if is_solved():
		settle()
	_lay()
	_stand()

func _body(on: Node2D) -> StaticBody2D:
	var b := StaticBody2D.new()
	on.add_child(b)
	return b

func _bar(c: Vector2i) -> Rect2:
	var tall := ROW - 12.0 if c.y + 1 < boards.size() else 440.0
	return Rect2(CELL - 7, -ROW * c.y - tall, 14, tall)

## the middle of a cell's floor, wherever the folds have brought it
func foot(c: Vector2i) -> Vector2:
	return Vector2(_cols[c.x].position.x + CELL * 0.5, -ROW * c.y)

func hidden(c: int, folds := closed) -> bool:
	return range(pleats.size()).any(func(k): return folds[k] and c >= pleats[k].x and c < pleats[k].y)

func bears(c: Vector2i) -> bool:
	return boards[c.y][c.x] != "." or stained(c)

## printed on here from the wet ink across the pleat
func stained(c: Vector2i) -> bool:
	return range(pleats.size()).any(func(k): return printed[k] and c.x >= pleats[k].x and c.x < pleats[k].y and boards[c.y][pleats[k].x + pleats[k].y - 1 - c.x] == "~")

func settle() -> void:
	for l: int in lines:
		read[l] = true
	printed.fill(true)
	closed.fill(false)

func moving() -> bool:
	return not is_nan(_held)

func fold(k: int) -> void:
	if moving() or cell.x < 0 or cell.x >= cols:
		return
	closed[k] = not closed[k]
	if closed[k]:
		printed[k] = true
		for q in pleats.size():
			if q != k and pleats[q].x < pleats[k].y and pleats[k].x < pleats[q].y:
				closed[q] = false
	_start()

func _start() -> void:
	Sound.play(&"page", world.wanderer.global_position, 0.1)
	_held = at().x - _cols[clampi(cell.x, 0, cols - 1)].position.x
	world.wanderer.frozen = true
	_stand()

func _lay() -> void:
	var x := LEFT
	for c in cols:
		_cols[c].position.x = x
		x += CELL * wide[c]
	_edge.position.x = x

func _stand() -> void:
	for c: Vector2i in _shapes:
		_shapes[c].set_deferred("disabled", hidden(c.x) or wide[c.x] < 1.0 or not bears(c))
	for c: Vector2i in _solid:
		_solid[c].set_deferred("disabled", hidden(c.x) or wide[c.x] < 1.0 or (walls.has(c) and is_solved()))
	for c in cols:
		_cols[c].visible = not hidden(c)
		for p in _cols[c].get_children():
			if p is Pickup:
				p.set_deferred("monitoring", not hidden(c))
	_end.set_deferred("disabled", is_solved())

## the two halves of a line, brought side by side
func met(l: int) -> bool:
	var a: Vector2i = lines[l][0]
	var b: Vector2i = lines[l][1]
	if hidden(a.x) or hidden(b.x) or a.y != b.y or a.x > b.x:
		return false
	return range(a.x + 1, b.x).all(func(c): return hidden(c))

func _read(l: int) -> void:
	if read.has(l) or not met(l) or moving():
		return
	read[l] = true
	Sound.play(&"quill", global_position + foot(lines[l][0]))
	if read.size() == lines.size():
		solve()
		settle()
		_start()
		world.call("opened", self)

func _tread() -> void:
	if not world.wanderer.is_on_floor():
		return
	var p := at()
	var r := roundi(-p.y / ROW)
	var c := -1
	for i in cols:
		if wide[i] >= 1.0 and p.x >= _cols[i].position.x and p.x < _cols[i].position.x + CELL:
			c = i
	cell = Vector2i(c, r if absf(p.y + r * ROW) < 6.0 else -1)

func _tick(delta: float) -> void:
	if moving():
		var still := true
		for c in cols:
			var to := 0.0 if hidden(c) else 1.0
			wide[c] = move_toward(wide[c], to, delta * 2.4)
			still = still and wide[c] == to
		_lay()
		world.wanderer.global_position.x = global_position.x + _cols[clampi(cell.x, 0, cols - 1)].position.x + _held
		if still:
			_held = NAN
			world.wanderer.frozen = world.call("talking")
			_stand()
	if not _inside:
		if cell != OUT:
			cell = OUT
			_here = 0.0
			queue_redraw()
		return
	_here += delta
	if _here > 0.6:                      # the view holds still, the whole sheet in it, however high he climbs
		var cam := world.wanderer.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)
	if not moving():
		_tread()
	for c: Vector2i in _spots:
		var k: int = things[c][1]
		if things[c][0] == "tab":
			_spots[c].enabled = not moving() and not hidden(c.x) and not (c.x >= pleats[k].x and c.x < pleats[k].y)
			_spots[c].prompt = "افرد الورقة" if closed[k] else "اطوِ الورقة"
		else:
			_spots[c].enabled = not moving() and not read.has(k) and met(k)

func _draw() -> void:
	_paint()

func _paint() -> void:
	for c in cols:
		if wide[c] > 0.02:
			_column(c)
	for k in pleats.size():                 # where a pleat is shut, its ribbon's mark on the seam
		if closed[k]:
			var x: float = _cols[pleats[k].x].position.x
			draw_line(Vector2(x, TOP), Vector2(x, 0), Color(Sleepers.HUES[k].darkened(0.25), 0.9), 4.0)
			draw_line(Vector2(x + 4, TOP), Vector2(x + 4, 0), Color(INK, 0.35), 4.0)
			Sleepers.mark(self, k, Vector2(x, TOP + 16 + 26 * k), 9.0)
	for l: int in lines:
		for s in 2:
			_half(l, s)
	for c: Vector2i in things:
		if things[c][0] == "tab" and wide[c.x] > 0.5:
			var p := foot(c)
			var near: bool = _spots[c].highlighted
			SoftGlow.paint(self, p + Vector2(0, -40), 56.0, Color(1.0, 0.85, 0.5, 0.55 if near else 0.0))
			Painted.stand(self, Painted.of(LastLetter.ART, "ribbon"), p + Vector2(0, 2), 74.0)
			Sleepers.marks(self, [things[c][1]], p + Vector2(0, -84), 8.5)
	Painted.slab(self, Rect2(LEFT - 20, -800, 20, 800 - ROW - 4), Color(0.6, 0.36, 0.32))
	var up := 800.0 * (1.0 - joined)
	Painted.slab(self, Rect2(_edge.position.x if not is_solved() else gate_x, -up, 20, up), Color(0.6, 0.36, 0.32))
	if _inside:
		var cam := world.wanderer.get_node("Camera") as Camera2D
		_plan(cam.get_screen_center_position() - global_position + Vector2(0, -350))

func _column(c: int) -> void:
	var w := wide[c]
	var x := _cols[c].position.x
	draw_set_transform(Vector2(x, 0), 0.0, Vector2(w, 1.0))
	var dim := 1.0 - 0.45 * (1.0 - w) * (1.0 if c % 2 == 0 else 0.6)
	draw_rect(Rect2(0, TOP, CELL, -TOP), Color(PAPER_.r * dim, PAPER_.g * dim, PAPER_.b * dim, 0.72))
	for i in 11:                            # the writing, too faint to read
		var y := TOP + 40 + i * 33
		draw_polyline(PackedVector2Array([Vector2(4, y), Vector2(28, y + 2 * sin(c + i * 2.0)), Vector2(56, y - 2), Vector2(96 - 22 * float((c * 7 + i * 3) % 5 == 0), y + 1)]), Color(0.45, 0.28, 0.3, 0.16), 2.0)
	for k in pleats.size():                 # the pleats, each with its band along the top
		if c >= pleats[k].x and c < pleats[k].y:
			var hue: Color = Sleepers.HUES[k]
			var y := TOP + 10 + 26 * k
			draw_rect(Rect2(0, y, CELL, 12), Color(hue, 0.85))
			draw_rect(Rect2(0, TOP, CELL, -TOP), Color(hue, 0.07))
			if (c - pleats[k].x) * 2 + 1 == pleats[k].y - pleats[k].x or (c - pleats[k].x) * 2 == pleats[k].y - pleats[k].x:
				Sleepers.mark(self, k, Vector2(0 if (pleats[k].y - pleats[k].x) % 2 == 0 else 50, y + 6), 10.0)
			for s: int in [pleats[k].x, pleats[k].y - 1]:
				if s == c:
					var cx := 1.5 if c == pleats[k].x else CELL - 1.5
					for j in int((-y - 12) / 32.0):
						draw_line(Vector2(cx, y + 12 + j * 32), Vector2(cx, y + 28 + j * 32), Color(hue.darkened(0.15), 0.9), 3.0)
	for r in range(1, boards.size()):
		var p := Vector2(0, -ROW * r)
		var kind: String = boards[r][c]
		if kind == "#":
			draw_texture_rect(Painted.of(LastLetter.ART, "board"), Rect2(p, Vector2(CELL, 16)), false)
			Painted.edge(self, p, CELL)
		elif kind == "~":
			_ink(p, 1.0, c)
		elif stained(Vector2i(c, r)):
			_ink(p, 0.0, c)
	for r in boards.size():
		if walls.has(Vector2i(c, r)) and not is_solved():
			var b := _bar(Vector2i(c, r))
			draw_rect(b.grow(2), INK)
			draw_rect(b, Color(0.95, 0.85, 0.68))
			var y := b.position.y + 2
			while y < b.end.y - 9:
				draw_colored_polygon(PackedVector2Array([Vector2(b.position.x, y + 6), Vector2(b.end.x, y), Vector2(b.end.x, y + 7), Vector2(b.position.x, y + 13)]), Color(0.76, 0.28, 0.24) if int(y / 16.0) % 2 == 0 else Color(0.26, 0.42, 0.52))
				y += 16.0
		if things.has(Vector2i(c, r)) and things[Vector2i(c, r)][0] == "step":
			var p := Vector2(CELL * 0.5, -ROW * r)
			for s: float in [-18.0, 18.0]:
				draw_line(p + Vector2(s, -STEP_UP + 10), p + Vector2(s, -STEP_UP - 48), Color(0.36, 0.2, 0.2, 0.6), 2.0)
			Painted.slab(self, Rect2(p.x - 28, p.y - STEP_UP, 56, 10), Color(0.82, 0.6, 0.42))
			Painted.edge(self, p + Vector2(-28, -STEP_UP), 56)
	draw_set_transform(Vector2.ZERO)

## a stroke of ink thick enough to stand on: wet it shines and drips, printed it is paler and dry
func _ink(p: Vector2, wet: float, c: int) -> void:
	var col := WET if wet > 0.0 else Color(0.36, 0.28, 0.46)
	draw_colored_polygon(PackedVector2Array([p, p + Vector2(CELL, 0), p + Vector2(CELL, 10), p + Vector2(76, 13), p + Vector2(48, 10), p + Vector2(22, 14), p + Vector2(0, 11)]), col)
	draw_line(p, p + Vector2(CELL, 0), INK, 2.0)
	if wet > 0.0:
		draw_line(p + Vector2(8, 4), p + Vector2(70, 4), Color(0.62, 0.62, 0.9, 0.8), 2.5)
		for k in 3:
			var drop := 9.0 + 9.0 * (0.5 + 0.5 * sin(_t * 1.1 + k * 2.1 + c))
			draw_line(p + Vector2(20 + k * 30, 9), p + Vector2(20 + k * 30, 9 + drop), col, 4.0)
			draw_circle(p + Vector2(20 + k * 30, 10 + drop), 3.4, col)

## half a line of the letter with half a seal at its torn end
func _half(l: int, s: int) -> void:
	var c: Vector2i = lines[l][s]
	if wide[c.x] < 0.5:
		return
	var way := 1.0 if s == 0 else -1.0       # which side its torn end is on
	var tear := foot(c) + Vector2(50.0 * way, -66)
	var there := read.has(l)
	var here := met(l) and not moving()
	if here or there:
		SoftGlow.paint(self, tear, 84.0, Color(1.0, 0.84, 0.5, 0.75 if here else 0.4))
	var pts := PackedVector2Array([tear + Vector2(-84 * way, -30), tear + Vector2(-2 * way, -30)])
	for k in 5:
		pts.append(tear + Vector2((-2.0 if k % 2 == 0 else -8.0) * way, -18 + k * 12))
	pts.append(tear + Vector2(-84 * way, 30))
	draw_colored_polygon(pts, Color(1.0, 0.95, 0.82) if not there else Color(1.0, 0.86, 0.56))
	pts.append(pts[0])
	draw_polyline(pts, INK, 2.0, true)
	for k in 3:
		draw_line(tear + Vector2(-76 * way, -16 + k * 14), tear + Vector2((-28 - 4 * (k % 2)) * way, -16 + k * 14), Color(0.24, 0.15, 0.2), 2.5)
	var arc := PackedVector2Array()
	for k in 13:
		arc.append(tear + Vector2(-way * sin(k * PI / 12) * 17.0, -cos(k * PI / 12) * 17.0))
	draw_colored_polygon(arc, WAX[l])
	arc.append(arc[0])
	draw_polyline(arc, INK, 1.8, true)
	for k in l + 1:                          # and told apart by strokes as well as by colour
		draw_line(tear + Vector2(-3 * way, (k - l * 0.5) * 8.0), tear + Vector2(-11 * way, (k - l * 0.5) * 8.0), Color(1, 0.93, 0.8), 2.5)

## the sheet laid flat, small, over it all: what each pleat hides, and where he is
func _plan(middle: Vector2) -> void:
	draw_set_transform(middle, 0.0, Vector2(1.4, 1.4))
	var o := Vector2(-cols * 9.0, 8)
	var tall := 44.0 + pleats.size() * 9.0
	draw_rect(Rect2(o + Vector2(-8, -6), Vector2(cols * 18 + 16, tall + 6)), Color(PAPER_, 0.95))
	draw_rect(Rect2(o + Vector2(-8, -6), Vector2(cols * 18 + 16, tall + 6)), INK, false, 2.0)
	var low := o + Vector2(0, tall - 6)
	for c in cols:
		var gone := hidden(c)
		if gone:
			draw_rect(Rect2(low + Vector2(c * 18, -36), Vector2(18, 38)), Color(INK, 0.28))
		for r in boards.size():
			if r == 0 or bears(Vector2i(c, r)):
				draw_line(low + Vector2(c * 18 + 1, -r * 12), low + Vector2(c * 18 + 17, -r * 12), WET if r > 0 and boards[r][c] != "#" else Color(0.55, 0.3, 0.25), 2.5)
			if walls.has(Vector2i(c, r)) and not is_solved():
				draw_line(low + Vector2(c * 18 + 18, -r * 12), low + Vector2(c * 18 + 18, -r * 12 - 11), Color(0.76, 0.28, 0.24), 2.5)
	for k in pleats.size():
		var a := o + Vector2(pleats[k].x * 18, k * 9.0)
		var b := o + Vector2(pleats[k].y * 18, k * 9.0)
		draw_line(a + Vector2(1, 0), b - Vector2(1, 0), Color(Sleepers.HUES[k], 1.0), 6.0 if closed[k] else 2.5)
		draw_line(a + Vector2(1, -3), a + Vector2(1, 5), Sleepers.HUES[k].darkened(0.2), 2.0)
		draw_line(b + Vector2(-1, -3), b + Vector2(-1, 5), Sleepers.HUES[k].darkened(0.2), 2.0)
	for l: int in lines:
		for s in 2:
			var c: Vector2i = lines[l][s]
			draw_rect(Rect2(low + Vector2(c.x * 18 + (11 if s == 0 else 1), -c.y * 12 - 9), Vector2(6, 7)), WAX[l])
	if cell.x >= 0 and cell.x < cols:
		var p := low + Vector2((cell.x + 0.5) * 18, clampf(at().y / ROW, -2.4, 0.0) * 12 - 6)
		draw_circle(p, 5.0, INK)
		draw_circle(p, 2.5, Color(1.0, 0.8, 0.4))
	draw_set_transform(Vector2.ZERO)
