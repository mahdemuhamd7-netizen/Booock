class_name SleepingStreet
extends SideRoom
## A street of the sleeping city. While a house sleeps its dreams are boards to stand on; while it is awake its
## shutters are up. Bells and creaking boards wake, a music box puts to sleep, and through each window he is to look
## while its house still dreams (tools/find_sleeping_street.cpp).

const CELL := 100.0
const ROW := 120.0
const LEFT := 140.0
const STEP_UP := 60.0
const EYE := -192.0                     ## how high over the ground the middle of the view is
const OUT := Vector2i(-9, -9)
const NOTES := [&"bell_a", &"bell_b", &"bell_c", &"bell_d", &"bell_e"]

@export var topic := ""
@export_multiline var map := ""
var cols := 0
var houses: Sleepers
var boards: Array = []                  ## by row, from the ground up: what each cell stands on
var things := {}                        ## by cell: [what, whom]
var doors := {}                         ## by the cell on its left: the house
var seen := {}                          ## the windows he has looked through
var gate_x := 0.0
var cell := OUT            ## (column, row) he stands in; the row is -1 in the air
var _dreams := {}
var _shutters := {}
var _steps := {}
var _gate: CollisionShape2D
var _air := 0.0
var _here := 0.0                        ## how long he has been in the street
var _ring := {}                         ## by cell: how long since it sounded
var _up: Array[float] = []              ## how far each house has come awake, for the eye

func _build() -> void:
	gaze = 128.0
	var most := []
	var shout := {}
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		match w[0]:
			"grid": cols = int(w[1])
			"most": most = Array(w.slice(1)).map(func(x): return int(x))
			"shout": shout[int(w[1])] = _whom(w[2])
			"row": boards.push_front(w[1])
			"door": doors[Vector2i(int(w[2]), int(w[1]))] = int(w[3])
			_: things[Vector2i(int(w[2]), int(w[1]))] = [w[0], _whom(w[3])]
	houses = Sleepers.new(most, shout)
	_up.resize(most.size())
	gate_x = LEFT + cols * CELL
	length = maxf(length, gate_x + 60.0)
	if topic != "":
		guide(topic, 40.0)
	for r in range(1, boards.size()):
		var c := 0
		while c < cols:
			var k: String = boards[r][c]
			var n := 1
			if k == "#":
				while c + n < cols and boards[r][c + n] == "#":
					n += 1
			if k != ".":
				var s := box(_body(), Rect2(LEFT + c * CELL, -ROW * r, CELL * n, 12), true)
				if k != "#":
					_dreams[Vector2i(c, r)] = s
			c += n
	for c: Vector2i in doors:
		_shutters[c] = box(_body(), shutter(c))
	for c: Vector2i in things:
		var what: String = things[c][0]
		var p := foot(c)
		match what:
			"step": box(_body(), Rect2(p.x - 28, p.y - STEP_UP, 56, 10), true)
			"bell": _steps[c] = spot(p, "دق الجرس", func(): _use(c), 40.0)
			"hush": _steps[c] = spot(p, "شغّل التهويدة", func(): _use(c), 40.0)
			"window": _steps[c] = spot(p, "انظر من النافذة", func(): _look(c), 40.0)
		if _steps.has(c):
			_steps[c].reach_up = 50.0
	box(_body(), Rect2(LEFT - 20, -800, 20, 800 - ROW - 4))
	_gate = box(_body(), Rect2(gate_x, -800, 20, 800))
	if is_solved():
		settle()
	_stand()

func _whom(x: String) -> Array:
	return Array(x.split("")).filter(func(k): return k.is_valid_int()).map(func(k): return int(k))

func _body() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

func foot(c: Vector2i) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * CELL, -ROW * c.y)

func shutter(c: Vector2i) -> Rect2:
	var tall := ROW - 12.0 if c.y + 1 < boards.size() else 440.0
	return Rect2(LEFT + (c.x + 1) * CELL - 7, -ROW * c.y - tall, 14, tall)

func dreaming(h: int) -> bool:
	return is_solved() or not houses.awake(h)

func open(h: int) -> bool:
	return is_solved() or houses.awake(h)

## every dream kept and every shutter up
func settle() -> void:
	houses.rest()
	for c: Vector2i in things:
		if things[c][0] == "window":
			seen[c] = true

func _stand() -> void:
	for c: Vector2i in _dreams:
		_dreams[c].set_deferred("disabled", not dreaming(boards[c.y].unicode_at(c.x) - 97))
	for c: Vector2i in _shutters:
		_shutters[c].set_deferred("disabled", open(doors[c]))
	_gate.set_deferred("disabled", is_solved())

func noise(whom: Array, from: Vector2i) -> void:
	if is_solved():
		return
	var before := houses.lit.duplicate()
	houses.noise(whom)
	_ring[from] = 0.0
	for h in before.size():
		if before[h] == 0 and houses.awake(h):
			Sound.play(&"lantern", global_position + foot(from), 0.05, -4.0)
			break
	_stand()

func _use(c: Vector2i) -> void:
	var whom: Array = things[c][1]
	if things[c][0] == "bell":
		Sound.play(NOTES[whom[0]], _steps[c].global_position)
		noise(whom, c)
	else:
		Sound.play(&"reveal", _steps[c].global_position, 0.0, -8.0)
		houses.hush(whom)
		_ring[c] = 0.0
		_stand()

func _look(c: Vector2i) -> void:
	if not dreaming(things[c][1][0]) or seen.has(c):
		return
	seen[c] = true
	Sound.play(&"pickup", _steps[c].global_position)
	if things.keys().all(func(k): return things[k][0] != "window" or seen.has(k)):
		solve()
		settle()
		_stand()
		world.call("opened", self)

## the cell under his feet: a creaking one sounds each time he comes onto it
func _tread(delta: float) -> void:
	if not world.wanderer.is_on_floor():
		_air += delta
		return
	var p := at()
	var r := roundi(-p.y / ROW)
	var now := Vector2i(floori((p.x - LEFT) / CELL), r if absf(p.y + r * ROW) < 6.0 else -1)
	var came := now != cell or _air > 0.1
	_air = 0.0
	cell = now
	if came and things.has(now) and things[now][0] == "creak":
		Sound.play(&"step_wood", global_position + p, 0.25, 5.0)
		noise(things[now][1], now)

func _tick(delta: float) -> void:
	for h in _up.size():
		_up[h] = move_toward(_up[h], 1.0 if open(h) else 0.0, delta * 4.0)
	for c: Vector2i in _ring:
		_ring[c] += delta
	if not _inside:
		if not is_solved() and houses.lit.any(func(n): return n > 0):       # left alone, the street goes back to sleep
			houses.rest()
			_stand()
		if cell != OUT:
			cell = OUT
			_here = 0.0
			queue_redraw()
		return
	_tread(delta)
	_here += delta
	if _here > 0.6:                      # the view holds still, the whole street in it, however high he climbs
		var cam := world.wanderer.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)
	for c: Vector2i in _steps:
		_steps[c].enabled = not is_solved() and (things[c][0] != "window" or (not seen.has(c) and dreaming(things[c][1][0])))

func _draw() -> void:
	if pages > 0:
		super()
	else:
		_paint()

func _paint() -> void:
	for r in range(1, boards.size()):
		for c in cols:
			var k: String = boards[r][c]
			var at_ := Vector2(LEFT + c * CELL, -ROW * r)
			if k == "#":
				draw_texture_rect(Painted.of(SleepingCity.ART, "board"), Rect2(at_, Vector2(CELL, 16)), false)
				Painted.edge(self, at_, CELL)
			elif k != ".":
				_dream(at_, k.unicode_at(0) - 97)
	for c: Vector2i in doors:
		_shutter(shutter(c), doors[c])
	for c: Vector2i in things:
		_thing(c, things[c][0], things[c][1])
	for k in 3:                          # the gate
		var h := 800.0 * (1.0 - joined)
		Painted.slab(self, Rect2(gate_x + k * 7, -h, 5, h), Color(0.44, 0.34, 0.36))
	Painted.slab(self, Rect2(LEFT - 20, -800, 20, 800 - ROW - 4), Color(0.6, 0.48, 0.44))
	if not _inside:                      # the houses are shown over the street he is in
		return
	var cam := world.wanderer.get_node("Camera") as Camera2D
	houses.paint(self, cam.get_screen_center_position() - global_position + Vector2(0, -268), _t)

## a dream: a bank of soft cloud in its house's colour, and only its outline while the house is awake
func _dream(p: Vector2, h: int) -> void:
	var here := 1.0 if is_solved() else 1.0 - _up[h]
	var hue: Color = Sleepers.HUES[h]
	for k in 7:
		if k % 2 == 0:
			draw_line(p + Vector2(4 + k * 14, 1), p + Vector2(13 + k * 14, 1), Color(hue.darkened(0.3), 0.75 * (1.0 - here)), 2.5)
	if here > 0.01:
		var soft := hue.lerp(Color(1, 0.97, 0.92), 0.45)
		var puffs := PackedVector2Array()
		var sizes := PackedFloat32Array()
		var cols := PackedColorArray()
		for pass_ in 2:
			for k in 6:
				puffs.append(p + Vector2(10 + k * 16, 10 + 1.5 * sin(_t * 1.6 + k * 1.3 + p.x)))
				sizes.append((10.5 if pass_ == 0 else 8.5) + (k % 2) * 2.0)
				cols.append(Color(hue.darkened(0.45) if pass_ == 0 else soft, here))
		Painted.dots(self, puffs, sizes, cols)
		draw_rect(Rect2(p + Vector2(1, 0), Vector2(CELL - 2, 7)), Color(soft.lightened(0.3), here))
		draw_line(p + Vector2(1, 0), p + Vector2(CELL - 1, 0), Color(hue.darkened(0.35), here), 2.0)
	Sleepers.mark(self, h, p + Vector2(CELL * 0.5, 13), 6.5, 0.35 + 0.65 * here)

func _shutter(r: Rect2, h: int) -> void:
	var down := 1.0 if not is_solved() else 0.0
	down = minf(down, 1.0 - _up[h])
	var tall := maxf(12.0, r.size.y * down)
	var hue: Color = Sleepers.HUES[h]
	draw_rect(Rect2(r.position, Vector2(14, tall)).grow(2), Sleepers.INK)
	draw_rect(Rect2(r.position, Vector2(14, tall)), hue.lerp(Color(0.8, 0.74, 0.7), 0.25))
	var y := 5.0
	while y < tall:
		draw_line(r.position + Vector2(0, y), r.position + Vector2(14, y), Color(Sleepers.INK, 0.55), 1.5)
		y += 8.0
	draw_line(r.position + Vector2(1, 0), r.position + Vector2(1, tall), Color(1, 0.93, 0.78, 0.6), 1.5)
	Sleepers.mark(self, h, Vector2(r.position.x + 7, r.end.y - 62.0), 9.0, 1.0 if down > 0.5 else 0.4)

func _thing(c: Vector2i, what: String, whom: Array) -> void:
	var p := foot(c)
	var rung: float = _ring.get(c, 9.0)
	var near: bool = _steps.has(c) and _steps[c].highlighted
	match what:
		"step":
			Painted.slab(self, Rect2(p.x - 28, p.y - STEP_UP, 56, 10), Color(0.6, 0.46, 0.38))
			Painted.edge(self, p + Vector2(-28, -STEP_UP), 56)
			for s: float in [-18.0, 18.0]:
				draw_line(p + Vector2(s, -STEP_UP + 10), p + Vector2(s, -STEP_UP - 48), Color(0.36, 0.26, 0.26, 0.55), 2.0)
		"creak":                              # loose boards, bent up at their ends
			var dip := 3.0 * exp(-rung * 6.0) * sin(rung * 40.0)
			for k in 4:
				var x := p.x - 48 + k * 24.5
				var tilt := (-3.5 if k % 2 == 0 else 3.5) + dip
				draw_colored_polygon(PackedVector2Array([Vector2(x, p.y - 2 + tilt), Vector2(x + 22, p.y - 2 - tilt), Vector2(x + 22, p.y + 7 - tilt), Vector2(x, p.y + 7 + tilt)]), Color(0.72, 0.5, 0.3))
				draw_polyline(PackedVector2Array([Vector2(x, p.y - 2 + tilt), Vector2(x + 22, p.y - 2 - tilt), Vector2(x + 22, p.y + 7 - tilt), Vector2(x, p.y + 7 + tilt), Vector2(x, p.y - 2 + tilt)]), Sleepers.INK, 1.5, true)
			Sleepers.marks(self, whom, p + Vector2(0, 24), 6.5)
		"bell", "hush":
			SoftGlow.paint(self, p + Vector2(0, -44), 60.0, Color(1.0, 0.85, 0.5, 0.5 if near else 0.0))
			Painted.stand(self, Painted.of(SleepingCity.ART, "bell" if what == "bell" else "musicbox"), p + Vector2(0, 2), 76.0 if what == "bell" else 50.0)
			Sleepers.marks(self, whom, p + Vector2(0, -88 if what == "bell" else -64), 7.0)
			if what == "hush":                # asleep, not awake: a moon over the marks
				draw_circle(p + Vector2(0, -88), 9.0, Color(0.36, 0.4, 0.66))
				draw_circle(p + Vector2(4, -91), 7.5, Color(0.97, 0.9, 0.78))
		"window":
			var h: int = whom[0]
			var there: bool = seen.has(c)
			var o := p + Vector2(0, -50)
			if there or near:
				SoftGlow.paint(self, o, 80.0, Color(1.0, 0.88, 0.55, 0.55))
			Painted.mid(self, Painted.of(SleepingCity.ART, "window"), o, 88.0)
			var shut := 0.0 if there else _up[h]
			if there:
				Painted.mid(self, Painted.of(SleepingCity.ART, "moment%d" % ((c.x + c.y * 5) % 6)), o + Vector2(0, 2), 52.0)
			for s: float in [-1.0, 1.0]:      # awake, its leaves are closed to him
				if shut > 0.01:
					var w := 24.0 * shut
					draw_rect(Rect2(o.x + (s * 24 - w if s > 0 else -24.0), o.y - 26, w, 56), Sleepers.HUES[h].darkened(0.1))
					draw_rect(Rect2(o.x + (s * 24 - w if s > 0 else -24.0), o.y - 26, w, 56), Sleepers.INK, false, 1.5)
			Sleepers.mark(self, h, p + Vector2(0, -102), 7.5)
	if rung < 0.9 and what != "hush":         # the sound going out
		draw_arc(p + Vector2(0, -40 if what == "bell" else 0), 30.0 + rung * 190.0, 0, TAU, 48, Color(Sleepers.INK, 0.5 * (1.0 - rung / 0.9)), 3.0, true)
