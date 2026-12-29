class_name LightFloor
extends Node2D
## One floor of the great lighthouse. What is drawn in broken lines is there only while a flame lights it: stones
## to walk on, and walls that stand in the way. A flame lights only from a holder, so taking it takes away all it
## showed. The floor is the map that tools/find_light.cpp found and checked: no way of playing it leaves him stuck.

const CELL := 70.0
const COLS := 30
const REACH := 300.0           ## how far a flame lights, from its holder
const FLAME_UP := 70.0
const UP := 210.0              ## the gallery over the floor
const HIGH := 600.0
const LONG := CELL * COLS

@export var place := 0
@export var mirrored := false           ## walked from the right to the left
@export var doors := 1                  ## how many lanterns the door has
@export var deep := 100.0
@export var topic := ""
## gallery, its walls, the floor, its walls, then how many flames and every holder as COLUMNxLEVEL
@export_multiline var map := ""

var world: LastLight
var holders: Array[FlameHolder] = []
var hand := false                       ## he carries a flame, covered
var home: FlameHolder                   ## where a fall takes him back to
var stones: Array[Dictionary] = []      # what a flame makes: rect, the point that must be lit, wall, shape, on, seen
var gate: StaticBody2D
var _gate_up := 0.0
var _t := 0.0
var _steps: Array[int] = []
var _planks: Array[Rect2] = []
var _wells: Array[Rect2] = []

func _ready() -> void:
	world = get_parent() as LastLight
	var rows := map.split("\n")
	for i in 4:
		rows[i] = rows[i].rpad(COLS)
		if mirrored:
			rows[i] = rows[i].reverse()
	_lay_floor(rows[2])
	_lay_gallery(rows[0])
	for c in COLS:
		for l in 2:
			var up := -UP * l
			var on_floor: String = rows[2 if l == 0 else 0][c]
			var mark: String = rows[3 if l == 0 else 1][c]
			if on_floor == "s":
				_stone(Rect2(c * CELL, up, CELL, 16), Vector2((c + 0.5) * CELL, up), false)
			if mark == "|":
				_stone(Rect2(c * CELL, up - (UP if l == 0 else HIGH - UP), CELL, UP if l == 0 else HIGH - UP), Vector2((c + 0.5) * CELL, up - 100.0), true)
			elif mark == "+":
				_steps.append(c)
				for k in [1, 2]:
					_plank(Rect2(c * CELL + 4, -CELL * k, CELL - 8, 12))
	var list := rows[4].split(" ", false)
	for i in range(1, list.size()):
		var c := int(list[i].get_slice("x", 0))
		var h := FlameHolder.new(self, Vector2(((COLS - 1 - c if mirrored else c) + 0.5) * CELL, -UP * int(list[i].get_slice("x", 1))), i >= list.size() - doors)
		h.lit = i <= int(list[0])
		holders.append(h)
		add_child(h)
	home = holders[0]
	gate = StaticBody2D.new()
	var s := CollisionShape2D.new()
	s.shape = RectangleShape2D.new()
	s.shape.size = Vector2(24, 200)
	s.position = Vector2(-12.0 if mirrored else LONG + 12.0, -100)
	gate.add_child(s)
	add_child(gate)
	if topic != "":
		var g := GuideNote.new()
		g.topic = topic
		g.position = Vector2(LONG + 60.0 if mirrored else -60.0, 0)
		add_child(g)
	_gate_up = 1.0 if is_solved() else 0.0
	_settle()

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

func _lay_gallery(row: String) -> void:
	var from := 0
	for c in range(1, COLS + 1):
		if c == COLS or row[c] != row[from]:
			if row[from] == "#":
				_plank(Rect2(from * CELL, -UP, (c - from) * CELL, 16))
			from = c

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

func _stone(r: Rect2, heart: Vector2, wall: bool) -> void:
	var b := StaticBody2D.new()
	var s := _shape(r, not wall)
	b.add_child(s)
	add_child(b)
	stones.append({"r": r, "heart": heart, "wall": wall, "shape": s, "seen": 0.0})

func is_solved() -> bool:
	return world.solved(place)

## where the Wanderer stands, from here
func at() -> Vector2:
	return world.wanderer.global_position - global_position

func lights(p: Vector2) -> bool:
	return holders.any(func(h): return h.lit and p.distance_to(h.position - Vector2(0, FLAME_UP)) <= REACH)

func there(s: Dictionary) -> bool:
	return not s.wall if is_solved() else lights(s.heart)

## a flame taken from a holder, or set down in one
func swap(h: FlameHolder) -> void:
	if is_solved() or h.lit == hand:
		return
	hand = h.lit
	h.lit = not h.lit
	home = h
	Sound.play(&"lantern" if h.lit else &"tap", h.global_position + Vector2(0, -60), 0.05)
	if holders.slice(-doors).all(func(d): return d.lit):
		_open()
	_settle()

func _open() -> void:
	world.mark(place)
	hand = false
	Sound.play(&"reveal", world.wanderer.global_position)
	Sound.play(&"gate", gate.global_position, 0.05, -4.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(world.wanderer.global_position + Vector2(0, -60), 24, LastLight.FLAME, 60.0)

## everything is there, or not, by the flames as they stand now
func _settle() -> void:
	for s in stones:
		s.shape.set_deferred("disabled", not there(s))
	gate.get_child(0).set_deferred("disabled", is_solved())

func _physics_process(_delta: float) -> void:
	var p := at()
	if p.y > 44.0 and p.y < 130.0 and _wells.any(func(r): return p.x > r.position.x - 8.0 and p.x < r.end.x + 8.0):
		world.back(home.global_position)
	if hand and (absf(p.x - LONG * 0.5) > LONG * 0.5 + 150.0 or p.y > 700.0):
		hand = false                      # carried off its own floor, a flame goes back to its holder
		home.lit = true
		_settle()

func _process(delta: float) -> void:
	_t += delta
	_gate_up = move_toward(_gate_up, 1.0 if is_solved() else 0.0, delta)
	for s in stones:
		s.seen = move_toward(s.seen, 1.0 if there(s) else 0.0, delta * 6.0)
	if absf(at().y + 250.0) < 900.0:
		queue_redraw()

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for r in _wells:
		_well(r)
	for h in holders:
		if h.glow > 0.0:
			_disc(h)
	for c in _steps:
		for x: float in [c * CELL + 8.0, (c + 1) * CELL - 12.0]:
			draw_rect(Rect2(x, -UP, 4, UP), Color(0.09, 0.14, 0.16))
	for r in _planks:
		Painted.plank(self, r, Color(0.78, 0.86, 0.9))
		Painted.edge(self, r.position, r.size.x)
	for s in stones:
		_lit_thing(s)
	_gate()
	if hand:
		var p := at() + Vector2(world.wanderer.facing * 9.0, -24)
		SoftGlow.paint(self, p, 42.0, Color(LastLight.FLAME, 0.5))
		draw_circle(p, 3.0 + 0.6 * sin(_t * 11.0), LastLight.FLAME.lightened(0.4), true, -1.0, true)

## what a flame uncovers: the old drawings on the wall, as far as it reaches and no further
func _disc(h: FlameHolder) -> void:
	var c := h.position - Vector2(0, FLAME_UP)
	var t := Painted.of(LastLight.ART, "mural")
	var u := Vector2(2.0, 2.0) / t.get_size()
	var flick := 1.0 - 0.03 * sin(_t * 8.0 + h.position.x)
	var room := Rect2(0, -HIGH, LONG, HIGH)
	const N := 40
	const RINGS := [0.0, 0.45, 0.8, 1.0]
	const FADE := [1.0, 0.82, 0.5, 0.26]
	for k in 3:
		for i in N:
			var pts := PackedVector2Array()
			var cols := PackedColorArray()
			for q: Array in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				pts.append((c + Vector2.from_angle(TAU * q[1] / N) * REACH * RINGS[q[0]] * h.glow).clamp(room.position, room.end))
				cols.append(Color(flick, flick, flick, FADE[q[0]] * h.glow))
			var uv := PackedVector2Array()
			for p in pts:
				uv.append((p + global_position) * u)
			_quad(pts, cols, uv, t)
	for i in 60:                              # the rim, so he can count on it
		var a := c + Vector2.from_angle(TAU * i / 60.0 + _t * 0.02) * REACH * h.glow
		if room.has_point(a):
			draw_circle(a, 1.7, Color(LastLight.FLAME, 0.75 * h.glow))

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
	var h := 200.0 * (1.0 - smoothstep(0.0, 1.0, _gate_up) * 0.94)
	for k in 3:
		Painted.slab(self, Rect2(x + 1 + k * 9, -200, 5, h), Color(0.5, 0.36, 0.22))
	for y in range(24, int(h), 48):
		draw_rect(Rect2(x, -200 + y, 24, 4), Color(0.36, 0.25, 0.16))
