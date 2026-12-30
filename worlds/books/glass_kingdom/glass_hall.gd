class_name GlassHall
extends SideRoom
## A hall of the glass kingdom. Lamps of red, green and blue hang on rails over it and shine straight down. A pane is
## there only while every colour it is made of reaches it: lying it bears him, upright it bars him, and it lets
## through its own colours alone. Dark glass is there only while no light at all is on it. Light that does not complete it passes as if it were not there. A crank sends one
## lamp to its next stop, and a record is read in light of just its own colour (tools/find_glass_hall.cpp).

const CELL := 100.0
const ROW := 120.0
const LEFT := 140.0
const STEP_UP := 60.0
const EYE := -192.0                     ## how high over the ground the middle of the view is
const RAIL := -500.0
const OUT := Vector2i(-9, -9)
const INK := Sleepers.INK
const ALL_ := 7
## by set of colours: 1 red, 2 green, 4 blue
const LIGHTS := [Color(0, 0, 0, 0), Color(1.0, 0.32, 0.28), Color(0.36, 0.86, 0.36), Color(1.0, 0.84, 0.3), Color(0.32, 0.48, 1.0), Color(0.96, 0.42, 0.92), Color(0.32, 0.9, 0.96), Color(1.0, 1.0, 0.95)]

@export var topic := ""
@export_multiline var map := ""
@export var page_key := ""              ## a hidden page over the hall, and the column it is in
@export var page_column := 0
var cols := 0
var boards: Array = []                  ## by row, from the ground up: # a grating, a to g glass of the colours 1 to 7, o dark glass
var lamps: Array = []                   ## each: [colour, columns wide, its stops]
var stop: Array[int] = []               ## where each lamp stands
var things := {}                        ## by cell: [what, which]
var panes := {}                         ## upright, by the cell on its left: its colours
var read := {}
var cell := OUT                         ## (column, row) he stands in; the row is -1 in the air
var gate_x := 0.0
var light := {}                         ## by cell: the colours over its floor
var _shapes := {}
var _bars := {}
var _spots := {}
var _gate: CollisionShape2D
var _x: Array[float] = []               ## where each lamp is seen, sliding
var _seen := {}                         ## by cell: its light, for the eye
var _here := 0.0

func _build() -> void:
	gaze = 128.0
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		match w[0]:
			"grid": cols = int(w[1])
			"lamp": lamps.append([int(w[1]), int(w[2]), Array(w.slice(3)).map(func(q): return int(q))])
			"row": boards.push_front(w[1])
			"pane": panes[Vector2i(int(w[2]), int(w[1]))] = int(w[3])
			_: things[Vector2i(int(w[2]), int(w[1]))] = [w[0], int(w[3])]
	stop.resize(lamps.size())
	for k in lamps.size():
		_x.append(float(lamps[k][2][0]))
	gate_x = LEFT + cols * CELL
	length = maxf(length, gate_x + 60.0)
	if topic != "":
		guide(topic, 40.0)
	for r in range(1, boards.size()):
		for c in cols:
			if boards[r][c] != ".":
				_shapes[Vector2i(c, r)] = box(_body(), Rect2(LEFT + c * CELL, -ROW * r, CELL, 12), true)
	for c: Vector2i in panes:
		_bars[c] = box(_body(), bar(c))
	for c: Vector2i in things:
		var p := foot(c)
		match things[c][0]:
			"step": box(_body(), Rect2(p.x - 28, p.y - STEP_UP, 56, 10), true)
			"crank": _spots[c] = spot(p, "حرّك المصباح", func(): turn(things[c][1]), 40.0)
			"record": _spots[c] = spot(p, "اقرأ السجل", func(): _read(c), 40.0)
		if _spots.has(c):
			_spots[c].reach_up = 50.0
	box(_body(), Rect2(LEFT - 20, -800, 20, 800 - ROW - 4))
	_gate = box(_body(), Rect2(gate_x, -800, 20, 800))
	if page_key != "" and not ProgressManager.has(world.book_id, "items", page_key):
		var p := Pickup.new()
		p.key = page_key
		p.position = foot(Vector2i(page_column, 2)) + Vector2(0, -84)
		add_child(p)
	if is_solved():
		settle()
	shine()

func _body() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

func foot(c: Vector2i) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * CELL, -ROW * c.y)

func bar(c: Vector2i) -> Rect2:
	var tall := ROW - 12.0 if c.y + 1 < boards.size() else 440.0
	return Rect2(LEFT + (c.x + 1) * CELL - 7, -ROW * c.y - tall, 14, tall)

func settle() -> void:
	for c: Vector2i in things:
		if things[c][0] == "record":
			read[c] = true

## what a floor is made of: every colour for a grating, none where there is nothing
func made(c: Vector2i) -> int:
	return ALL_ if boards[c.y][c.x] == "#" else 0 if boards[c.y][c.x] in ".o" else boards[c.y].unicode_at(c.x) - 96

## there: a grating always, glass while its colours are all on it, and once the hall is settled
func bears(c: Vector2i) -> bool:
	return boards[c.y][c.x] == "#" or (boards[c.y][c.x] == "o" and (is_solved() or light[c] == 0)) or (made(c) > 0 and (is_solved() or light[c] & made(c) == made(c)))

func bars(c: Vector2i) -> bool:
	return not is_solved() and light[c] & panes[c] == panes[c]

func shine() -> void:
	for c in cols:
		var l := 0
		for k in lamps.size():
			var from: int = lamps[k][2][stop[k]]
			if c >= from and c < from + lamps[k][1]:
				l |= lamps[k][0]
		for r in range(boards.size() - 1, -1, -1):
			var at_ := Vector2i(c, r)
			light[at_] = l
			if boards[r][c] != "#" and made(at_) > 0 and l & made(at_) == made(at_):
				l &= made(at_)
	for c: Vector2i in _shapes:
		_shapes[c].set_deferred("disabled", not bears(c))
	for c: Vector2i in _bars:
		_bars[c].set_deferred("disabled", not bars(c))
	_gate.set_deferred("disabled", is_solved())

func turn(k: int) -> void:
	stop[k] = (stop[k] + 1) % lamps[k][2].size()
	Sound.play(&"lever", world.wanderer.global_position, 0.05)
	shine()

func _read(c: Vector2i) -> void:
	if read.has(c) or light[c] != things[c][1]:
		return
	read[c] = true
	Sound.play(&"quill", global_position + foot(c))
	if things.keys().all(func(k): return things[k][0] != "record" or read.has(k)):
		solve()
		shine()
		world.call("opened", self)

func _tick(delta: float) -> void:
	for k in lamps.size():
		_x[k] = move_toward(_x[k], float(lamps[k][2][stop[k]]), delta * (6.0 + 3.0 * absf(lamps[k][2][stop[k]] - _x[k])))
	for c: Vector2i in light:
		_seen[c] = (_seen.get(c, Color(0, 0, 0, 0)) as Color).lerp(LIGHTS[light[c]], minf(1.0, delta * 12.0))
	if not _inside:
		if cell != OUT:
			cell = OUT
			_here = 0.0
			queue_redraw()
		return
	_here += delta
	if _here > 0.6:                      # the view holds still, the whole hall in it, however high he climbs
		var cam := world.wanderer.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)
	if world.wanderer.is_on_floor():
		var p := at()
		var r := roundi(-p.y / ROW)
		cell = Vector2i(floori((p.x - LEFT) / CELL), r if absf(p.y + r * ROW) < 6.0 else -1)
	for c: Vector2i in _spots:
		_spots[c].enabled = things[c][0] == "crank" or (not read.has(c) and light[c] == things[c][1])

func _draw() -> void:
	draw_rect(Rect2(LEFT, -640, cols * CELL, 640), Color(0.03, 0.09, 0.13, 0.62))      # the hall's own dusk, for the light to fall through
	for c in cols:
		_shaft(c)
	for c: Vector2i in panes:
		_upright(c)
	for r in range(1, boards.size()):
		for c in cols:
			var p := Vector2(LEFT + c * CELL, -ROW * r)
			if boards[r][c] == "#":
				draw_texture_rect(Painted.of(GlassKingdom.ART, "grate"), Rect2(p, Vector2(CELL, 16)), false)
				draw_line(p, p + Vector2(CELL, 0), Color(1, 1, 1, 0.75), 2.0)
			elif boards[r][c] == "o":
				_dark(p, bears(Vector2i(c, r)))
			elif boards[r][c] != ".":
				_glass(p, made(Vector2i(c, r)), bears(Vector2i(c, r)), c)
	for c: Vector2i in things:
		_thing(c, things[c][0], things[c][1])
	for k in lamps.size():
		_lamp(k)
	Painted.slab(self, Rect2(LEFT - 20, -800, 20, 800 - ROW - 4), Color(0.4, 0.56, 0.58))
	var up := 800.0 * (1.0 - joined)
	Painted.slab(self, Rect2(gate_x, -up, 20, up), Color(0.4, 0.56, 0.58))

func _shaft(c: int) -> void:
	var y := RAIL + 60.0
	for r in range(boards.size() - 1, -1, -1):
		var col: Color = _seen.get(Vector2i(c, r), Color(0, 0, 0, 0))
		var low := -ROW * r
		if col.a > 0.02:
			var x := LEFT + c * CELL
			draw_rect(Rect2(x, y, CELL, low - y), Color(col, 0.3 * col.a))
			draw_rect(Rect2(x, low - 5, CELL, 5), Color(col.lightened(0.4), 0.55 * col.a))
			var d := fposmod(_t * 14.0 + c * 37.0 + r * 21.0, maxf(20.0, low - y))
			draw_circle(Vector2(x + 18 + (c * 53 + r * 29) % 64, y + d), 1.8, Color(col.lightened(0.6), 0.8 * col.a))
		y = low

static func pips(on: CanvasItem, set_: int, at_: Vector2, r: float) -> void:
	var has := range(3).filter(func(k): return set_ >> k & 1)
	var wide := has.size() * r * 2.7 + 6
	on.draw_rect(Rect2(at_ - Vector2(wide * 0.5, r * 1.6), Vector2(wide, r * 3.2)), Color(Sleepers.PALE, 0.95))
	on.draw_rect(Rect2(at_ - Vector2(wide * 0.5, r * 1.6), Vector2(wide, r * 3.2)), INK, false, 1.5)
	for i in has.size():
		Sleepers.mark(on, has[i], at_ + Vector2((i - (has.size() - 1) * 0.5) * r * 2.7, 0), r, 1.0, LIGHTS[1 << has[i]].darkened(0.08))

## lying glass: whole in its light, and otherwise only the look of a bridge
func _glass(p: Vector2, of_: int, there: bool, c: int) -> void:
	var hue: Color = LIGHTS[of_]
	var r := Rect2(p, Vector2(CELL, 15))
	if there:
		draw_rect(r, Color(hue.darkened(0.15), 0.92))
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(38, 0), p + Vector2(24, 15), p + Vector2(0, 15)]), Color(hue.lightened(0.4), 0.7))
		draw_colored_polygon(PackedVector2Array([p + Vector2(70, 0), p + Vector2(CELL, 0), p + Vector2(CELL, 15), p + Vector2(56, 15)]), Color(hue.darkened(0.45), 0.55))
		draw_rect(r, INK, false, 2.0)
		draw_line(p + Vector2(0, 1), p + Vector2(CELL, 1), hue.lightened(0.7), 3.0)
	else:
		draw_rect(r, Color(hue, 0.1))
		for k in 5:
			draw_line(p + Vector2(4 + k * 20, 0), p + Vector2(14 + k * 20, 0), Color(hue, 0.6), 2.0)
			draw_line(p + Vector2(4 + k * 20, 15), p + Vector2(14 + k * 20, 15), Color(hue, 0.4), 1.5)
		var s := fposmod(_t * 0.25 + c * 0.31, 1.6)
		if s < 1.0:
			draw_line(p + Vector2(s * 88, 13), p + Vector2(s * 88 + 9, 2), Color(1, 1, 1, 0.45), 2.0)
	pips(self, of_, p + Vector2(26, 24), 5.0)

## dark glass: whole in the dark, thin as smoke under any light. Its sign is a lamp struck out
func _dark(p: Vector2, there: bool) -> void:
	var r := Rect2(p, Vector2(CELL, 15))
	if there:
		draw_rect(r, Color(0.07, 0.06, 0.13))
		draw_colored_polygon(PackedVector2Array([p + Vector2(8, 0), p + Vector2(46, 0), p + Vector2(32, 15), p + Vector2(0, 15)]), Color(0.3, 0.27, 0.46))
		draw_rect(r, INK, false, 2.0)
		draw_line(p + Vector2(0, 1), p + Vector2(CELL, 1), Color(0.76, 0.72, 0.95), 3.0)
	else:
		draw_rect(r, Color(0.07, 0.06, 0.13, 0.25))
		for k in 5:
			draw_line(p + Vector2(4 + k * 20, 0), p + Vector2(14 + k * 20, 0), Color(0.76, 0.72, 0.95, 0.5), 2.0)
			draw_line(p + Vector2(4 + k * 20, 15), p + Vector2(14 + k * 20, 15), Color(0.76, 0.72, 0.95, 0.35), 1.5)
	var q := p + Vector2(26, 24)
	draw_rect(Rect2(q - Vector2(10, 8), Vector2(20, 16)), Color(Sleepers.PALE, 0.95))
	draw_rect(Rect2(q - Vector2(10, 8), Vector2(20, 16)), INK, false, 1.5)
	draw_circle(q, 4.6, Color(1.0, 0.82, 0.3))
	draw_line(q + Vector2(-7, 6), q + Vector2(7, -6), INK, 2.5, true)

func _upright(c: Vector2i) -> void:
	var r := bar(c)
	var hue: Color = LIGHTS[panes[c]]
	if bars(c):
		draw_rect(r, Color(hue.darkened(0.12), 0.92))
		draw_rect(Rect2(r.position, Vector2(5, r.size.y)), Color(hue.lightened(0.5), 0.8))
		draw_rect(r, INK, false, 2.0)
	else:
		var y := r.position.y
		while y < r.end.y:
			draw_line(Vector2(r.position.x, y), Vector2(r.position.x, minf(r.end.y, y + 9)), Color(hue, 0.55), 2.0)
			draw_line(Vector2(r.end.x, y), Vector2(r.end.x, minf(r.end.y, y + 9)), Color(hue, 0.35), 1.5)
			y += 18.0
	pips(self, panes[c], Vector2(r.position.x + 7, r.end.y - 58.0), 6.0)

func _thing(c: Vector2i, what: String, which: int) -> void:
	var p := foot(c)
	var near: bool = _spots.has(c) and _spots[c].highlighted
	match what:
		"step":
			for s: float in [-18.0, 18.0]:
				draw_line(p + Vector2(s, -STEP_UP + 10), p + Vector2(s, -STEP_UP - 48), Color(0.7, 0.86, 0.86, 0.4), 2.0)
			Painted.slab(self, Rect2(p.x - 28, p.y - STEP_UP, 56, 10), Color(0.56, 0.74, 0.74))
			draw_line(p + Vector2(-28, -STEP_UP), p + Vector2(28, -STEP_UP), Color(1, 1, 1, 0.8), 2.0)
		"crank":
			SoftGlow.paint(self, p + Vector2(0, -36), 56.0, Color(1.0, 0.95, 0.8, 0.6 if near else 0.0))
			Painted.stand(self, Painted.of(GlassKingdom.ART, "crank"), p + Vector2(0, 2), 64.0)
			pips(self, lamps[which][0], p + Vector2(0, -78), 8.0)
		"record":
			var there := read.has(c)
			var now: bool = light[c] == which
			SoftGlow.paint(self, p + Vector2(0, -50), 76.0, Color(LIGHTS[which], 0.8 if now and not there else 0.0))
			Painted.stand(self, Painted.of(GlassKingdom.ART, "record"), p + Vector2(0, 2), 62.0, Color.WHITE if now or there else Color(0.62, 0.68, 0.72))
			if now or there:                    # its writing shows in its own light alone
				for s: float in [-1.0, 1.0]:
					for k in 2:
						draw_line(p + Vector2(s * 5, -34 - k * 6 + 1), p + Vector2(s * 20, -41 - k * 6), LIGHTS[which].darkened(0.45), 2.0)
			pips(self, which, p + Vector2(0, -78), 7.0)
			if there:
				draw_polyline(PackedVector2Array([p + Vector2(-9, -98), p + Vector2(-2, -91), p + Vector2(11, -107)]), Color(1, 0.95, 0.7), 4.0, true)

func _lamp(k: int) -> void:
	var y := RAIL + k * 30.0
	var hue: Color = LIGHTS[lamps[k][0]]
	var w: float = lamps[k][1] * CELL
	var x := LEFT + _x[k] * CELL
	draw_line(Vector2(LEFT, y), Vector2(gate_x, y), Color(0.62, 0.74, 0.76), 3.0)
	for j: int in lamps[k][2].size():         # its stops, and the next of them
		var q := Vector2(LEFT + lamps[k][2][j] * CELL + w * 0.5, y)
		var next: bool = j == (stop[k] + 1) % lamps[k][2].size()
		draw_circle(q, 7.0, INK)
		draw_circle(q, 5.0, hue if next else Color(0.6, 0.7, 0.72))
		if next:
			draw_arc(q, 10.0 + 2.0 * sin(_t * 5.0), 0, TAU, 20, Color(hue, 0.9), 2.0, true)
	draw_rect(Rect2(x + 3, y + 10, w - 6, 9), INK)
	draw_rect(Rect2(x + 5, y + 12, w - 10, 5), hue)
	Painted.stand(self, Painted.of(GlassKingdom.ART, "lamp"), Vector2(x + w * 0.5, y + 36), 40.0, Color.WHITE.lerp(hue, 0.55))
	Sleepers.mark(self, [0, 0, 1, 0, 2][lamps[k][0]], Vector2(x + w * 0.5, y + 18), 6.0, 1.0, hue)
