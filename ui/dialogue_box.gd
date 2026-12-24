class_name DialogueBox
extends Control
## Arabic dialogue box: white text on black with a hand-drawn edge. Tap once to show the whole line,
## tap again for the next one.

signal finished

const CHARS_PER_SEC := 45.0

var _lines: Array = []
var _i := 0
var _shown := 0.0
var _open := false
var _alpha := 0.0
var _t := 0.0

@onready var speaker: Label = $Speaker
@onready var text: Label = $Text

func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LOCALE   # the words start from the right in Arabic, the left in English
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func is_open() -> bool:
	return _open

func open(lines: Array) -> void:
	_lines = lines
	_i = 0
	_open = true
	Sound.play(&"panel_open")
	visible = true
	_show_line()

func line_index() -> int:
	return _i

func line_done() -> bool:
	return text.visible_ratio >= 1.0

func advance() -> void:
	if not _open:
		return
	if not line_done():
		_shown = text.get_total_character_count()
		text.visible_characters = -1
		return
	_i += 1
	if _i >= _lines.size():
		_open = false
		Sound.play(&"panel_close")
		finished.emit()
	else:
		Sound.play(&"page")
		_show_line()

func _show_line() -> void:
	var line: Dictionary = _lines[_i]
	speaker.text = line["who"]
	speaker.visible = line["who"] != ""
	text.text = line["text"]
	# the narrator speaks in a dimmer, quieter tone than the Keeper
	text.modulate = Color(0.82, 0.78, 0.72) if line["who"] == "" else Color(1, 1, 1)
	_shown = 0.0
	text.visible_characters = 0

func _input(event: InputEvent) -> void:
	if not _open:
		return
	var tap: bool = (event is InputEventScreenTouch and event.pressed) \
		or event.is_action_pressed("interact") or event.is_action_pressed("jump")
	if tap:
		advance()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_t += delta
	_alpha = move_toward(_alpha, 1.0 if _open else 0.0, delta * 6.0)
	modulate.a = _alpha
	if not _open and _alpha <= 0.0:
		visible = false
	if _open and text.visible_characters != -1:
		var was := int(_shown)
		_shown += delta * CHARS_PER_SEC
		text.visible_characters = int(_shown)
		if int(_shown) / 3 != was / 3:   # the pen on every third letter
			Sound.play(&"ink", null, 0.12)
		if int(_shown) >= text.get_total_character_count():
			text.visible_characters = -1
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0, 0, 0, 0.82))
	# a wobbly double border, like ink on paper
	for pass_i in 2:
		var pts := PackedVector2Array()
		var inset := 6.0 + pass_i * 4.0
		var corners := [Vector2(inset, inset), Vector2(size.x - inset, inset), Vector2(size.x - inset, size.y - inset), Vector2(inset, size.y - inset)]
		for k in 4:
			var a: Vector2 = corners[k]
			var b: Vector2 = corners[(k + 1) % 4]
			for s in 12:
				var p := a.lerp(b, s / 12.0)
				pts.append(p + Vector2(sin(p.x * 0.07 + pass_i) , cos(p.y * 0.09 + pass_i)) * 1.2)
		pts.append(pts[0])
		draw_polyline(pts, Color(1, 1, 1, 0.75 if pass_i == 0 else 0.25), 1.6 if pass_i == 0 else 1.0, true)
	# "more" mark at the end of the line (left side, since Arabic reads right to left)
	if line_done():
		var y := size.y - 22.0 + sin(_t * 4.0) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(28, y - 5), Vector2(40, y - 5), Vector2(34, y + 3)]), Color(1, 1, 1, 0.9))
