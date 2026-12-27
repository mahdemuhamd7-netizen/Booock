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
	draw_circle(knob, 34.0 * size_by, Color(0.04, 0.035, 0.035, 0.55 if active else 0.35))
	draw_circle(knob + Vector2(0, -6) * size_by, 26.0 * size_by, Color(1, 1, 1, 0.08 if active else 0.04))
	draw_arc(knob, 34.0 * size_by, 0, TAU, 40, Color(INK_PALE, 0.9 if active else 0.55), 2.0, true)
	draw_arc(knob, 30.0 * size_by, PI * 1.05, PI * 1.95, 20, Color(AMBER, 0.7 if active else 0.35), 2.0, true)
	# four small marks show the ways it can be pushed, the lower one a little brighter: down looks below
	for k in 4:
		var d := Vector2.from_angle(k * TAU / 4.0)
		draw_line(base + d * (stick - 6.0), base + d * (stick + 2.0), Color(INK_PALE, (0.55 if k == 1 else 0.3) * (1.0 if active else 0.7)), 2.0, true)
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
			"jump": _icon_jump(c, u, ink)
			"attack": _icon_attack(c, u, ink)
			"dash": _icon_dash(c, u, ink)
			"stop": _icon_watch(c, u, ink)
			"talk": _icon_interact(c, u, ink, _talk_label)

## the controls' own look: no words, a drawn sign on each, ink discs with a lamplit rim like the Wanderer's
const INK_PALE := Color(0.95, 0.9, 0.8)
const AMBER := Color(0.97, 0.74, 0.44)

func _disc(c: Vector2, r: float, down: bool, a: float) -> void:
	draw_circle(c, r, Color(0.04, 0.035, 0.035, (0.62 if down else 0.42) * a))
	draw_circle(c + Vector2(0, -r * 0.18), r * 0.78, Color(1, 1, 1, (0.06 if down else 0.03) * a))
	draw_arc(c, r, 0, TAU, 56, Color(INK_PALE, (0.9 if down else 0.5) * a), 2.0, true)
	draw_arc(c, r - 4.0, PI * 1.05, PI * 1.95, 24, Color(AMBER, (0.75 if down else 0.38) * a), 2.0, true)
	draw_arc(c + Vector2(1.5, -1), r - 2.5, 0.3, TAU - 0.2, 44, Color(1, 1, 1, 0.12 * a), 1.0, true)
	if down:
		draw_arc(c, r + 3.0, 0, TAU, 56, Color(AMBER, 0.35 * a), 3.0, true)

func _icon_jump(c: Vector2, u: float, col: Color) -> void:
	# two chevrons rising, the lower one fainter, over a short ground line
	for k in 2:
		var y := c.y + u * (0.45 - k * 0.75)
		var cc := Color(col, col.a * (0.55 if k == 0 else 1.0))
		draw_polyline(PackedVector2Array([Vector2(c.x - u * 0.8, y + u * 0.45), Vector2(c.x, y - u * 0.35), Vector2(c.x + u * 0.8, y + u * 0.45)]), cc, maxf(2.5, u * 0.22), true)
	draw_line(Vector2(c.x - u * 0.7, c.y + u * 1.05), Vector2(c.x + u * 0.7, c.y + u * 1.05), Color(col, col.a * 0.5), 2.0, true)

func _icon_attack(c: Vector2, u: float, col: Color) -> void:
	# a crescent stroke of ink with a few drops thrown off its end
	var pts := PackedVector2Array()
	for k in 13:
		var t := float(k) / 12.0
		var ang := lerpf(-2.3, 0.5, t)
		var rr := u * (1.15 - 0.25 * absf(t - 0.5))
		pts.append(c + Vector2.from_angle(ang) * rr)
	for k in range(12, -1, -1):
		var t := float(k) / 12.0
		var ang := lerpf(-2.3, 0.5, t)
		var thick := sin(PI * t) * u * 0.6
		pts.append(c + Vector2.from_angle(ang) * (u * (1.15 - 0.25 * absf(t - 0.5)) - thick))
	draw_colored_polygon(pts, col)
	for k in 3:
		draw_circle(c + Vector2.from_angle(0.75 + k * 0.28) * u * (1.15 + k * 0.12), u * (0.13 - k * 0.03), Color(AMBER, col.a))

func _icon_dash(c: Vector2, u: float, col: Color) -> void:
	for k in 3:
		var y := c.y + (k - 1) * u * 0.5
		draw_line(Vector2(c.x - u * (1.0 - k % 2 * 0.3), y), Vector2(c.x + u * 0.2, y), Color(col, col.a * (0.5 + 0.25 * (k % 2))), 2.5, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(u * 0.2, -u * 0.7), c + Vector2(u * 1.05, 0), c + Vector2(u * 0.2, u * 0.7)]), col)

func _icon_watch(c: Vector2, u: float, col: Color) -> void:
	# the pocket watch: its case, the crown and ring on top, hands stopped
	var w := c + Vector2(0, u * 0.15)
	draw_arc(w, u * 0.85, 0, TAU, 32, col, maxf(2.5, u * 0.2), true)
	draw_rect(Rect2(w + Vector2(-u * 0.14, -u * 1.25), Vector2(u * 0.28, u * 0.3)), col)
	draw_arc(w + Vector2(0, -u * 1.38), u * 0.18, 0, TAU, 12, col, 1.8, true)
	draw_line(w, w + Vector2(0, -u * 0.55), Color(AMBER, col.a), 2.5, true)
	draw_line(w, w + Vector2(u * 0.38, u * 0.12), Color(AMBER, col.a), 2.5, true)
	draw_circle(w, u * 0.1, col)

## the interact button shows what the thing at hand will do, as a sign
func _icon_interact(c: Vector2, u: float, col: Color, label: String) -> void:
	var t := label
	var thin := maxf(2.2, u * 0.18)
	if t == "تكلّم":
		var b := Rect2(c + Vector2(-u, -u * 0.75), Vector2(u * 2.0, u * 1.3))
		draw_arc(b.get_center(), u * 0.95, 0, TAU, 28, col, thin, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.45, u * 0.55), c + Vector2(-u * 0.75, u * 1.15), c + Vector2(-u * 0.05, u * 0.7)]), col)
		for k in 3:
			draw_circle(c + Vector2((k - 1) * u * 0.45, -u * 0.08), u * 0.12, col)
	elif t.begins_with("اقر") or t == "افتح الكتاب":
		# an open book
		for sd in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, u * 0.6), c + Vector2(sd * u * 1.05, u * 0.45), c + Vector2(sd * u * 1.05, -u * 0.6), c + Vector2(0, -u * 0.45)]), Color(col, col.a * 0.9))
			for k in 3:
				var y := -u * 0.25 + k * u * 0.25
				draw_line(c + Vector2(sd * u * 0.2, y), c + Vector2(sd * u * 0.85, y - u * 0.05), Color(0.1, 0.08, 0.07, col.a), 1.2)
		draw_line(c + Vector2(0, -u * 0.45), c + Vector2(0, u * 0.6), Color(AMBER, col.a), 2.0)
	elif t == "تأمّل":
		draw_arc(c, u * 0.95, PI * 1.15, PI * 1.85, 16, col, thin, true)
		draw_arc(c, u * 0.95, PI * 0.15, PI * 0.85, 16, col, thin, true)
		draw_circle(c, u * 0.38, col)
		draw_circle(c + Vector2(-u * 0.1, -u * 0.12), u * 0.12, Color(0.1, 0.08, 0.07, col.a))
	elif t == "ادخل":
		_arch(c, u, col, thin)
	elif t == "عودة للمكتبة":
		_arch(c, u, col, thin)
		draw_polyline(PackedVector2Array([c + Vector2(u * 0.35, -u * 0.05), c + Vector2(-u * 0.25, -u * 0.05)]), Color(AMBER, col.a), thin, true)
		draw_polyline(PackedVector2Array([c + Vector2(0, -u * 0.35), c + Vector2(-u * 0.3, -u * 0.05), c + Vector2(0, u * 0.25)]), Color(AMBER, col.a), thin, true)
	elif t == "رجّعه لأمس":
		# an arc turning back on itself: yesterday
		draw_arc(c, u * 0.85, -PI * 0.2, PI * 1.35, 24, col, thin, true)
		var tip := c + Vector2.from_angle(-PI * 0.2) * u * 0.85
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-u * 0.35, -u * 0.25), tip + Vector2(u * 0.3, -u * 0.2), tip + Vector2(0, u * 0.35)]), col)
		draw_circle(c, u * 0.22, Color(AMBER, col.a))
	elif t == "رجّعه لليوم":
		# the same arc, turning forward again: home to today
		draw_arc(c, u * 0.85, -PI * 0.2, PI * 1.35, 24, col, thin, true)
		var tip2 := c + Vector2.from_angle(PI * 1.35) * u * 0.85
		draw_colored_polygon(PackedVector2Array([tip2 + Vector2(-u * 0.3, -u * 0.1), tip2 + Vector2(u * 0.35, -u * 0.2), tip2 + Vector2(0, u * 0.35)]), col)
		draw_circle(c, u * 0.22, col)
	elif t == "اسمع":
		draw_arc(c + Vector2(-u * 0.2, 0), u * 0.45, -PI * 0.6, PI * 0.6, 12, col, thin, true)
		draw_arc(c + Vector2(-u * 0.2, 0), u * 0.85, -PI * 0.5, PI * 0.5, 14, Color(col, col.a * 0.7), thin, true)
		draw_circle(c + Vector2(-u * 0.55, 0), u * 0.18, col)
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
	elif t == "شغّل الآلة" or t == "أوقف الآلة" or t == "أدر" or t == "اقلب" or t == "اسحب":
		# a gear; running or stopping shows by a mark at its heart
		var pts := PackedVector2Array()
		for k in 16:
			pts.append(c + Vector2.from_angle(k * TAU / 16.0) * u * (0.95 if k % 2 == 0 else 0.72))
		draw_colored_polygon(pts, col)
		draw_circle(c, u * 0.32, Color(0.1, 0.08, 0.07, col.a))
		if t == "أوقف الآلة":
			draw_rect(Rect2(c - Vector2(u * 0.14, u * 0.14), Vector2(u * 0.28, u * 0.28)), Color(AMBER, col.a))
		else:
			draw_circle(c, u * 0.12, Color(AMBER, col.a))
	elif t == "بدّل":
		draw_line(c + Vector2(-u * 0.8, -u * 0.3), c + Vector2(u * 0.7, -u * 0.3), col, thin, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(u * 0.95, -u * 0.3), c + Vector2(u * 0.5, -u * 0.6), c + Vector2(u * 0.5, 0)]), col)
		draw_line(c + Vector2(u * 0.8, u * 0.35), c + Vector2(-u * 0.7, u * 0.35), Color(AMBER, col.a), thin, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.95, u * 0.35), c + Vector2(-u * 0.5, u * 0.05), c + Vector2(-u * 0.5, u * 0.65)]), Color(AMBER, col.a))
	else:
		# a hand: take, put down, use
		_hand(c, u, col, t == "حط هنا")

func _arch(c: Vector2, u: float, col: Color, thin: float) -> void:
	draw_arc(c + Vector2(0, -u * 0.2), u * 0.7, PI, TAU, 14, col, thin, true)
	draw_line(c + Vector2(-u * 0.7, -u * 0.2), c + Vector2(-u * 0.7, u * 0.95), col, thin, true)
	draw_line(c + Vector2(u * 0.7, -u * 0.2), c + Vector2(u * 0.7, u * 0.95), col, thin, true)
	draw_line(c + Vector2(-u, u * 0.95), c + Vector2(u, u * 0.95), Color(col, col.a * 0.6), 2.0, true)

func _hand(c: Vector2, u: float, col: Color, down: bool) -> void:
	var palm := Rect2(c + Vector2(-u * 0.55, -u * 0.1), Vector2(u * 1.1, u * 0.85))
	draw_rect(palm, col)
	for k in 4:
		var x := palm.position.x + u * 0.12 + k * u * 0.29
		var h := u * (0.65 + (0.15 if k == 1 or k == 2 else 0.0))
		draw_line(Vector2(x, palm.position.y + 2), Vector2(x, palm.position.y - h), col, u * 0.22, true)
	draw_line(palm.position + Vector2(0, u * 0.35), palm.position + Vector2(-u * 0.35, -u * 0.05), col, u * 0.22, true)
	if down:
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, u * 1.25), c + Vector2(-u * 0.3, u * 0.9), c + Vector2(u * 0.3, u * 0.9)]), Color(AMBER, col.a))

func _label(c: Vector2, text: String, size: int, col: Color) -> void:
	text = tr(text)
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x
	draw_string(_font, c + Vector2(-w / 2, size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, -1, size, col)
