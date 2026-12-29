class_name LightFloor
extends Node2D
## One floor of the great lighthouse. What is drawn in broken lines is there only while a flame lights it: stones
## to walk on, and walls that stand in the way. A flame lights only from a holder, so taking it takes away all it
## showed. The floor is the map that tools/find_light.cpp found and checked: no way of playing it leaves him stuck.

const CELL := 70.0
const COLS := 30
const REACH := 300.0           ## how far a flame lights, from its holder
const FLAME_UP := 70.0
const HEAT := 170.0            ## how near a burning holder melts ice
const HANG := 150.0            ## how high a load hangs until its rope is burnt
const UP := 210.0              ## the gallery over the floor
const LONG := CELL * COLS

@export var place := 0
@export var levels := 2                 ## how many storeys it has; its door is on the last
@export var mirrored := false           ## walked from the right to the left
@export var doors := 1                  ## how many lanterns the door has
@export var deep := 100.0
@export var topic := ""
## the top storey, its walls, and so on down to the floor and its walls; then how many flames and every holder as COLUMNxLEVEL; then the
## rope's holder, the dishes, the statue's stone and the drawings to be read, where there are any. Every mark is explained in tools/find_light.cpp
@export_multiline var map := ""

var world: LastLight
var holders: Array[FlameHolder] = []
var hand := false                       ## he carries a flame, covered
var home: Node2D                   ## where a fall takes him back to
var stones: Array[Dictionary] = []      # what a flame makes: rect, the point that must be lit, wall, shape, on, seen
var source: FlameHolder                 # the holder the flame in his hand came from
var dishes: Array[LightDish] = []
var statue: StoneWalker
var clues: Array[WallDrawing] = []      ## all of them must be read before the lanterns open the door
var high := 600.0
var _lights: Array = []                 # every light on this floor just now: its middle and how far it goes
var rope: FlameHolder                   ## the holder under the rope, if there is one
var done := {}                          # ice melted and rope burnt, for good
var gate: StaticBody2D
var _gate_up := 0.0
var _t := 0.0
var _lasting := 0                       # how many things here can be done for good
var _steps: Array[Vector2] = []
var _planks: Array[Rect2] = []
var _wells: Array[Rect2] = []

func _ready() -> void:
	world = get_parent() as LastLight
	var rows := map.strip_edges(false, true).split("\n")
	high = UP * (levels - 1) + 390.0
	var heads := levels * 2
	for i in heads:
		rows[i] = rows[i].rpad(COLS)
		if mirrored:
			rows[i] = rows[i].reverse()
	_lay_floor(rows[heads - 2])
	for l in range(1, levels):
		_lay_gallery(rows[heads - 2 - l * 2], -UP * l)
	var run := 0
	for l in levels:
		var here := heads - 2 - l * 2
		var tall := UP if l < levels - 1 else high - UP * l
		for c in COLS:
			var up := -UP * l
			var on_floor: String = rows[here][c]
			var mark: String = rows[here + 1][c]
			if on_floor in "sir" and on_floor != "":
				if c == 0 or rows[here][c - 1] != on_floor:
					run += 1
				_stone(Rect2(c * CELL, up, CELL, 16), Vector2((c + 0.5) * CELL, up), false, on_floor, run)
			run += 1 if mark in "IS" else 0
			if mark in "|IG":
				_stone(Rect2(c * CELL, up - tall, CELL, tall), Vector2((c + 0.5) * CELL, up - 100.0), true, {"|": "s", "I": "i", "G": "g"}[mark], run)
			elif mark == "S":
				for k in [1, 2]:
					_stone(Rect2(c * CELL + 4, up - CELL * k, CELL - 8, 14), Vector2((c + 0.5) * CELL, up - 100.0), false, "i", run)
			elif mark == "+":
				_steps.append(Vector2(c * CELL, up))
				for k in [1, 2]:
					_plank(Rect2(c * CELL + 4, up - CELL * k, CELL - 8, 12))
	var list := rows[heads].split(" ", false)
	for i in range(1, list.size()):
		var c := int(list[i].get_slice("x", 0))
		var h := FlameHolder.new(self, Vector2(((COLS - 1 - c if mirrored else c) + 0.5) * CELL, -UP * int(list[i].get_slice("x", 1))), i >= list.size() - doors)
		h.lit = i <= int(list[0])
		holders.append(h)
		add_child(h)
	home = holders[0]
	var col := func(c: String) -> float: return ((COLS - 1 - int(c) if mirrored else int(c)) + 0.5) * CELL
	for i in range(heads + 1, rows.size()):
		var words := rows[i].split(" ", false)
		match words[0]:
			"rope":
				rope = holders[int(words[1])]
			"dish":
				for k in range(1, words.size()):
					dishes.append(LightDish.new(self, Vector2(col.call(words[k].get_slice("x", 0)), -UP * int(words[k].get_slice("x", 1)))))
					add_child(dishes.back())
			"statue":
				_wake(rows[heads - 2], int(col.call(words[1]) / CELL))
			"clue":
				for k in range(1, words.size()):
					clues.append(WallDrawing.new(self, k - 1, Vector2(col.call(words[k].get_slice("x", 0)), -UP * int(words[k].get_slice("x", 1)))))
					add_child(clues.back())
	var kept := {}
	for s in stones:
		if s.kind in "ir":
			kept[s.run if s.kind == "i" else "rope"] = true
	_lasting = kept.size()
	gate = StaticBody2D.new()
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = Vector2(24, 200)
	s.position = Vector2(-12.0 if mirrored else LONG + 12.0, -100 - UP * _door_level())
	gate.add_child(s)
	add_child(gate)
	if topic != "":
		var g := GuideNote.new()
		g.topic = topic
		g.position = Vector2(LONG + 60.0 if mirrored else -60.0 if levels == 2 else -160.0, 0)      # clear of the keeper
		add_child(g)
	_gate_up = 1.0 if is_solved() else 0.0
	settle()

## the statue walks the whole stretch of floor its stone lies in
func _wake(row: String, c: int) -> void:
	var a := c
	var b := c
	while a > 0 and row[a - 1] == "#":
		a -= 1
	while b < COLS - 1 and row[b + 1] == "#":
		b += 1
	statue = StoneWalker.new(self, (a + 0.5) * CELL, (b + 0.5) * CELL, (c + 0.5) * CELL)
	add_child(statue)

func _lay_floor(row: String) -> void:
	var from := 0
	for c in range(1, COLS + 1):
		if c == COLS or (row[c] == "#") != (row[from] == "#"):
			var r := Rect2(from * CELL, 0, (c - from) * CELL, deep)
			if row[from] == "#":
				world.ground.append(Rect2(position + r.position, r.size))
			else:
				_wells.append(r)
			from = c

func _lay_gallery(row: String, y: float) -> void:
	var from := 0
	for c in range(1, COLS + 1):
		if c == COLS or row[c] != row[from]:
			if row[from] == "#":
				_plank(Rect2(from * CELL, y, (c - from) * CELL, 16))
			from = c

## which storey the door is on
func _door_level() -> int:
	return levels - 1 if levels > 2 else 0

## a board that is always there, leapt onto from below
func _plank(r: Rect2) -> void:
	_planks.append(r)
	var b := StaticBody2D.new()
	b.add_child(_shape(r, true))
	add_child(b)

func _shape(r: Rect2, from_below: bool) -> CollisionShape2D:
	var c := CollisionShape2D.new()
	c.shape = RectangleShape2D.new()
	c.shape.size = r.size
	c.position = r.get_center()
	c.one_way_collision = from_below
	return c

## `kind`: s there while lit, i ice, r a load; a `run` of ice melts all at once
func _stone(r: Rect2, heart: Vector2, wall: bool, kind: String, run: int) -> void:
	var b := StaticBody2D.new()
	var s := _shape(r, not wall)
	b.add_child(s)
	add_child(b)
	stones.append({"r": r, "heart": heart, "wall": wall, "kind": kind, "run": run, "shape": s, "seen": 0.0})

func is_solved() -> bool:
	return world.solved(place)

## where the Wanderer stands, from here
func at() -> Vector2:
	return world.wanderer.global_position - global_position

func lights(p: Vector2) -> bool:
	return _lights.any(func(a): return p.distance_to(a[0]) <= a[1])

## a dish that some light reaches
func caught(d: LightDish) -> bool:
	return _lights.any(func(a): return a[0] != d.aim() and d.head().distance_to(a[0]) <= a[1])

func _cast() -> void:
	_lights.clear()
	for h in holders:
		if h.lit:
			_lights.append([h.position - Vector2(0, FLAME_UP), REACH])
	var left := dishes.duplicate()
	while true:                                # one dish may light another
		var next := left.filter(func(d): return lights(d.head()))
		if next.is_empty():
			break
		for d: LightDish in next:
			_lights.append([d.aim(), LightDish.WIDE])
			left.erase(d)

func there(s: Dictionary) -> bool:
	if is_solved():
		return not s.wall
	match s.kind:
		"i": return not done.has(s.run)
		"r": return done.has("rope")
		"g": return not (statue and statue.holds())
	return lights(s.heart)

## what the flames do to ice and rope is done for good
func _burn() -> void:
	for s in stones:
		if s.kind == "i" and not done.has(s.run) and holders.any(func(h): return h.lit and s.heart.distance_to(h.position - Vector2(0, FLAME_UP)) <= HEAT):
			done[s.run] = true
			Sound.play(&"seal_crack", global_position + s.heart, 0.05, -4.0)
	if rope and rope.lit and not done.has("rope"):
		done["rope"] = true
		Sound.play(&"floor_break", global_position + rope.position, 0.05)

## a flame taken from a holder, or set down in one
func swap(h: FlameHolder) -> void:
	if is_solved() or h.lit == hand:
		return
	hand = h.lit
	h.lit = not h.lit
	home = h
	if hand:
		source = h
	Sound.play(&"lantern" if h.lit else &"tap", h.global_position + Vector2(0, -60), 0.05)
	_burn()
	_try()
	settle()

func turn(d: LightDish) -> void:
	d.turns = (d.turns + 1) % 3
	home = d
	Sound.play(&"lever", d.global_position + Vector2(0, -60), 0.05, -4.0)
	settle()

## one of the drawings has been read
func read(_d: WallDrawing) -> void:
	_try()
	settle()

func _try() -> void:
	if not is_solved() and holders.slice(-doors).all(func(d): return d.lit) and clues.all(func(d): return d.read):
		_open()

func _open() -> void:
	world.mark(place)
	hand = false
	if place == LastLight.LAST:
		world.lit()
	Sound.play(&"reveal", world.wanderer.global_position)
	Sound.play(&"gate", gate.global_position, 0.05, -4.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(world.wanderer.global_position + Vector2(0, -60), 24, LastLight.FLAME, 60.0)

## everything is there, or not, by the flames as they stand now
func settle() -> void:
	_cast()
	for s in stones:
		s.shape.set_deferred("disabled", not there(s))
	gate.get_child(0).set_deferred("disabled", is_solved())

func _physics_process(_delta: float) -> void:
	var p := at()
	if p.y > 44.0 and p.y < 130.0 and _wells.any(func(r): return p.x > r.position.x - 8.0 and p.x < r.end.x + 8.0):
		world.back(home.global_position)
	if hand and (absf(p.x - LONG * 0.5) > LONG * 0.5 + 150.0 or p.y > 700.0):
		hand = false                      # carried off its own floor, a flame goes back to its holder
		source.lit = true
		settle()

func _process(delta: float) -> void:
	_t += delta
	_gate_up = move_toward(_gate_up, 1.0 if is_solved() else 0.0, delta)
	for s in stones:
		s.seen = move_toward(s.seen, 1.0 if there(s) else 0.0, delta * {"s": 6.0, "i": 1.1, "r": 2.4, "g": 5.0}[s.kind])
	if at().y < 650.0 and at().y > -high - 550.0:
		queue_redraw()

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for r in _wells:
		_well(r)
	for h in holders:
		if h.glow > 0.0:
			_disc(h.position - Vector2(0, FLAME_UP), REACH, h.glow)
			_rims(h, h.glow)
	for d in dishes:
		if d.glow > 0.0 and not is_solved():
			_disc(d.aim(), LightDish.WIDE, d.glow)
			_rim(d.aim(), LightDish.WIDE * d.glow, 46, 1.7, Color(LastLight.FLAME, 0.75 * d.glow))
	for c in _steps:
		for x: float in [c.x + 8.0, c.x + CELL - 12.0]:
			draw_rect(Rect2(x, c.y - UP, 4, UP), Color(0.09, 0.14, 0.16))
	for r in _planks:
		Painted.plank(self, r, Color(0.78, 0.86, 0.9))
		Painted.edge(self, r.position, r.size.x)
	if rope:
		_ropes()
	for s in stones:
		match s.kind:
			"i": _ice(s)
			"r": _load(s)
			"g": _iron(s)
			_: _lit_thing(s)
	_gate()
	if hand:
		for h in holders:
			if h.highlighted and not h.lit:        # before he sets it down he sees what it would reach
				_rims(h, 1.0)
		var p := at() + Vector2(world.wanderer.facing * 9.0, -24)
		SoftGlow.paint(self, p, 42.0, Color(LastLight.FLAME, 0.5))
		draw_circle(p, 3.0 + 0.6 * sin(_t * 11.0), LastLight.FLAME.lightened(0.4), true, -1.0, true)

## what a flame uncovers: the old drawings on the wall, as far as it reaches and no further
func _disc(c: Vector2, far: float, glow: float) -> void:
	var t := Painted.of(LastLight.ART, "mural")
	var u := Vector2(2.0, 2.0) / t.get_size()
	var flick := 1.0 - 0.03 * sin(_t * 8.0 + c.x)
	var room := Rect2(0, -high, LONG, high)
	const N := 40
	const RINGS := [0.0, 0.45, 0.8, 1.0]
	const FADE := [1.0, 0.82, 0.5, 0.26]
	for k in 3:
		for i in N:
			var pts := PackedVector2Array()
			var cols := PackedColorArray()
			for q: Array in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				pts.append((c + Vector2.from_angle(TAU * q[1] / N) * far * RINGS[q[0]] * glow).clamp(room.position, room.end))
				cols.append(Color(flick, flick, flick, FADE[q[0]] * glow))
			var uv := PackedVector2Array()
			for p in pts:
				uv.append((p + global_position) * u)
			_quad(pts, cols, uv, t)

## how far a flame in that holder lights, and while there is ice here, how far it melts
func _rims(h: FlameHolder, k: float) -> void:
	var c := h.position - Vector2(0, FLAME_UP)
	_rim(c, REACH * k, 60, 1.7, Color(LastLight.FLAME, 0.75 * k))
	if done.size() < _lasting and stones.any(func(s): return s.kind == "i"):
		_rim(c, HEAT * k, 54, 2.4, Color(1.0, 0.3, 0.16, k))

func _rim(c: Vector2, far: float, n: int, dot: float, col: Color) -> void:
	for i in n:
		var a := c + Vector2.from_angle(TAU * i / n + _t * 0.02) * far
		if a.x > 0.0 and a.x < LONG and a.y > -high and a.y < 0.0:
			draw_circle(a, dot, col)

## two corners can fall together where the room cuts the light off; what has no size is not drawn
func _quad(pts: PackedVector2Array, cols: PackedColorArray, uv: PackedVector2Array, t: Texture2D) -> void:
	for tri: Array in [[0, 1, 2], [0, 2, 3]]:
		var a: Vector2 = pts[tri[0]]
		if absf((pts[tri[1]] - a).cross(pts[tri[2]] - a)) > 1.0:
			draw_primitive(PackedVector2Array([a, pts[tri[1]], pts[tri[2]]]), PackedColorArray([cols[tri[0]], cols[tri[1]], cols[tri[2]]]), PackedVector2Array([uv[tri[0]], uv[tri[1]], uv[tri[2]]]), t)

func _lit_thing(s: Dictionary) -> void:
	var r: Rect2 = s.r
	var a: float = s.seen
	if a < 1.0 and not is_solved():
		var ghost := Color(LastLight.FOAM, 0.85 * (1.0 - a))
		if s.wall:
			for x: float in [r.position.x + 2.0, r.end.x - 2.0]:
				draw_dashed_line(Vector2(x, r.position.y), Vector2(x, r.end.y), ghost, 2.0, 9.0)
			draw_dashed_line(r.position, Vector2(r.end.x, r.position.y), ghost, 2.0, 9.0)
		else:
			draw_dashed_line(r.position + Vector2(2, 1), Vector2(r.end.x - 2, r.position.y + 1), ghost, 2.5, 9.0)
			draw_dashed_line(r.position + Vector2(2, 15), Vector2(r.end.x - 2, r.position.y + 15), Color(ghost, ghost.a * 0.5), 1.5, 9.0)
	if a <= 0.0:
		return
	Painted.tile(self, Painted.of(LastLight.ART, "slab"), r, Color(1.35, 1.12, 0.92, a))
	if s.wall:
		draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color(Painted.GOLD, 0.7 * a))
		draw_rect(Rect2(r.end.x - 9, r.position.y, 9, r.size.y), Color(0, 0, 0, 0.3 * a))
		draw_rect(r, Color(LastLight.INK, a), false, 2.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(Painted.GOLD, a))

## ice: whole until a flame comes near, then it runs down and is gone
func _ice(s: Dictionary) -> void:
	var a: float = s.seen
	if a <= 0.0 or (is_solved() and s.wall):
		return
	var r: Rect2 = s.r
	var full := r
	r.position.y += r.size.y * (1.0 - a) * (1.0 if s.wall else 0.4)
	r.size.y = full.end.y - r.position.y
	Painted.tile(self, Painted.of(LastLight.ART, "ice"), r, Color(0.9, 0.96, 1.0, 0.92 * minf(1.0, a * 2.0)))
	draw_rect(r, Color(LastLight.INK, 0.8 * a), false, 2.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(0.94, 0.99, 1.0, a))
	if not s.wall:                             # icicles under it
		for k in int(r.size.x / 14.0):
			var x := r.position.x + 7.0 + k * 14.0
			var long := 9.0 + 9.0 * absf(sin(x * 1.7))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 4, r.end.y), Vector2(x + 4, r.end.y), Vector2(x, r.end.y + long * a)]), Color(0.72, 0.9, 0.96, 0.9 * a))
	if a < 1.0:                                # what it was, running down
		for k in 6:
			var x := full.position.x + full.size.x * (k + 0.5) / 6.0
			draw_circle(Vector2(x, full.end.y + fmod(_t * 160.0 + k * 37.0, 60.0)), 2.4, Color(0.72, 0.9, 0.96, 1.0 - a))

## an iron gate, up while the statue stands on its stone
func _iron(s: Dictionary) -> void:
	var r: Rect2 = s.r
	var h: float = r.size.y * maxf(0.05, s.seen)
	if is_solved():
		h = r.size.y * 0.05
	for k in 4:
		Painted.slab(self, Rect2(r.position.x + 6 + k * 18, r.position.y, 6, h), Color(0.3, 0.36, 0.4))
	for y in range(20, int(h), 46):
		draw_rect(Rect2(r.position.x + 2, r.position.y + y, r.size.x - 4, 5), Color(0.2, 0.26, 0.3))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color(Painted.GOLD, s.seen))

## a platform hung on the rope, and come down once it is burnt
func _load(s: Dictionary) -> void:
	var r: Rect2 = s.r
	r.position.y -= HANG * (1.0 - s.seen * s.seen)
	if s.seen < 1.0:
		var fits := Rect2(s.r.position, s.r.size)
		draw_dashed_line(fits.position + Vector2(2, 1), Vector2(fits.end.x - 2, fits.position.y + 1), Color(0.86, 0.66, 0.42, 0.8 * (1.0 - s.seen)), 2.5, 9.0)
	Painted.beam(self, r, Color(0.5, 0.37, 0.26))
	Painted.edge(self, r.position, r.size.x)

## the rope: from over its holder, along under the ceiling, down to every load
func _ropes() -> void:
	var a: float = 0.0
	var hemp := Color(0.6, 0.48, 0.32)
	var top := -high + 26.0
	for s in stones:
		if s.kind == "r":
			a = s.seen
			var x: float = s.r.get_center().x
			if a < 1.0:
				draw_line(Vector2(x, top), Vector2(x, s.r.position.y - HANG * (1.0 - a * a)), hemp, 3.0)
				draw_line(Vector2(rope.position.x, top), Vector2(x, top), Color(hemp, 1.0 - a), 3.0)
				draw_circle(Vector2(x, top), 6.0, Color(0.36, 0.25, 0.16))
	var low := rope.position.y - FLAME_UP - 26.0
	if a > 0.0:
		low = lerpf(low, top + 40.0, a)        # only a burnt end is left of it
		SoftGlow.paint(self, Vector2(rope.position.x, low), 26.0, Color(1.0, 0.4, 0.15, 0.8 * (1.0 - a)))
	draw_line(Vector2(rope.position.x, top), Vector2(rope.position.x, low), hemp, 4.0)
	draw_circle(Vector2(rope.position.x, top), 7.0, Color(0.36, 0.25, 0.16))
	if a <= 0.0:
		draw_circle(Vector2(rope.position.x, low), 6.0, hemp.darkened(0.2))

## where there is no floor: the dark going down between the stones
func _well(r: Rect2) -> void:
	var clear := Color(LastLight.INK, 0.35)
	var full := Color(0.008, 0.02, 0.03)
	draw_rect(r, full)
	draw_polygon(PackedVector2Array([Vector2(r.position.x, -34), Vector2(r.end.x, -34), Vector2(r.end.x, 0), Vector2(r.position.x, 0)]), PackedColorArray([Color(full, 0), Color(full, 0), clear, clear]))
	if deep > 200.0:
		for k in 5:
			var y := 60.0 + k * 34.0
			var pts := PackedVector2Array()
			var x := r.position.x
			while x <= r.end.x:
				pts.append(Vector2(x, y + sin(x * 0.03 + _t * (0.9 + k * 0.2) + k) * 4.0))
				x += 14.0
			draw_polyline(pts, Color(LastLight.FOAM, 0.24 - k * 0.04), 2.0, true)

func _gate() -> void:
	var x := -24.0 if mirrored else LONG
	draw_set_transform(Vector2(0, -UP * _door_level()))
	for i in clues.size():                   # over the lanterns, a mark for every drawing read
		var c := Vector2(LONG - 160.0 + i * 34.0, -236)
		draw_circle(c, 11.0, LastLight.INK, true, -1.0, true)
		draw_arc(c, 11.0, 0, TAU, 20, Color(0.62, 0.4, 0.25), 2.5, true)
		if clues[i].read:
			SoftGlow.paint(self, c, 26.0, Color(LastLight.FLAME, 0.6))
			draw_circle(c, 5.5, LastLight.FLAME.lightened(0.3), true, -1.0, true)
	var h := 200.0 * (1.0 - smoothstep(0.0, 1.0, _gate_up) * 0.94)
	for k in 3:
		Painted.slab(self, Rect2(x + 1 + k * 9, -200, 5, h), Color(0.5, 0.36, 0.22))
	for y in range(24, int(h), 48):
		draw_rect(Rect2(x, -200 + y, 24, 4), Color(0.36, 0.25, 0.16))
	draw_set_transform(Vector2.ZERO)
