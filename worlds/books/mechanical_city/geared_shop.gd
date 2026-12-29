class_name GearedShop
extends SideRoom
## A workshop of the mechanical city. One toothed bar runs over it, and every machine hangs from the bar by a gear:
## a lift, that is a floor at the row where it stands, or a shutter, that bars its own edge there. A handle slides
## the bar one tooth, and each machine that is on it goes one row up or down, by the side its gear lies on. If only
## one of them is at its end the bar jams and nothing moves. A lift on a ring has no end: from the top it comes to the
## bottom, and from the bottom to the top. A clutch takes one machine off the bar or puts it back.
## The way opens once every note is read (tools/find_geared_shop.cpp).

const CELL := 100.0
const ROW := 120.0
const LEFT := 140.0
const STEP_UP := 60.0
const EYE := -192.0                     ## how high over the ground the middle of the view is
const RAIL := -478.0
const TOOTH := 24.0
const RIDE := 0.55
const TOP := 2
const OUT := Vector2i(-9, -9)
const INK := Sleepers.INK
const BRASS := Color(0.86, 0.64, 0.34)

@export var topic := ""
@export_multiline var map := ""
@export var page_key := ""              ## a hidden page over the workshop, and the column it is in
@export var page_column := 0
var cols := 0
var boards: Array = []                  ## by row, from the ground up: # a walk
var kind: Array[String] = []            ## by machine: lift or shutter
var col: Array[int] = []                ## the column of a lift; a shutter stands at the right edge of its own
var way: Array[int] = []                ## the side the bar must go to raise it: 0 left, 1 right
var ring: Array[bool] = []              ## goes round, and has no end
var stand: Array[int] = []              ## the row where it stands
var on: Array[bool] = []                ## on the bar
var own: Array = []                     ## what it carries: [handle or clutch, which], or nothing
var things := {}                        ## by cell: [what, which]
var read := {}
var cell := OUT                         ## (column, row) he stands in; the row is -1 in the air
var gate_x := 0.0
var _lifts := {}                        ## by machine: its floor
var _bars := {}                         ## by machine: its shape at each row
var _spots := {}                        ## by cell, or by machine for what is carried
var _gate: CollisionShape2D
var _y: Array[float] = []               ## where each is seen
var _off: Array[float] = []             ## how far its gear is from the bar
var _bar := 0.0
var _bar_to := 0.0
var _jam := 0.0
var _stuck: Array[int] = []             ## those at their end when the bar jammed
var _riding := -1
var _here := 0.0

func _build() -> void:
	gaze = 128.0
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		match w[0]:
			"grid": cols = int(w[1])
			"lift", "shutter":
				kind.append(w[0])
				col.append(int(w[1]))
				way.append(int(w[2]) & 1)
				ring.append(int(w[2]) > 1)
				stand.append(int(w[3]))
				on.append(w[4] == "1")
				own.append([] if w[5] == "none" else [w[5], int(w[6])])
			"row": boards.push_front(w[1])
			_: things[Vector2i(int(w[2]), int(w[1]))] = [w[0], int(w[3])]
	for k in kind.size():
		_y.append(-ROW * stand[k])
		_off.append(0.0 if on[k] else 1.0)
	gate_x = LEFT + cols * CELL
	length = maxf(length, gate_x + 60.0)
	if topic != "":
		guide(topic, 40.0)
	for r in range(1, boards.size()):
		for c in cols:
			if boards[r][c] == "#":
				box(_body(), Rect2(LEFT + c * CELL, -ROW * r, CELL, 12), true)
	for c: Vector2i in things:
		var p := foot(c)
		match things[c][0]:
			"step": box(_body(), Rect2(p.x - 28, p.y - STEP_UP, 56, 10), true)
			"note": _spots[c] = spot(p, "اقرأ الملاحظة", func(): _read(c), 40.0)
			_: _spots[c] = _handle(things[c], p)
	for k in kind.size():
		if kind[k] == "lift":
			var b := AnimatableBody2D.new()
			b.position = Vector2(foot(Vector2i(col[k], 0)).x, _y[k])
			add_child(b)
			box(b, Rect2(-CELL * 0.5, 0, CELL, 12), true)
			_lifts[k] = b
			if not own[k].is_empty():
				_spots[k] = _handle(own[k], b.position)
		else:
			var x := LEFT + (col[k] + 1) * CELL - 7
			_bars[k] = range(TOP + 1).map(func(r): return box(_body(), Rect2(x, -ROW * (r + 1) + 12, 14, ROW - 12)))
			box(_body(), Rect2(x, -900, 14, 900 - ROW * (TOP + 1)))      # the case it slides up into
	for s: Interactable in _spots.values():
		s.reach_up = 50.0
	box(_body(), Rect2(LEFT - 20, -800, 20, 800 - ROW - 4))
	_gate = box(_body(), Rect2(gate_x, -800, 20, 800))
	if page_key != "" and not ProgressManager.has(world.book_id, "items", page_key):
		var p := Pickup.new()
		p.key = page_key
		p.position = foot(Vector2i(page_column, TOP)) + Vector2(0, -84)
		add_child(p)
	if is_solved():
		settle()
	_bar_them()

func _body() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

func _handle(what: Array, p: Vector2) -> Interactable:
	return spot(p, "اسحب القضيب" if what[0] == "handle" else "افصل أو وصّل", func(): pull(what[1]) if what[0] == "handle" else clutch(what[1]), 32.0)

func foot(c: Vector2i) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * CELL, -ROW * c.y)

func settle() -> void:
	for c: Vector2i in things:
		if things[c][0] == "note":
			read[c] = true

func _bar_them() -> void:
	for k: int in _bars:
		for r in TOP + 1:
			_bars[k][r].set_deferred("disabled", is_solved() or stand[k] != r)
	_gate.set_deferred("disabled", is_solved())

## the machine he stands on, or -1
func aboard() -> int:
	for k: int in _lifts:
		if cell == Vector2i(col[k], stand[k]) and world.wanderer.is_on_floor():
			return k
	return -1

## the bar one tooth to a side: all that are on it go, or none does
func pull(side: int) -> void:
	if _riding >= 0:
		return
	var go := range(kind.size()).filter(func(k): return on[k])
	_stuck.assign(go.filter(func(k): return not ring[k] and not stand[k] + (1 if way[k] == side else -1) in range(TOP + 1)))
	var here := world.wanderer.global_position
	if not _stuck.is_empty() or go.is_empty():
		_jam = 1.0
		Sound.play(&"land_hard" if not go.is_empty() else &"tap", here, 0.05)
		return
	var k_in := aboard()
	for k: int in go:
		stand[k] = posmod(stand[k] + (1 if way[k] == side else -1), TOP + 1)
		if _lifts.has(k):
			if k == k_in:                    # he rides: it goes under his feet, and he holds on till it stands
				_riding = k
				world.wanderer.frozen = true
			else:
				_lifts[k].position.y = -ROW * stand[k]
	_bar_to += TOOTH if side == 1 else -TOOTH
	Sound.play(&"lever", here, 0.05)
	_bar_them()

func clutch(k: int) -> void:
	if _riding >= 0:
		return
	on[k] = not on[k]
	Sound.play(&"seal_crack", world.wanderer.global_position, 0.05)

func _read(c: Vector2i) -> void:
	if read.has(c):
		return
	read[c] = true
	Sound.play(&"page", global_position + foot(c))
	if things.keys().all(func(k): return things[k][0] != "note" or read.has(k)):
		solve()
		_bar_them()
		world.call("opened", self)

func _tick(delta: float) -> void:
	_jam = maxf(0.0, _jam - delta * 1.6)
	_bar = move_toward(_bar, _bar_to, delta * TOOTH / RIDE)
	for k in kind.size():
		_y[k] = move_toward(_y[k], -ROW * stand[k], delta * ROW / RIDE)
		_off[k] = move_toward(_off[k], 0.0 if on[k] else 1.0, delta * 5.0)
		if _spots.has(k):
			_spots[k].position.y = _y[k]
	if _riding >= 0:
		_lifts[_riding].position.y = _y[_riding]
		if is_equal_approx(_y[_riding], -ROW * stand[_riding]):
			_riding = -1
			Sound.play(&"lift_stop", world.wanderer.global_position, 0.05)
			if not world.call("talking"):
				world.wanderer.frozen = false
	if not _inside:
		if cell != OUT:
			cell = OUT
			_here = 0.0
			queue_redraw()
		return
	_here += delta
	if _here > 0.6:                      # the view holds still, the whole workshop in it, however high he climbs
		var cam := world.wanderer.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)
	if world.wanderer.is_on_floor():
		var p := at()
		var r := roundi(-p.y / ROW)
		cell = Vector2i(floori((p.x - LEFT) / CELL), r if absf(p.y + r * ROW) < 6.0 else -1)
	for c: Variant in _spots:
		_spots[c].enabled = c is int or things[c][0] != "note" or not read.has(c)

func _draw() -> void:
	draw_rect(Rect2(LEFT, -640, cols * CELL, 640), Color(0.09, 0.08, 0.08, 0.66))
	for k in kind.size():
		_shaft(k)
	for r in range(1, boards.size()):
		for c in cols:
			if boards[r][c] == "#":
				var p := Vector2(LEFT + c * CELL, -ROW * r)
				draw_texture_rect(Painted.of(MechanicalCity.ART, "grate"), Rect2(p, Vector2(CELL, 16)), false)
				draw_line(p, p + Vector2(CELL, 0), Color(1.0, 0.86, 0.6, 0.85), 2.0)
	for k in kind.size():
		_machine(k)
	for c: Vector2i in things:
		_thing(foot(c), things[c][0], things[c][1], _spots.has(c) and _spots[c].highlighted, read.has(c))
	_rail()
	Painted.slab(self, Rect2(LEFT - 20, -800, 20, 800 - ROW - 4), Color(0.44, 0.36, 0.28))
	var up := 800.0 * (1.0 - joined)
	Painted.slab(self, Rect2(gate_x, -up, 20, up), Color(0.44, 0.36, 0.28))

func _x(k: int) -> float:
	return LEFT + (col[k] + (0.5 if kind[k] == "lift" else 1.0)) * CELL

## the way a machine goes: two guides, and a notch at each row where it can stand
func _shaft(k: int) -> void:
	var wide := 44.0 if kind[k] == "lift" else 9.0
	var hue: Color = Sleepers.HUES[k]
	for s: float in [-1.0, 1.0]:
		draw_line(Vector2(_x(k) + s * wide, RAIL + 30), Vector2(_x(k) + s * wide, 0), Color(0.62, 0.54, 0.44, 0.55), 3.0)
	for r in TOP + 1:
		var y := -ROW * r - (0.0 if kind[k] == "lift" else ROW * 0.5)
		for s: float in [-1.0, 1.0]:
			draw_line(Vector2(_x(k) + s * wide, y), Vector2(_x(k) + s * (wide - 7), y), Color(hue, 0.9), 4.0)

func _machine(k: int) -> void:
	var p := Vector2(_x(k), _y[k])
	var hue: Color = Sleepers.HUES[k]
	var red := _jam if k in _stuck else 0.0
	if kind[k] == "lift":
		draw_line(Vector2(p.x, RAIL), p + Vector2(0, -98), Color(0.14, 0.12, 0.12), 3.0)
		if ring[k]:                                 # and the chain goes on under it, round and up again
			draw_line(p + Vector2(0, 15), Vector2(p.x, 0), Color(0.14, 0.12, 0.12), 3.0)
		for s: float in [-1.0, 1.0]:                # it hangs by a bow over his head
			draw_line(p + Vector2(0, -98), p + Vector2(s * 44, -84), Color(0.5, 0.42, 0.34), 4.0)
			draw_line(p + Vector2(s * 44, -84), p + Vector2(s * 44, 4), Color(0.5, 0.42, 0.34), 4.0)
		draw_rect(Rect2(p.x - 50, p.y, 100, 15), hue.darkened(0.25).lerp(Color.RED, red))
		draw_rect(Rect2(p.x - 50, p.y, 100, 5), hue.lightened(0.3))
		draw_rect(Rect2(p.x - 50, p.y, 100, 15), INK, false, 2.0)
		if not own[k].is_empty():
			_thing(p + Vector2(0, 0), own[k][0], own[k][1], _spots[k].highlighted, false)
		_tag(p + Vector2(-34, 26), k, 6.0)
	else:
		var up := (ROW - 12.0) * (1.0 - joined)
		draw_line(Vector2(p.x, RAIL), Vector2(p.x, p.y - ROW + 12), Color(0.14, 0.12, 0.12), 3.0)
		Painted.slab(self, Rect2(p.x - 11, RAIL + 30, 22, -ROW * (TOP + 1) - RAIL - 30), Color(0.36, 0.31, 0.27))
		if up > 4.0:
			var r := Rect2(p.x - 9, p.y - ROW + 12, 18, up)
			draw_rect(r, hue.darkened(0.2).lerp(Color.RED, red))
			for y in range(8, int(up), 16):
				draw_line(r.position + Vector2(0, y), r.position + Vector2(18, y), INK, 2.0)
			draw_rect(Rect2(r.position, Vector2(4, up)), hue.lightened(0.3))
			draw_rect(r, INK, false, 2.0)
			_tag(p + Vector2(0, -ROW * 0.5 + 6), k, 7.0)

func _tag(p: Vector2, k: int, r: float) -> void:
	draw_circle(p, r * 1.75, Sleepers.PALE)
	draw_arc(p, r * 1.75, 0, TAU, 20, INK, 1.5, true)
	Sleepers.mark(self, k, p, r)

func _arrow(p: Vector2, to: Vector2, c := INK) -> void:
	var n := to.orthogonal()
	draw_colored_polygon(PackedVector2Array([p + to, p - to * 0.5 + n * 0.8, p - to * 0.5 - n * 0.8]), c)

func _card(r: Rect2) -> void:
	draw_rect(r, Color(Sleepers.PALE, 0.95))
	draw_rect(r, INK, false, 1.5)

func _thing(p: Vector2, what: String, which: int, near: bool, there: bool) -> void:
	match what:
		"step":
			for s: float in [-18.0, 18.0]:
				draw_line(p + Vector2(s, -STEP_UP + 10), p + Vector2(s, -STEP_UP - 48), Color(0.7, 0.6, 0.48, 0.45), 2.0)
			Painted.slab(self, Rect2(p.x - 28, p.y - STEP_UP, 56, 10), Color(0.62, 0.48, 0.34))
			draw_line(p + Vector2(-28, -STEP_UP), p + Vector2(28, -STEP_UP), Color(1.0, 0.88, 0.66, 0.85), 2.0)
		"handle":
			SoftGlow.paint(self, p + Vector2(0, -34), 54.0, Color(1.0, 0.85, 0.5, 0.6 if near else 0.0))
			Painted.stand(self, Painted.of(MechanicalCity.ART, "handle"), p + Vector2(0, 2), 58.0, Color.WHITE, which == 0)
			_card(Rect2(p + Vector2(-17, -88), Vector2(34, 24)))
			_arrow(p + Vector2(0, -76), Vector2(10 if which == 1 else -10, 0))
		"clutch":
			SoftGlow.paint(self, p + Vector2(0, -30), 54.0, Color(1.0, 0.85, 0.5, 0.6 if near else 0.0))
			var lean := lerpf(-0.55, 0.55, _off[which])
			var tip := p + Vector2(0, -16) + Vector2(0, -34).rotated(lean)
			draw_line(p + Vector2(0, -14), tip, INK, 9.0)
			draw_line(p + Vector2(0, -14), tip, Color(0.72, 0.6, 0.44), 5.0)
			Painted.stand(self, Painted.of(MechanicalCity.ART, "clutch"), p + Vector2(0, 2), 26.0)
			_tag(tip, which, 7.5)
		"note":
			SoftGlow.paint(self, p + Vector2(0, -52), 64.0, Color(1.0, 0.85, 0.5, 0.0 if there else 0.45 + 0.1 * sin(_t * 3.0)))
			draw_line(p, p + Vector2(0, -40), Color(0.4, 0.33, 0.27), 4.0)
			Painted.stand(self, Painted.of(MechanicalCity.ART, "note"), p + Vector2(0, -30), 44.0, Color(0.6, 0.56, 0.5) if there else Color.WHITE)
			if there:
				draw_polyline(PackedVector2Array([p + Vector2(-9, -88), p + Vector2(-2, -81), p + Vector2(11, -97)]), Color(1, 0.95, 0.7), 4.0, true)

## the toothed bar, and every gear on the side of it that its machine asks for
func _rail() -> void:
	var y := RAIL
	var shake := sin(_t * 70.0) * 3.0 * _jam
	draw_rect(Rect2(LEFT, y - 6, cols * CELL, 12), INK)
	draw_rect(Rect2(LEFT, y - 4, cols * CELL, 8), BRASS.lerp(Color.RED, _jam * 0.6))
	var x := LEFT + fposmod(_bar + shake, TOOTH)
	while x < gate_x - 8:
		for s: float in [-1.0, 1.0]:
			draw_rect(Rect2(x, y + s * 8 - 4, 9, 8), INK)
			draw_rect(Rect2(x + 1.5, y + s * 8 - 3, 6, 6), BRASS.lerp(Color.RED, _jam * 0.6))
		x += TOOTH
	for k in kind.size():
		var s := -1.0 if way[k] == 1 else 1.0
		var c := Vector2(_x(k), y + s * (31.0 + 13.0 * _off[k]))
		draw_set_transform(c, -s * (_bar + shake) / 24.0 if on[k] else 0.0)
		draw_texture_rect(Painted.of(MechanicalCity.ART, "gear"), Rect2(-25, -25, 50, 50), false, Color.WHITE.lerp(Color(0.42, 0.42, 0.44), _off[k]).lerp(Color.RED, _jam if k in _stuck else 0.0))
		draw_set_transform(Vector2.ZERO)
		_tag(c, k, 7.0)
		# the card says which way of the bar raises it, on the side where no other gear hangs
		var by := -100.0 if range(kind.size()).any(func(q): return way[q] == way[k] and _x(q) - _x(k) > 0.0 and _x(q) - _x(k) < 110.0) else 0.0
		_card(Rect2(c + Vector2(28 + by, -13), Vector2(44, 26)))
		if ring[k]:                                 # a ring round its gear, open where the arrow comes in
			draw_arc(c, 31.0, -1.2, 4.2, 26, INK, 7.0, true)
			draw_arc(c, 31.0, -1.2, 4.2, 26, Sleepers.HUES[k].lightened(0.35), 3.5, true)
			_arrow(c + Vector2.from_angle(-1.2) * 31.0, Vector2.from_angle(-1.2 - PI * 0.5) * 10.0)
		_arrow(c + Vector2(40 + by, 0), Vector2(8 if way[k] == 1 else -8, 0))
		_arrow(c + Vector2(60 + by, 0), Vector2(0, -8), Color(0.2, 0.5, 0.3))
