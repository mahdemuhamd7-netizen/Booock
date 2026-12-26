class_name RecordRoom
extends Node2D
## The room of the record. The record lies in a case with three locks: a quill, a candle and a key are
## drawn on them. Yesterday someone came in here and went to the three things in turn, and the dust has
## kept the walk: you can read from the prints where they went first, where they turned and where they
## stopped. Send each thing back to yesterday in the order that walk took, and each lock opens in turn.
## Out of turn, the locks shut again.

signal read

const KEY := "record"
const PLACE := 6
const ORDER := ["quill", "candle", "key"]
const CASE_X := 680.0
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const WOOD := Color(0.28, 0.19, 0.13)
const BRASS := Color(0.78, 0.6, 0.32)

var things := {}           # name -> TraceThing
var latched := 0           # locks open, in turn
var open := false
var swing := 0.0
var _was := {}
var _reader: Interactable
var _t := 0.0
@onready var world: Yesterday = get_parent()

func _ready() -> void:
	for k in ORDER:
		var n := get_node_or_null("../" + k.capitalize()) as TraceThing
		things[k] = n
		_was[k] = n.back if n else false
	_reader = Interactable.new()
	_reader.prompt = "اقرا السجل"
	_reader.reach = 50.0
	_reader.position = Vector2(CASE_X, 0)
	add_child(_reader)
	_reader.used.connect(func(_by):
		Sound.play(&"page3", global_position + Vector2(CASE_X, -60))
		read.emit())
	if is_solved():
		_open_now()
		swing = 1.0

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func _open_now() -> void:
	latched = ORDER.size()
	open = true
	for k in ORDER:
		if things[k]:
			things[k].fix()

func _process(delta: float) -> void:
	_t += delta
	if not open:
		for k in ORDER:
			var t: TraceThing = things[k]
			if t == null:
				continue
			if t.back and not _was[k]:
				if latched < ORDER.size() and ORDER[latched] == k:
					latched += 1
					Sound.play(&"lever", global_position + Vector2(CASE_X, -70), 0.05)
				else:
					latched = 0
					Sound.play(&"skid", global_position + Vector2(CASE_X, -70), 0.05, -8.0)
				if latched == ORDER.size():
					_open_now()
					Sound.play(&"reveal", global_position + Vector2(CASE_X, -80))
			_was[k] = t.back
	swing = move_toward(swing, 1.0 if open else 0.0, delta * 1.2)
	_reader.enabled = open and swing > 0.8
	if OnScreen.near(self, 900.0, Vector2(400, -150)):
		queue_redraw()

func _draw() -> void:
	# shelves of ledgers along the back wall
	Textures.rect(self, Rect2(0, -360, 880, 360), Color(0.13, 0.1, 0.09), 0.3)
	for row in 3:
		var y := -330.0 + row * 80.0
		draw_rect(Rect2(20, y + 60, 840, 8), WOOD)
		var x := 26.0
		var n := 0
		while x < 850.0:
			var w := 10.0 + fmod(n * 7.3, 9.0)
			var h := 40.0 + fmod(n * 5.1, 18.0)
			draw_rect(Rect2(x, y + 60 - h, w, h), [Color(0.36, 0.2, 0.16), Color(0.24, 0.26, 0.3), Color(0.4, 0.33, 0.2), Color(0.2, 0.24, 0.18)][n % 4])
			x += w + 2.0
			n += 1
	# yesterday's walk, kept in the dust
	var legs := [[20.0, 500.0], [500.0, 160.0], [160.0, 340.0], [340.0, CASE_X - 30.0]]
	for j in legs.size():
		_walk(legs[j][0], legs[j][1], -4.0 - j * 5.0, j)
	for j in 3:
		var stop: float = [500.0, 160.0, 340.0][j]
		var c := Vector2(stop, -6.0 - j * 5.0)
		var glow := world.hinting(PLACE) and int(_t * 1.2) % 3 == j
		for s in [-5.0, 5.0]:
			draw_set_transform(c + Vector2(s, 0), 0.0, Vector2(0.5, 1.0) * 0.6)
			draw_circle(Vector2.ZERO, 8.0, Color(DUSK, 0.8) if glow else Color(0.05, 0.04, 0.035, 0.8))
			draw_set_transform(Vector2.ZERO)
	# the case
	var r := Rect2(CASE_X - 50, -150, 100, 150)
	draw_rect(r, WOOD)
	draw_rect(r, WOOD.darkened(0.4), false, 3.0)
	var inside := Rect2(r.position + Vector2(10, 14), Vector2(80, 80))
	draw_rect(inside, Color(0.06, 0.05, 0.05))
	draw_rect(Rect2(inside.position + Vector2(16, 40), Vector2(48, 32)), Color(0.4, 0.26, 0.18))   # the record
	draw_rect(Rect2(inside.position + Vector2(20, 40), Vector2(40, 3)), Color(0.88, 0.83, 0.72))
	if open:
		SoftGlow.paint(self, inside.get_center(), 70.0, Color(DUSK, 0.3 * swing))
	var dw := 40.0 * (1.0 - swing * 0.85)
	draw_rect(Rect2(inside.position, Vector2(dw, 80)), WOOD.lightened(0.06))
	draw_rect(Rect2(inside.end - Vector2(dw, 80), Vector2(dw, 80)), WOOD.lightened(0.06))
	for j in ORDER.size():
		var c := Vector2(CASE_X - 30 + j * 30, -40)
		var on := j < latched
		draw_circle(c, 11.0, BRASS if on else BRASS.darkened(0.5))
		draw_circle(c, 11.0, Color(0.1, 0.08, 0.06), false, 1.5)
		_symbol(["quill", "candle", "key"][j], c, Color(0.1, 0.08, 0.06))
	if _reader.highlighted:
		SoftGlow.paint(self, inside.get_center(), 60.0, Color(DUSK, 0.25))

## prints walking from a to b, toes pointing the way they went
func _walk(a: float, b: float, y: float, k: int) -> void:
	var dir := signf(b - a)
	var x := a + dir * (10.0 + k * 3.0)
	var n := 0
	while (b - x) * dir > 14.0:
		var p := Vector2(x, y + (2.0 if n % 2 == 0 else -2.0))
		draw_set_transform(p, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 5.5, Color(0.05, 0.04, 0.035, 0.6))
		draw_circle(Vector2(dir * 6.0, 0), 2.2, Color(0.05, 0.04, 0.035, 0.6))
		draw_set_transform(Vector2.ZERO)
		x += dir * 28.0
		n += 1

func _symbol(k: String, c: Vector2, col: Color) -> void:
	match k:
		"quill":
			draw_line(c + Vector2(-4, 6), c + Vector2(4, -6), col, 1.5)
			draw_line(c + Vector2(4, -6), c + Vector2(0, -2), col, 2.5)
		"candle":
			draw_rect(Rect2(c + Vector2(-2, -2), Vector2(4, 8)), col)
			draw_circle(c + Vector2(0, -5), 2.0, col)
		"key":
			draw_circle(c + Vector2(-3, 0), 3.0, col, false, 1.5)
			draw_line(c, c + Vector2(6, 0), col, 1.5)
			draw_line(c + Vector2(5, 0), c + Vector2(5, 3), col, 1.5)
