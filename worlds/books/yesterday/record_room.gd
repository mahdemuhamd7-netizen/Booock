class_name RecordRoom
extends Node2D
## The room of the record. The last of the sunset comes in low through the west window, so everything in
## the room throws a long shadow east, across the floor and up the front of the case where the record lies.
## The case has one lock, a brass plate with the outline of a key's shadow on it, high up: put the key's
## shadow there and the lock turns. The low sun alone lays every shadow near the floor. But in this room
## each thing keeps its own time (touch it again and it comes home to today), and yesterday the candle
## here was burning: its flame, close and low, throws what stands behind it higher up the case.
## The candle burning and the key on its hook, both as they were yesterday: the key's shadow climbs onto the
## lock. The quill, standing yesterday in its ink, throws a shadow too, but not one the lock knows.

signal read

const KEY := "record"
const PLACE := 6
const CASE_X := 680.0
const FACE := CASE_X - 50.0         # the case's front, where the shadows climb
const LOCK := Vector2(FACE, -100.0)
const SUN := Vector2(1.0, 0.2)      # low, from the west window
const CANDLE_X := 160.0
const KEY_X := 340.0
const QUILL_X := 500.0
const HOLD := 1.0                   # the shadow lies on the lock this long, and it turns
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const WOOD := Color(0.28, 0.19, 0.13)
const BRASS := Color(0.78, 0.6, 0.32)
const SHADE := Color(0.03, 0.02, 0.03, 0.55)

var things := {}           # name -> TraceThing
var open := false
var on_lock := 0.0         # how long the key's shadow has lain on the lock
var swing := 0.0
var _reader: Interactable
var _t := 0.0
@onready var world: Yesterday = get_parent()

func _ready() -> void:
	for k in ["candle", "key", "quill"]:
		things[k] = get_node_or_null("../" + k.capitalize()) as TraceThing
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

func back(k: String) -> bool:
	return things.get(k) != null and things[k].back

func _open_now() -> void:
	open = true
	on_lock = HOLD
	for k in things:
		if things[k]:
			things[k].fix()

## where a point's shadow lands, cast from the light: up the case's front, or on the floor before it
func cast(p: Vector2, flame: bool) -> Vector2:
	var d := (p - flame_at()).normalized() if flame else SUN.normalized()
	if d.x > 0.001:
		var y := p.y + d.y * (FACE - p.x) / d.x
		if y < 0.0 and p.x < FACE:
			return Vector2(FACE, y)
	if d.y > 0.001:
		return Vector2(p.x - p.y * d.x / d.y, 0.0)
	return Vector2(FACE, p.y)

func flame_at() -> Vector2:
	return Vector2(CANDLE_X, -64.0)

## the key's shadow, where its ring falls, by the light that throws it
func key_shadow() -> Vector2:
	var ring := Vector2(KEY_X, -78.0) if back("key") else Vector2(KEY_X, -14.0)
	return cast(ring, back("candle"))

func _process(delta: float) -> void:
	_t += delta
	if not open:
		var there := back("key") and key_shadow().distance_to(LOCK) < 10.0
		on_lock = move_toward(on_lock, HOLD if there else 0.0, delta * (1.0 if there else 3.0))
		if on_lock >= HOLD:
			_open_now()
			Sound.play(&"lever", global_position + LOCK, 0.05)
			Sound.play(&"reveal", global_position + Vector2(CASE_X, -80))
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
	# the west window, the sun sitting low in it, and its light lying long across the floor
	var win := Rect2(6, -200, 30, 150)
	draw_rect(win, Color(0.95, 0.62, 0.34))
	draw_circle(Vector2(21, -80), 11.0, Color(1.0, 0.82, 0.5))
	draw_rect(win, WOOD.darkened(0.3), false, 4.0)
	draw_line(Vector2(21, -200), Vector2(21, -50), WOOD.darkened(0.3), 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(36, -200), Vector2(36, -50), Vector2(FACE, 0), Vector2(FACE, -80)]), Color(1.0, 0.66, 0.36, 0.08))
	SoftGlow.paint(self, Vector2(40, -120), 120.0, Color(1.0, 0.6, 0.3, 0.12))
	var lit := back("candle")
	# the shadows, each thing's thrown by whichever light reaches it
	_shadow_of_key(lit)
	_shadow_of_quill(lit)
	if not lit:
		_streak(Vector2(CANDLE_X, 0), cast(Vector2(CANDLE_X, -46.0), false), 14.0)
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
	# the shadows that climb the case's front lie over it
	_face_shadows(lit)
	# the lock: a brass plate with a key's shadow drawn on it, high on the case's front
	var c := LOCK + Vector2(10, 0)
	draw_rect(Rect2(c - Vector2(12, 16), Vector2(24, 32)), BRASS.darkened(0.15 if on_lock > 0.0 else 0.4))
	draw_rect(Rect2(c - Vector2(12, 16), Vector2(24, 32)), Color(0.1, 0.08, 0.06), false, 1.5)
	var hint := world.hinting(PLACE) and not open
	var oc := Color(0.1, 0.08, 0.06, 0.8) if not hint else Color(DUSK, 0.6 + 0.3 * sin(_t * 3.0))
	draw_arc(c + Vector2(0, -6), 5.0, 0, TAU, 12, oc, 1.2, true)
	draw_line(c + Vector2(0, -1), c + Vector2(0, 11), oc, 1.2)
	draw_line(c + Vector2(0, 8), c + Vector2(4, 8), oc, 1.2)
	if on_lock > 0.0:
		SoftGlow.paint(self, c, 30.0, Color(BRASS, 0.3 * on_lock / HOLD))
	if hint:
		# a faint line from the flame, past the hook, to the lock
		for k in 12:
			var u := k / 11.0
			draw_circle(flame_at().lerp(LOCK, u), 1.2, Color(DUSK, 0.35))
	if _reader.highlighted:
		SoftGlow.paint(self, inside.get_center(), 60.0, Color(DUSK, 0.25))

## a long soft streak of shadow from a thing's foot to where its top's shadow falls
func _streak(foot: Vector2, tip: Vector2, w: float) -> void:
	var end := Vector2(minf(tip.x, FACE), 0.0)
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-w * 0.5, 0), foot + Vector2(w * 0.5, 0), end + Vector2(0, 0), end + Vector2(0, -3)]), SHADE)

func _shadow_of_key(lit: bool) -> void:
	if back("key"):
		var tip := cast(Vector2(KEY_X, -54.0), lit)
		_streak(Vector2(KEY_X + 4, 0), tip, 10.0)
	else:
		_streak(Vector2(KEY_X + 8, 0), cast(Vector2(KEY_X + 10, -14.0), lit), 8.0)

func _shadow_of_quill(lit: bool) -> void:
	_streak(Vector2(QUILL_X, 0), cast(Vector2(QUILL_X, -14.0), lit), 16.0)
	if back("quill"):
		_streak(Vector2(QUILL_X + 4, 0), cast(Vector2(QUILL_X + 10, -58.0), lit), 4.0)

## what climbs the case's front: the key's ring and stem, the quill's feather
func _face_shadows(lit: bool) -> void:
	if back("key"):
		var ring := key_shadow()
		var stem := cast(Vector2(KEY_X, -54.0), lit)
		if ring.x >= FACE - 0.5:
			draw_arc(ring + Vector2(10, 0), 5.0, 0, TAU, 12, Color(SHADE, 0.85), 2.5, true)
			if stem.x >= FACE - 0.5:
				draw_line(ring + Vector2(10, 5), stem + Vector2(10, 0), Color(SHADE, 0.85), 2.5)
	if back("quill"):
		var top := cast(Vector2(QUILL_X + 10, -58.0), lit)
		var low := cast(Vector2(QUILL_X, -14.0), lit)
		if top.x >= FACE - 0.5:
			var from := Vector2(FACE + 10, minf(low.y, 0.0))
			draw_line(from, top + Vector2(10, 0), Color(SHADE, 0.8), 2.5)
			draw_colored_polygon(PackedVector2Array([top + Vector2(10, 0), top + Vector2(4, 14), top + Vector2(14, 14)]), Color(SHADE, 0.8))
