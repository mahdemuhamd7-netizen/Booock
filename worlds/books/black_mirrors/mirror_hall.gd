class_name MirrorHall
extends Node2D
## One hall of black glass. A black mirror makes what stands before it real behind it as well: floor for floor,
## emptiness for emptiness. What was behind it is gone for as long as it looks that way. The hall is the map that
## tools/find_mirror_hall.cpp found and checked: no way of playing it leaves him stuck. show_as() and that tool's
## show() are one rule written twice; tests/test_book6.gd holds them together.

const CELL := 70.0
const COLS := 30
const REACH := 6               ## how many cells a standing mirror shows
const REST := 3                ## and to each side, one lying flat
const UP := 210.0              ## from one storey to the next
const LONG := CELL * COLS
const DEEP := 100.0

@export var place := 0
@export var topic := ""
## explained in tools/find_mirror_hall.cpp
@export_multiline var map := ""

var world: BlackMirrors
var levels := 1
var high := 0.0
var real := {"floor": {}, "wall": {}, "step": {}}       ## the cells there really is one in, as Vector2i(column, storey)
var seen := {"floor": {}, "wall": {}, "step": {}}       ## and as the mirrors have it now
var cover := {}                                         ## the cells some mirror reaches
var stands: Array[MirrorStand] = []
var mirrors: Array[Dictionary] = []                     # kind, stand (-1 in his hand), way: 0 looks left, 1 right, 2 up
var start: Array[Dictionary] = []
var shards: Array[Vector2i] = []
var got := {}                                           # shards taken
var home: MirrorStand                                   ## where a fall takes him back to
var gate: StaticBody2D
var _bits: Array[MirrorShard] = []
var _shapes := {}
var _fade := {}                                         # how much of each thing shows, for the drawing
var _gate_up := 0.0
var _t := 0.0

func _ready() -> void:
	world = get_parent() as BlackMirrors
	var rows := map.split("\n")
	while not rows[levels * 2].begins_with("stand"):
		levels += 1
	high = UP * (levels - 1) + 390.0
	for l in levels:
		var top := (levels - 1 - l) * 2
		for c in COLS:
			var p := Vector2i(c, l)
			if rows[top].substr(c, 1) == "#":
				real.floor[p] = true
			match rows[top + 1].substr(c, 1):
				"|": real.wall[p] = true
				"+": real.step[p] = true
	for w in rows[levels * 2].split(" ", false).slice(1):
		stands.append(MirrorStand.new(self, stands.size(), _cell(w), w.ends_with("~")))
		add_child(stands.back())
	for w in rows[levels * 2 + 1].split(" ", false).slice(1):
		start.append({"kind": w[-1], "stand": int(w), "way": "<>~".find(w[-2])})
	mirrors.assign(start.map(func(m): return m.duplicate()))
	for w in rows[levels * 2 + 2].split(" ", false).slice(1):
		shards.append(_cell(w))
	home = stands[start[0].stand]
	for l in levels:
		var b: Array[StaticBody2D] = []              # each layer a body of its own: dropping through a board lets go of its whole body
		for k in 4:
			b.append(StaticBody2D.new())
			add_child(b[k])
		for c in COLS:
			var p := Vector2i(c, l)
			_shape(b[0], "floor", p, Rect2(c * CELL, -UP * l, CELL, DEEP if l == 0 else 16.0), l > 0)
			_shape(b[3], "wall", p, Rect2(c * CELL, -UP * l - tall(l), CELL, tall(l)), false)
			for k in [1, 2]:
				_shape(b[k], "step", p, Rect2(c * CELL + 4, -UP * l - CELL * k, CELL - 8, 12), true)
	gate = StaticBody2D.new()
	add_child(gate)
	_shape(gate, "gate", Vector2i.ZERO, Rect2(LONG, -400, 24, 400), false)
	if topic != "":
		var g := GuideNote.new()
		g.topic = topic
		g.position = Vector2(-60, 0)
		add_child(g)
	_gate_up = 1.0 if is_solved() else 0.0
	settle()

func _cell(w: String) -> Vector2i:
	return Vector2i(int(w.get_slice("x", 0)), int(w.get_slice("x", 1)))

func tall(l: int) -> float:
	return UP if l < levels - 1 else 390.0

func _shape(b: Node, kind: String, p: Vector2i, r: Rect2, from_below: bool) -> void:
	var c := CollisionShape2D.new()
	c.shape = RectangleShape2D.new()
	c.shape.size = r.size
	c.position = r.get_center()
	c.one_way_collision = from_below
	b.add_child(c)
	_shapes.get_or_add([kind, p], []).append(c)

func is_solved() -> bool:
	return world.solved(place)

func at() -> Vector2:
	return world.wanderer.global_position - global_position

## the cell he stands in, if he stands
func here() -> Vector2i:
	var p := at()
	return Vector2i(floori(p.x / CELL), roundi(-p.y / UP)) if world.wanderer.is_on_floor() and absf(fposmod(-p.y + 105.0, UP) - 105.0) < 12.0 else Vector2i(-1, -1)

## where the cells of a mirror looking `way` from `s` come from: what is there now, and what it shows there
func shown_by(s: Vector2i, way: int) -> Array:
	if way == 2:
		return range(-REST, REST + 1).map(func(d): return [s + Vector2i(d, 0), s + Vector2i(d, 1)])
	var k := 1 if way == 0 else -1
	return range(1, REACH + 1).map(func(d): return [s + Vector2i(k * d, 0), s - Vector2i(k * d, 0)])

func fixed(p: Vector2i) -> bool:
	return p.x < 2 or p.x > COLS - 3 or stands.any(func(s): return s.cell == p)

## the hall as these mirrors have it: {floor, wall, step, cover, shards: the cells each can be taken in}
func show_as(all: Array) -> Dictionary:
	var o := {"floor": real.floor.duplicate(), "wall": real.wall.duplicate(), "step": real.step.duplicate(), "cover": {}, "shards": shards.map(func(_s): return [])}
	var up := all.filter(func(m): return m.stand >= 0)
	for m: Dictionary in up:
		for q: Array in shown_by(stands[m.stand].cell, m.way):
			if not fixed(q[0]):
				o.cover[q[0]] = true
				for kind: String in ["floor", "wall", "step"]:
					o[kind].erase(q[0])
	for i in shards.size():
		if not o.cover.has(shards[i]):
			o.shards[i].append(shards[i])
	for m: Dictionary in up:
		if m.kind == "b":
			continue
		for q: Array in shown_by(stands[m.stand].cell, m.way):
			if fixed(q[0]):
				continue
			for kind: String in ["floor", "wall", "step"]:
				if real[kind].has(q[1]):
					o[kind][q[0]] = true
			var i := shards.find(q[1])
			if i >= 0 and not q[0] in o.shards[i]:
				o.shards[i].append(q[0])
	for p: Vector2i in o.wall:                     # the top of a wall can be stood on
		if p.y < levels - 1:
			o.floor[p + Vector2i(0, 1)] = true
	return o

func in_hand() -> Dictionary:
	for m in mirrors:
		if m.stand < 0:
			return m
	return {}

func on_stand(i: int) -> Dictionary:
	for m in mirrors:
		if m.stand == i:
			return m
	return {}

## which way one set down now would look: at him who sets it down
func way_for(s: MirrorStand) -> int:
	return 2 if s.flat else (0 if world.wanderer.facing > 0 else 1)

func swap(s: MirrorStand) -> void:
	var m := in_hand()
	var there := on_stand(s.index)
	if is_solved() or m.is_empty() == there.is_empty():
		return
	home = s
	# a wall may come up in the next cell: he stands wholly in this one
	world.wanderer.global_position.x = global_position.x + clampf(at().x, s.position.x - 16.0, s.position.x + 16.0)
	if m.is_empty():
		there.stand = -1
	else:
		m.stand = s.index
		m.way = way_for(s)
	Sound.play(&"tap" if m.is_empty() else &"reveal", s.global_position + Vector2(0, -60), 0.05, -5.0)
	settle()

func take(i: int, where: Vector2) -> void:
	if got.has(i):
		return
	got[i] = true
	Sound.play(&"pickup", where, 0.05)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(where + Vector2(0, -50), 14, BlackMirrors.ROSE, 40.0)
	if got.size() == shards.size():
		_open()
	settle()

func _open() -> void:
	world.mark(place)
	for m in mirrors:                              # the one in his hand goes back to where it was
		if m.stand < 0:
			m.stand = home.index if on_stand(home.index).is_empty() else stands.filter(func(s): return on_stand(s.index).is_empty())[0].index
	Sound.play(&"gate", gate.global_position, 0.05, -4.0)
	Sound.play(&"solve", gate.global_position)
	world.opened(place)

## everything is there, or not, by the mirrors as they stand now
func settle() -> void:
	seen = show_as(mirrors)
	if is_solved():                                # once settled no wall stands, and every gap is glazed over
		seen.wall.clear()
		seen.step = real.step.duplicate()
		for l in levels:
			for c in COLS:
				if l == 0 or real.floor.has(Vector2i(c, l)):
					seen.floor[Vector2i(c, l)] = true
	for k: Array in _shapes:
		if k[0] != "gate":
			for s: CollisionShape2D in _shapes[k]:
				s.set_deferred("disabled", not seen[k[0]].has(k[1]))
	_shapes[["gate", Vector2i.ZERO]][0].set_deferred("disabled", is_solved())
	var n := 0
	for i in shards.size():
		if got.has(i) or is_solved():
			continue
		for p: Vector2i in seen.shards[i]:
			if n == _bits.size():
				_bits.append(MirrorShard.new(self))
				add_child(_bits.back())
			_bits[n].lay(i, p)
			n += 1
	for k in range(n, _bits.size()):
		_bits[k].lay(-1, Vector2i.ZERO)

func _physics_process(_delta: float) -> void:
	var p := at()
	if p.x > 0.0 and p.x < LONG and p.y > 44.0 and p.y < 400.0:
		world.back(home.global_position)
	if (p.x < -160.0 or p.x > LONG + 160.0) and not in_hand().is_empty():      # a mirror does not leave its hall
		in_hand().stand = home.index if on_stand(home.index).is_empty() else stands.filter(func(s): return on_stand(s.index).is_empty())[0].index
		settle()

func _process(delta: float) -> void:
	_t += delta
	if absf(at().x - LONG * 0.5) > LONG * 0.5 + 900.0:
		return
	_gate_up = move_toward(_gate_up, 1.0 if is_solved() else 0.0, delta)
	for k: Array in _shapes:
		if k[0] != "gate":
			_fade[k] = move_toward(_fade.get(k, 0.0), 1.0 if seen[k[0]].has(k[1]) else 0.0, delta * 6.0)
	queue_redraw()

## there of itself, and not because a mirror shows it
func _is_real(kind: String, p: Vector2i) -> bool:
	return real[kind].has(p) and (fixed(p) or not seen.cover.has(p) or is_solved())

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for c in COLS:                                 # the dark under the floor, first
		if _fade.get(["floor", Vector2i(c, 0)], 0.0) < 1.0 or not _is_real("floor", Vector2i(c, 0)):
			draw_rect(Rect2(c * CELL, 0, CELL, 400), Color(0.01, 0.008, 0.016))
	if not is_solved():
		for m in mirrors:
			if m.stand >= 0:
				_field(m, 1.0)
	for l in levels:
		var from := 0
		for c in range(0, COLS + 1):               # real floor is laid in one run; the rest cell by cell
			var solid: bool = c < COLS and _is_real("floor", Vector2i(c, l)) and _fade.get(["floor", Vector2i(c, l)], 0.0) >= 1.0
			if solid:
				continue
			if c > from:
				_floor(Rect2(from * CELL, -UP * l, (c - from) * CELL, 400.0 if l == 0 else 16.0))
			from = c + 1
			if c < COLS:
				_image(Rect2(c * CELL, -UP * l, CELL, 16), _fade.get(["floor", Vector2i(c, l)], 0.0), real.floor.has(Vector2i(c, l)))
		for c in COLS:
			var p := Vector2i(c, l)
			var a: float = _fade.get(["step", p], 0.0)
			if a > 0.0 or real.step.has(p):
				for k in [1, 2]:
					var r := Rect2(c * CELL + 4, -UP * l - CELL * k, CELL - 8, 12)
					if a >= 1.0 and _is_real("step", p):
						Painted.slab(self, r, Color(0.42, 0.43, 0.52))
						Painted.edge(self, r.position, r.size.x)
					else:
						_image(r, a, real.step.has(p))
			a = _fade.get(["wall", p], 0.0)
			var w := Rect2(c * CELL, -UP * l - tall(l), CELL, tall(l))
			if a >= 1.0 and _is_real("wall", p):
				Painted.tile(self, Painted.of(BlackMirrors.ART, "slab"), w)
				draw_rect(w, BlackMirrors.INK, false, 2.5)
				draw_rect(Rect2(w.position, Vector2(2.5, w.size.y)), Color(BlackMirrors.SILVER, 0.8))
				Painted.edge(self, w.position, w.size.x)
			elif a > 0.0 or (real.wall.has(p) and not is_solved()):
				_image(w, a, real.wall.has(p))
	_gate()
	_would_be()

## a piece of real floor
func _floor(r: Rect2) -> void:
	if r.size.y > 20.0:
		Strata.lay(self, r, Strata.Kind.GLASS)
	else:
		Painted.slab(self, r, Color(0.3, 0.29, 0.38))
		Painted.edge(self, r.position, r.size.x)

## a thing made of nothing but its reflection; or, where a real one has been shown away, its outline
func _image(r: Rect2, a: float, was: bool) -> void:
	if a < 1.0 and was and not is_solved():
		_dashes(r, Color(BlackMirrors.SILVER, 0.5 * (1.0 - a)))
	if a <= 0.0:
		return
	draw_rect(r, Color(0.42, 0.13, 0.22, 0.62 * a))
	var glint := fposmod(_t * 60.0 + r.position.x * 0.7, 420.0)
	if r.size.y > 60.0:
		for x: float in [12.0, 34.0]:
			draw_line(r.position + Vector2(x + 10, 0), Vector2(r.position.x + x, r.end.y), Color(1.0, 0.72, 0.8, 0.22 * a), 7.0)
		draw_rect(r, Color(BlackMirrors.ROSE, 0.9 * a), false, 2.0)
	elif glint < r.size.x:
		draw_line(r.position + Vector2(glint, 0), r.position + Vector2(maxf(glint - 8.0, 0.0), r.size.y), Color(1.0, 0.85, 0.9, 0.6 * a), 5.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3.0)), Color(1.0, 0.66, 0.74, a))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1.5), Vector2(r.size.x, 1.5)), Color(BlackMirrors.ROSE, 0.7 * a))

func _dashes(r: Rect2, col: Color) -> void:
	for q: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
		draw_dashed_line(q[0], q[1], col, 2.0, 8.0)

## how far behind it a mirror's image goes
func _reach(s: Vector2i, way: int) -> Rect2:
	var a := (s.x - REST) if way == 2 else (s.x + 1 if way == 0 else s.x - REACH)
	var b := (s.x + REST + 1) if way == 2 else (s.x + 1 + REACH if way == 0 else s.x)
	a = maxi(a, 0)
	b = mini(b, COLS)
	return Rect2(a * CELL, -UP * (s.y + 1) + 6.0, (b - a) * CELL, UP - 6.0)

func _field(m: Dictionary, k: float) -> void:
	var r := _reach(stands[m.stand].cell, m.way)
	var col := Color(0.3, 0.07, 0.15) if m.kind == "m" else Color(0.0, 0.0, 0.0)
	var near := Color(col, (0.42 if m.kind == "m" else 0.75) * k)
	var far := Color(col, 0.16 * k if m.kind == "m" else 0.6 * k)
	var l := near if m.way != 1 else far
	var e := near if m.way != 0 else far
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([l, e, e, l]))
	_dashes(r, Color(BlackMirrors.ROSE if m.kind == "m" else BlackMirrors.SILVER, 0.55 * k))

## with a mirror in his hand, by an empty stand, he sees what it would show from there
func _would_be() -> void:
	var m := in_hand()
	if m.is_empty():
		return
	for s in stands:
		if not s.highlighted:
			continue
		var now := mirrors.map(func(x): return {"kind": x.kind, "stand": s.index, "way": way_for(s)} if x == m else x)
		var o := show_as(now)
		_field({"kind": m.kind, "stand": s.index, "way": way_for(s)}, 0.6)
		var pulse := 0.6 + 0.3 * sin(_t * 5.0)
		for q: Array in shown_by(s.cell, way_for(s)):
			var p: Vector2i = q[0]
			var y := -UP * p.y
			if fixed(p):
				continue
			for t: Array in [["floor", Rect2(p.x * CELL + 3, y, CELL - 6, 14)], ["wall", Rect2(p.x * CELL + 5, y - UP + 8, CELL - 10, UP - 12)], ["step", Rect2(p.x * CELL + 8, y - 140, CELL - 16, 12)], ["step", Rect2(p.x * CELL + 8, y - 70, CELL - 16, 12)]]:
				if o[t[0]].has(p):
					_dashes(t[1], Color(1.0, 0.72, 0.8, pulse))
				elif seen[t[0]].has(p):
					draw_line(t[1].position, t[1].end, Color(BlackMirrors.SILVER, pulse * 0.8), 2.0)

func _gate() -> void:
	var h := 400.0 * (1.0 - smoothstep(0.0, 1.0, _gate_up) * 0.96)
	for k in 3:
		Painted.slab(self, Rect2(LONG + 1 + k * 9, -400, 5, h), Color(0.5, 0.52, 0.62))
	for y in range(24, int(h), 48):
		draw_rect(Rect2(LONG, -400 + y, 24, 4), Color(0.34, 0.34, 0.42))
	for i in shards.size():                        # beside the gate, a place for each shard
		var c := Vector2(LONG - 22.0, -250.0 + i * 44.0)
		var on := got.has(i) or is_solved()
		if on:
			SoftGlow.paint(self, c, 30.0, Color(BlackMirrors.ROSE, 0.6))
		Painted.mid(self, Painted.of(BlackMirrors.ART, "shard%d" % (i % 4)), c, 32.0, Color.WHITE if on else Color(0.02, 0.02, 0.03, 0.75))
