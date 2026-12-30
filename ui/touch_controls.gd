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
## the game itself on a computer: a mouse is no finger, so its clicks do not call the painted controls (from the editor they do, to try them)
static var mouse := OS.has_feature("template") and OS.has_feature("pc")
## he is playing with the keys: the painted controls stand aside until a finger touches the glass
static var by_keys := mouse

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

## the phone's notch insets, read from the Settings autoload by path so this script compiles on its own
func _insets() -> Vector2:
	var st := get_node_or_null("/root/Settings")
	return st.safe_insets() if st else Vector2.ZERO

func buttons() -> Dictionary:
	var s := get_viewport_rect().size - Vector2(_insets().y, 0)   # clear of a notch on the right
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
	return get_viewport_rect().size - Vector2(_insets().y, 0) - Vector2(300, 245) * size_by

func button_center(name: String) -> Vector2:
	return buttons()[name][0]

## where the movement circle rests when no thumb is on it
func stick_home() -> Vector2:
	return Vector2(_insets().x + 150 * size_by, get_viewport_rect().size.y - 150 * size_by)

func _in_stick_area(p: Vector2) -> bool:
	var s := get_viewport_rect().size
	return p.x < s.x * STICK_AREA.x and p.y > s.y * STICK_AREA.y

func _move_stick(p: Vector2) -> void:
	# the circle comes along with a thumb that goes past its edge, so turning back is always a short way
	_stick_base = p - (p - _stick_base).limit_length(STICK_R * size_by)
	_stick_vec = (p - _stick_base) / (STICK_R * size_by)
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
	if mouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		by_keys = false
	elif event is InputEventKey and event.pressed and ACTIONS.values().any(func(a): return event.is_action(a)):
		by_keys = true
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
	elif event is InputEventScreenDrag and _touches.get(event.index, "") in SLIDES:
		var b := _hit(event.position)
		if b in SLIDES and b != _touches[event.index]:
			_touches[event.index] = b
			_sync()

const SLIDES := ["jump", "attack", "dash"]      # a thumb may slide from one of these to another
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

## Leaving the game with a thumb down (a call, another app): the phone may never tell of its lifting.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_release_all()

func _release_all() -> void:
	_touches.clear()
	_stick_id = -1
	_stick_vec = Vector2.ZERO
	_sync()

func _process(delta: float) -> void:
	_talk_alpha = move_toward(_talk_alpha, 1.0 if _talk_shown else 0.0, delta * 5.0)
	var shows := [_talk_alpha, _talk_label, _talk_shown, by_keys, size_by, strength, size, _insets()]
	if shows != _shows:           # fingers and buttons ask for their own redraw
		_shows = shows
		queue_redraw()

var _shows := []                  # what the last picture of the controls was made from

func _draw() -> void:
	self_modulate.a = 1.0 if by_keys else strength
	if by_keys:
		_key_prompt()
		return
	# movement circle
	var base := _stick_base if _stick_id >= 0 else stick_home()
	var active := _stick_id >= 0
	var stick := STICK_R * size_by
	var there := Color(1, 1, 1, 0.8 if active else 0.5)
	Painted.mid(self, Painted.of(Painted.UI, "ring"), base, (stick + 14.0) * 2.0, there)
	Painted.mid(self, Painted.of(Painted.UI, "knob"), base + _stick_vec * stick, 72.0 * size_by, Color(1, 1, 1, 1.0 if active else 0.7))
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
		_disc(c, r, down, a)
		var ink := Color(INK_PALE, (1.0 if down else 0.85) * a)
		var u := r * 0.42
		match name:
			"jump": _sign("jump", c, u, a, down)
			"attack": _sign("slash", c, u, a, down)
			"dash": _sign("dash", c, u, a, down)
			"stop": _sign("watch", c, u, a, down)
			"talk": _icon_interact(c, u, ink, _talk_label)

const SIGNS := {"تكلّم": "talk", "افتح الكتاب": "book", "تأمّل": "eye", "ادخل": "door", "عودة للمكتبة": "door", "اسمع": "ear",
	"شغّل الآلة": "gear", "أوقف الآلة": "gear", "أدر": "gear", "اقلب": "gear", "اسحب": "gear", "بدّل": "swap"}

## the controls' own look: no words, a drawn sign on each, ink discs with a lamplit rim like the Wanderer's
const INK_PALE := Color(0.95, 0.9, 0.8)
const AMBER := Color(0.97, 0.74, 0.44)

func _disc(c: Vector2, r: float, down: bool, a: float) -> void:
	Painted.mid(self, Painted.of(Painted.UI, "button"), c, r * (1.94 if down else 2.06), Color(1.25, 1.15, 1.0, 0.95 * a) if down else Color(1, 1, 1, 0.68 * a))

func _sign(name: String, c: Vector2, u: float, a: float, down := false) -> void:
	Painted.mid(self, Painted.of(Painted.UI, name), c, u * 2.3, Color(1, 1, 1, a if down else 0.9 * a))

## the interact button shows what the thing at hand will do, as a sign
func _icon_interact(c: Vector2, u: float, col: Color, label: String) -> void:
	var t := label
	var thin := maxf(2.2, u * 0.18)
	var name: String = SIGNS.get(t, "")
	if name != "":
		_sign(name, c, u, col.a)
	elif t == "رجّعه لأمس":
		# an arc turning back on itself: yesterday
		draw_arc(c, u * 0.85, -PI * 0.2, PI * 1.35, 24, col, thin, true)
		var tip := c + Vector2.from_angle(-PI * 0.2) * u * 0.85
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-u * 0.35, -u * 0.25), tip + Vector2(u * 0.3, -u * 0.2), tip + Vector2(0, u * 0.35)]), col)
		draw_circle(c, u * 0.22, Color(AMBER, col.a))
	elif t == "اصعد" or t == "انزل" or t == "نادِ المصعد":
		var up := t != "انزل"
		draw_rect(Rect2(c + Vector2(-u * 0.7, -u * 0.9), Vector2(u * 1.4, u * 1.8)), col, false, thin)
		var dy := -1.0 if up else 1.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, u * 0.5 * dy), c + Vector2(-u * 0.4, -u * 0.1 * dy), c + Vector2(u * 0.4, -u * 0.1 * dy)]), Color(AMBER, col.a))
	elif t == "الساعات" or t == "الدقائق":
		draw_arc(c, u * 0.95, 0, TAU, 30, col, thin, true)
		var hour := t == "الساعات"
		draw_line(c, c + Vector2(0, -u * 0.45), Color(AMBER, col.a) if hour else Color(col, col.a * 0.4), 3.5 if hour else 2.0, true)
		draw_line(c, c + Vector2(u * 0.72, 0), Color(AMBER, col.a) if not hour else Color(col, col.a * 0.4), 3.5 if not hour else 2.0, true)
	else:
		# a hand: take, put down, use; and a page or a book, whatever its words
		_sign("book" if t.begins_with("اقر") else "hand", c, u, col.a)
		if t == "حط هنا":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, u * 1.45), c + Vector2(-u * 0.3, u * 1.1), c + Vector2(u * 0.3, u * 1.1)]), Color(AMBER, col.a))

## what E would do, in words
func _key_prompt() -> void:
	if _talk_alpha <= 0.01:
		return
	var words := tr(_talk_label)
	var w := Ink.bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var c := Vector2(size.x * 0.5, size.y - 70.0)
	Ink.stroke(self, Rect2(c.x - w * 0.5 - 62, c.y - 26, w + 124, 48), 1.0, Color(Ink.INK, 0.92 * _talk_alpha), Color(Ink.GOLD, 0.8 * _talk_alpha), 5)
	_disc(c + Vector2(-w * 0.5 - 26, -3), 22.0, false, _talk_alpha)
	draw_string(Ink.bold(), c + Vector2(-w * 0.5 - 46, 6), "E", HORIZONTAL_ALIGNMENT_CENTER, 40, 24, Color(INK_PALE, _talk_alpha))
	draw_string(Ink.bold(), c + Vector2(-w * 0.5 + 12, 7), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(Ink.PAPER, _talk_alpha), TextServer.JUSTIFICATION_NONE, Lang.direction())

func _label(c: Vector2, text: String, size: int, col: Color) -> void:
	text = tr(text)
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x
	draw_string(_font, c + Vector2(-w / 2, size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, -1, size, col)
