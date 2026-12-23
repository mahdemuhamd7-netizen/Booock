class_name TouchControls
extends Control
## On-screen buttons. Each finger is tracked by its touch index, so walking and jumping work together,
## and a finger can slide from one arrow to the other.

const R_MOVE := 62.0
const R_JUMP := 74.0
const R_TALK := 58.0
const R_ACT := 54.0

var _touches := {}           # touch index -> button name
var _pressed := {}           # button name -> true
var _talk_shown := false
var _talk_alpha := 0.0
var _font: Font

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()
	visibility_changed.connect(func(): if not visible: _release_all())

func set_talk_visible(on: bool) -> void:
	_talk_shown = on
	if not on:
		for i in _touches.keys():
			if _touches[i] == "talk":
				_touches.erase(i)
		_sync()

func buttons() -> Dictionary:
	var s := get_viewport_rect().size
	var out := {
		"left": [Vector2(120, s.y - 110), R_MOVE, "move_left"],
		"right": [Vector2(270, s.y - 110), R_MOVE, "move_right"],
		"jump": [Vector2(s.x - 130, s.y - 120), R_JUMP, "jump"],
		"attack": [Vector2(s.x - 290, s.y - 95), R_ACT, "attack"],
		"dash": [Vector2(s.x - 150, s.y - 285), R_ACT, "dash"],
	}
	if _talk_shown:
		out["talk"] = [Vector2(s.x - 300, s.y - 245), R_TALK, "interact"]
	return out

func button_center(name: String) -> Vector2:
	return buttons()[name][0]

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
		if event.pressed:
			var b := _hit(event.position)
			if b != "":
				_touches[event.index] = b
				_sync()
				get_viewport().set_input_as_handled()
		elif _touches.has(event.index):
			_touches.erase(event.index)
			_sync()
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var old: String = _touches[event.index]
		var now := _hit(event.position)
		if now != old and (old in ["left", "right"]) and (now in ["left", "right"]):
			_touches[event.index] = now
			_sync()

const ACTIONS := {"left": "move_left", "right": "move_right", "jump": "jump", "talk": "interact", "attack": "attack", "dash": "dash"}

## Presses exactly the actions whose buttons have at least one finger on them.
func _sync() -> void:
	var now := {}
	for i in _touches:
		now[_touches[i]] = true
	for name in ACTIONS:
		if now.has(name) and not _pressed.has(name):
			Input.action_press(ACTIONS[name])
		elif not now.has(name) and _pressed.has(name):
			Input.action_release(ACTIONS[name])
	_pressed = now
	queue_redraw()

func _release_all() -> void:
	_touches.clear()
	_sync()

func _process(delta: float) -> void:
	_talk_alpha = move_toward(_talk_alpha, 1.0 if _talk_shown else 0.0, delta * 5.0)
	queue_redraw()

func _draw() -> void:
	var all := buttons()
	all["talk"] = [Vector2(get_viewport_rect().size.x - 300, get_viewport_rect().size.y - 245), R_TALK, "interact"]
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
			"left", "right":
				var d := -1.0 if name == "left" else 1.0
				draw_colored_polygon(PackedVector2Array([c + Vector2(18 * d, 0), c + Vector2(-12 * d, -18), c + Vector2(-12 * d, 18)]), ink)
			"jump":
				_label(c, "قفز", 30, ink)
			"talk":
				_label(c, "تكلّم", 26, ink)
			"attack":
				_label(c, "ضربة", 24, ink)
			"dash":
				_label(c, "اندفاع", 22, ink)

func _label(c: Vector2, text: String, size: int, col: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x
	draw_string(_font, c + Vector2(-w / 2, size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, -1, size, col)
