class_name RecordRoom
extends Node2D
## The room of the record, where the whole book comes together. The record lies in a case, and the case's lock
## is a brass plate with the outline of a key's shadow on it: a large bow over a small bit. The key itself is
## broken in two today, and two lights reach the room: the low sun, which throws a thing's shadow at its own
## size, and yesterday's candle, whose close flame throws it larger the nearer it hangs. So the bow must hang
## in the flame's light and the bit in the sun's, each on the one peg that lands it on the plate.
## Only one thing at a time stands as it did yesterday, here as everywhere: the pile of ledgers that reaches
## the bit's shelf, the candle, or the key, whole again on its hook but small and low by the sun alone.
## A third piece lies here too, its edges sandy: a memory leaked in from elsewhere. It left no trace in the
## dust, and when the key is made whole it stays where it is.
## Of all the ways to hang them the lock takes one (tests/shadow_solver.py reads the numbers below).

signal read

const KEY := "record"
const FACE := 690.0                 # the case's front, where the shadows climb
const SUN := 0.2                    # how far a shadow falls for each step east: the sun is low
const FLAME := Vector2(190, -64)
const PEGS: Array[Vector2] = [Vector2(280, -74), Vector2(350, -73), Vector2(440, -91), Vector2(530, -124), Vector2(610, -134)]
const WANT := {"bow": [-118.0, 2.0], "bit": [-92.0, 1.0]}   # each piece's shadow on the plate: how high, how large
const CLOSE := 5.0                  # a shadow this near its outline is on it...
const ALIKE := 0.15                 # ...if its size is this near too
const LEDGE := Rect2(0, -190, 70, 14)
## where a piece can be: the pegs, then the shelf, then the floor where the bow and the stray lie today
const SHELF := 5
const SPOTS: Array[Vector2] = [Vector2(280, 0), Vector2(350, 0), Vector2(440, 0), Vector2(530, 0), Vector2(610, 0), Vector2(30, -190), Vector2(485, 0), Vector2(570, 0)]
const HOLD := 1.0                   # the shadows lie on the plate this long, and it turns
const PLATE_X := FACE + 26.0
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const SAND := CrackRoom.SAND
const WOOD := Color(0.28, 0.19, 0.13)
const BRASS := Color(0.78, 0.6, 0.32)
const SHADE := Color(0.03, 0.02, 0.03, 0.75)

var at := {"bow": 6, "bit": SHELF, "stray": 7}   # piece -> its spot; -1 is in his hand
var open := false
var on_lock := 0.0
var swing := 0.0
var _spots: Array[Interactable] = []
var _reader := Interactable.new()
var _t := 0.0
@onready var world: Yesterday = get_parent()
@onready var candle: TraceThing = $"../Candle"
@onready var whole: TraceThing = $"../Key"
@onready var ledgers: TraceThing = $"../Ledgers"

func _ready() -> void:
	var body := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = LEDGE.size
	c.shape = s
	c.position = LEDGE.get_center()
	body.add_child(c)
	add_child(body)
	for i in SPOTS.size():
		var it := Interactable.new()
		it.position = SPOTS[i]
		it.reach = 32.0
		add_child(it)
		it.used.connect(func(_by): _swap(i))
		_spots.append(it)
	_reader.prompt = "اقرا السجل"
	_reader.reach = 40.0
	_reader.position = Vector2(FACE + 50, 0)
	add_child(_reader)
	_reader.used.connect(func(_by):
		Sound.play(&"page", global_position + Vector2(FACE + 50, -60))
		read.emit())
	if is_solved():
		at = {"bow": 2, "bit": 3, "stray": 7}
		swing = 1.0
		_open_now.call_deferred()

func _say(lines: Array) -> void:
	world.say(lines)

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

## the piece at a spot (-1: in his hand), or "". While the key hangs whole, its two halves are nowhere else.
func piece_at(spot: int) -> String:
	for p in at:
		if at[p] == spot and (p == "stray" or not whole.back):
			return p
	return ""

## takes what is there, leaves what he carries, or changes one for the other
func _swap(spot: int) -> void:
	var there := piece_at(spot)
	var mine := piece_at(-1)
	if there != "":
		at[there] = -1
	if mine != "":
		at[mine] = spot
	Sound.play(&"tap" if mine != "" else &"pickup", _spots[spot].global_position, 0.05)

## every shadow a thing hung at p throws on the case's front: [height, size]
func shadows(p: Vector2) -> Array:
	var out := [[p.y + SUN * (FACE - p.x), 1.0]]
	if candle.back:
		var s := (FACE - FLAME.x) / (p.x - FLAME.x)
		out.append([FLAME.y + (p.y - FLAME.y) * s, s])
	return out

## the piece's shadow lies on its half of the outline
func fits(piece: String) -> bool:
	if at[piece] < 0 or at[piece] >= PEGS.size() or whole.back:
		return false
	return shadows(PEGS[at[piece]]).any(func(s): return absf(s[0] - WANT[piece][0]) < CLOSE and absf(s[1] / WANT[piece][1] - 1.0) < ALIKE)

func _open_now() -> void:
	open = true
	on_lock = HOLD
	candle.fix()
	for t in [whole, ledgers]:
		t.fixed = true
		t.enabled = false

func _process(delta: float) -> void:
	_t += delta
	var mine := piece_at(-1)
	for i in SPOTS.size():
		var there := piece_at(i)
		_spots[i].enabled = not open and (there != "" or mine != "")
		_spots[i].prompt = "بدّلها" if there != "" and mine != "" else ("خذها" if there != "" else ("علّقها" if i < PEGS.size() else "ضعها"))
	if not open:
		var there := fits("bow") and fits("bit")
		on_lock = move_toward(on_lock, HOLD if there else 0.0, delta * (1.0 if there else 3.0))
		if on_lock >= HOLD:
			_open_now()
			Sound.play(&"lever", global_position + Vector2(PLATE_X, -100), 0.05)
			Sound.play(&"reveal", global_position + Vector2(PLATE_X, -80))
	swing = move_toward(swing, 1.0 if open else 0.0, delta * 1.2)
	_reader.enabled = open and swing > 0.8
	if OnScreen.near(self, 900.0, Vector2(400, -150)):
		queue_redraw()

## a piece of a key, hanging from p: the bow and its neck, or a bit, two teeth on the true one, three on the stray
static func piece(on: CanvasItem, kind: String, p: Vector2, s: float, col: Color) -> void:
	if kind == "bow":
		on.draw_arc(p, 5.0 * s, 0, TAU, 20, col, 2.2 * s, true)
		on.draw_line(p + Vector2(0, 5) * s, p + Vector2(0, 13) * s, col, 2.2 * s)
		return
	on.draw_line(p, p + Vector2(0, 24) * s, col, 3.0 * s)
	for y in ([14.0, 21.0] if kind == "bit" else [7.0, 14.0, 21.0]):
		on.draw_line(p + Vector2(0, y) * s, p + Vector2(8 if kind == "bit" else -8, y) * s, col, 3.0 * s)

func _draw() -> void:
	# shelves of ledgers along the back wall
	Strata.wall(self, Rect2(0, -360, 900, 360), Color(0.13, 0.1, 0.09), Strata.Kind.EARTH)
	for row in 2:
		var y := -330.0 + row * 80.0
		Painted.beam(self, Rect2(76, y + 60, 804, 8), WOOD.darkened(0.2))
		var x := 82.0
		var n := 0
		while x < 870.0:
			var w := 10.0 + fmod(n * 7.3, 9.0)
			var h := 40.0 + fmod(n * 5.1, 18.0)
			Painted.slab(self, Rect2(x, y + 60 - h, w, h), [Color(0.36, 0.2, 0.16), Color(0.24, 0.26, 0.3), Color(0.4, 0.33, 0.2), Color(0.2, 0.24, 0.18)][n % 4].darkened(0.35))
			x += w + 2.0
			n += 1
	# the west window, the sun sitting low in it, and its light lying long across the room
	var win := Rect2(6, -330, 30, 120)
	Painted.slab(self, win, Color(0.95, 0.62, 0.34))
	draw_circle(Vector2(21, -250), 11.0, Color(1.0, 0.82, 0.5))
	draw_rect(win, WOOD.darkened(0.3), false, 4.0)
	draw_line(Vector2(21, -330), Vector2(21, -210), WOOD.darkened(0.3), 3.0)
	Painted.cut(self, PackedVector2Array([Vector2(36, -330), Vector2(36, -210), Vector2(FACE, -20), Vector2(FACE, -180)]), Color(1.0, 0.66, 0.36, 0.08))
	SoftGlow.paint(self, Vector2(40, -270), 120.0, Color(1.0, 0.6, 0.3, 0.12))
	# the shelf the bit fell on
	Painted.beam(self, LEDGE, WOOD.lightened(0.05))
	draw_line(LEDGE.position, Vector2(LEDGE.end.x, LEDGE.position.y), DUSK, 2.0)
	# the case, its front pale enough to read a shadow on
	var r := Rect2(FACE, -160, 100, 160)
	Painted.beam(self, r, WOOD.lightened(0.12))
	draw_rect(r, WOOD.darkened(0.4), false, 3.0)
	var inside := Rect2(FACE + 54, -146, 38, 92)
	Painted.slab(self, inside, Color(0.06, 0.05, 0.05))
	Painted.slab(self, Rect2(inside.position + Vector2(5, 52), Vector2(28, 32)), Color(0.4, 0.26, 0.18))   # the record
	Painted.slab(self, Rect2(inside.position + Vector2(7, 52), Vector2(24, 3)), Color(0.88, 0.83, 0.72))
	if open:
		SoftGlow.paint(self, inside.get_center(), 70.0, Color(DUSK, 0.3 * swing))
	Painted.beam(self, Rect2(inside.position, Vector2(inside.size.x * (1.0 - swing * 0.85), inside.size.y)), WOOD.lightened(0.06))
	# the lock: a brass plate with the key's shadow outlined on it
	var plate := Rect2(PLATE_X - 19, -138, 40, 78)
	Painted.slab(self, plate, BRASS.darkened(0.1 if on_lock > 0.0 else 0.25))
	draw_rect(plate, Color(0.1, 0.08, 0.06), false, 1.5)
	var line := Color(0.98, 0.9, 0.7, 0.75)
	draw_arc(Vector2(PLATE_X, WANT.bow[0]), 12.5, 0, TAU, 24, line, 1.2, true)
	draw_arc(Vector2(PLATE_X, WANT.bow[0]), 7.0, 0, TAU, 24, line, 1.0, true)
	for sx in [-3.0, 3.0]:
		draw_line(Vector2(PLATE_X + sx, WANT.bow[0] + 12), Vector2(PLATE_X + sx, WANT.bit[0]), line, 1.0)
	piece(self, "bit", Vector2(PLATE_X, WANT.bit[0]), 1.0, Color(line, 0.45))
	if on_lock > 0.0:
		SoftGlow.paint(self, plate.get_center(), 60.0, Color(DUSK, 0.4 * on_lock / HOLD))
	# the pegs, each on its own chain from the shelf above
	for p in PEGS:
		draw_line(Vector2(p.x, -190), p + Vector2(0, -10), Color(0.4, 0.36, 0.34), 1.5)
		draw_arc(p + Vector2(0, -7), 4.0, -0.5, PI, 8, Color(0.62, 0.56, 0.5), 2.0)
	# the shadows on the case, then the pieces themselves
	for i in PEGS.size():
		var p := piece_at(i)
		if p != "":
			_throw(p, PEGS[i])
	if whole.back:
		var hook := whole.position - position + Vector2(0, -78)
		_throw("bow", hook)
		_throw("bit", hook + Vector2(0, 13))
	for i in SPOTS.size():
		var p := piece_at(i)
		var spot := PEGS[i] if i < PEGS.size() else SPOTS[i] + Vector2(0, -26)
		if _spots[i].highlighted:
			SoftGlow.paint(self, spot, 40.0, Color(DUSK, 0.3))
		if p != "":
			_solid(p, spot)
	var mine := piece_at(-1)
	if mine != "":
		_solid(mine, world.wanderer.global_position - global_position + Vector2(0, -84))

func _solid(kind: String, p: Vector2) -> void:
	piece(self, kind, p, 1.5, SAND if kind == "stray" else BRASS.lightened(0.15))
	if kind == "stray":   # sand still running off it, as from the cracks that were not this floor's
		for k in 3:
			var u := fposmod(_t * 0.5 + k / 3.0, 1.0)
			draw_circle(p + Vector2(sin(k * 2.0) * 5.0, 24.0 + u * 14.0), 1.4, Color(SAND, 1.0 - u))

func _throw(kind: String, p: Vector2) -> void:
	for s in shadows(p):
		if s[0] > -165.0 and s[0] < -8.0:
			piece(self, kind, Vector2(PLATE_X, s[0]), s[1], SHADE if s[1] < 4.0 else Color(SHADE, 0.35))
