class_name TouchControls
extends Control
## On-screen controls: a movement circle on the left (it appears where the thumb lands) and buttons on the right.
## Each finger is tracked by its touch index, so moving and jumping work together.

const R_JUMP := 74.0
const R_TALK := 58.0
const R_ACT := 54.0
const STICK_R := 80.0          # how far the knob can go from the centre
const STICK_DEAD := 0.3        # less than this much push does nothing
const STICK_AREA := Vector2(0.45, 0.35)   # the stick starts anywhere left of 45% across and below 35% down

## the player's settings: how big the controls are and how clearly they show
static var size_by := 1.0
static var strength := 1.0

var _stick_id := -1
var _stick_base := Vector2.ZERO
var _stick_vec := Vector2.ZERO

var _touches := {}           # touch index -> button name
var _pressed := {}           # button name -> true
var _talk_shown := false
var _talk_label := "تكلّم"
var _talk_alpha := 0.0
var _font: Font

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()
	visibility_changed.connect(func(): if not visible: _release_all())

func set_talk_visible(on: bool) -> void:
	set_interact("تكلّم" if on else "")

## Shows the interact button with this label, or hides it for an empty label.
func set_interact(label: String) -> void:
	var on := label != ""
	if on:
		_talk_label = label
	_talk_shown = on
	if not on:
		for i in _touches.keys():
			if _touches[i] == "talk":
				_touches.erase(i)
		_sync()

var _dash_shown := true
var _stop_shown := false

## The time-stop button shows only once the pocket watch is found.
func set_stop_visible(on: bool) -> void:
	_stop_shown = on
	if not on:
		for i in _touches.keys():
			if _touches[i] == "stop":
				_touches.erase(i)
		_sync()
	queue_redraw()

## The dash button shows only once the dash is earned.
func set_dash_visible(on: bool) -> void:
	_dash_shown = on
	if not on:
		for i in _touches.keys():
			if _touches[i] == "dash":
				_touches.erase(i)
		_sync()
	queue_redraw()

func buttons() -> Dictionary:
	var s := get_viewport_rect().size
	# measured from the corner, so the whole cluster grows and shrinks round it
	var k := size_by
	var out := {
		"jump": [s - Vector2(130, 120) * k, R_JUMP * k, "jump"],
		"attack": [s - Vector2(290, 95) * k, R_ACT * k, "attack"],
	}
	if _dash_shown:
		out["dash"] = [s - Vector2(150, 285) * k, R_ACT * k, "dash"]
	if _stop_shown:
		out["stop"] = [s - Vector2(440, 105) * k, R_ACT * k, "time_stop"]
	if _talk_shown:
		out["talk"] = [_talk_at(), R_TALK * k, "interact"]
	return out

func _talk_at() -> Vector2:
	return get_viewport_rect().size - Vector2(300, 245) * size_by

func button_center(name: String) -> Vector2:
	return buttons()[name][0]

## where the movement circle rests when no thumb is on it
func stick_home() -> Vector2:
	return Vector2(150 * size_by, get_viewport_rect().size.y - 150 * size_by)

func _in_stick_area(p: Vector2) -> bool:
	var s := get_viewport_rect().size
	return p.x < s.x * STICK_AREA.x and p.y > s.y * STICK_AREA.y

func _move_stick(p: Vector2) -> void:
	_stick_vec = ((p - _stick_base) / (STICK_R * size_by)).limit_length(1.0)
	_sync()

func _hit(pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for name in buttons():
		var b: Array = buttons()[name]
		var d := pos.distance_to(b[0])
		if d < b[1] * 1.25 and d < best_d:   # a little bigger than drawn, thumbs are not precise
			best = name
			best_d = d
	return best

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _stick_id < 0 and _hit(event.position) == "" and _in_stick_area(event.position):
			_stick_id = event.index
			_stick_base = event.position
			_move_stick(event.position)
			get_viewport().set_input_as_handled()
			return
		if not event.pressed and event.index == _stick_id:
			_stick_id = -1
			_stick_vec = Vector2.ZERO
			_sync()
			return
		if event.pressed:
			var b := _hit(event.position)
			if b != "":
				_touches[event.index] = b
				_sync()
				get_viewport().set_input_as_handled()
		elif _touches.has(event.index):
			_touches.erase(event.index)
			_sync()
	elif event is InputEventScreenDrag and event.index == _stick_id:
		_move_stick(event.position)

const ACTIONS := {"left": "move_left", "right": "move_right", "up": "move_up", "down": "move_down", "jump": "jump", "talk": "interact", "attack": "attack", "dash": "dash", "stop": "time_stop"}

## Presses exactly the actions whose buttons have at least one finger on them.
func _sync() -> void:
	var now := {}
	for i in _touches:
		now[_touches[i]] = true
	if _stick_vec.x > STICK_DEAD:
		now["right"] = true
	elif _stick_vec.x < -STICK_DEAD:
		now["left"] = true
	if _stick_vec.y < -0.5:
		now["up"] = true
	elif _stick_vec.y > 0.5:
		now["down"] = true
	for name in ACTIONS:
		if now.has(name) and not _pressed.has(name):
			Input.action_press(ACTIONS[name])
		elif not now.has(name) and _pressed.has(name):
			Input.action_release(ACTIONS[name])
	_pressed = now
	queue_redraw()

func _release_all() -> void:
	_touches.clear()
	_stick_id = -1
	_stick_vec = Vector2.ZERO
	_sync()

func _process(delta: float) -> void:
	_talk_alpha = move_toward(_talk_alpha, 1.0 if _talk_shown else 0.0, delta * 5.0)
	queue_redraw()

func _draw() -> void:
	self_modulate.a = strength
	# movement circle
	var base := _stick_base if _stick_id >= 0 else stick_home()
	var active := _stick_id >= 0
	var stick := STICK_R * size_by
	draw_circle(base, stick + 10.0, Color(0, 0, 0, 0.4 if active else 0.25))
	draw_arc(base, stick + 10.0, 0, TAU, 64, Color(1, 1, 1, 0.7 if active else 0.4), 2.0, true)
	draw_arc(base + Vector2(1.5, -1), stick + 6.0, 0.3, TAU - 0.2, 56, Color(1, 1, 1, 0.18), 1.0, true)
	var knob := base + _stick_vec * stick
	draw_circle(knob, 34.0 * size_by, Color(1, 1, 1, 0.28 if active else 0.16))
	draw_arc(knob, 34.0 * size_by, 0, TAU, 40, Color(1, 1, 1, 0.9 if active else 0.55), 2.0, true)
	var all := buttons()
	all["talk"] = [_talk_at(), R_TALK * size_by, "interact"]
	for name in all:
		var b: Array = all[name]
		var a := 1.0 if name != "talk" else _talk_alpha
		if a <= 0.01:
			continue
		var down := _pressed.has(name)
		var c: Vector2 = b[0]
		var r: float = b[1]
		draw_circle(c, r, Color(0, 0, 0, (0.55 if down else 0.35) * a))
		# hand-drawn look: two slightly different rings
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, (0.95 if down else 0.6) * a), 2.0, true)
		draw_arc(c + Vector2(1.5, -1), r - 3, 0.3, TAU - 0.2, 40, Color(1, 1, 1, 0.25 * a), 1.0, true)
		var ink := Color(1, 1, 1, (1.0 if down else 0.8) * a)
		match name:
			"jump":
				_label(c, "قفز", int(30 * size_by), ink)
			"talk":
				_label(c, _talk_label, int((26 if tr(_talk_label).length() <= (6 if Lang.arabic() else 9) else 19) * size_by), ink)
			"attack":
				_label(c, "ضربة", int(24 * size_by), ink)
			"dash":
				_label(c, "اندفاع", int(22 * size_by), ink)
			"stop":
				_label(c, "إيقاف", int(22 * size_by), ink)

func _label(c: Vector2, text: String, size: int, col: Color) -> void:
	text = tr(text)
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x
	draw_string(_font, c + Vector2(-w / 2, size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, -1, size, col)
