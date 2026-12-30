class_name DialogueBox
extends Control
## The dialogue box, in the frame every panel shares. Tap once to show the whole line,
## tap again for the next one.

signal finished

const CHARS_PER_SEC := 45.0
const ROOM := 136.0        ## how tall the words may stand in the frame

var _lines: Array = []
var _i := 0
var _shown := 0.0
var _open := false
var _alpha := 0.0
var _t := 0.0

## the pages of how to play are written in a hand of their own (e-Kalem Tezyinat 2). In the copy kept
## here one ornamental rule is emptied (glyph00006): it was drawn as long stray lines through Arabic text.
const GUIDE_FONT := preload("res://resources/fonts/eKalem-Tezyinat2.ttf")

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
	text.vertical_alignment = VERTICAL_ALIGNMENT_TOP if speaker.visible else VERTICAL_ALIGNMENT_CENTER
	text.offset_top = 52.0 if speaker.visible else 28.0
	text.text = line["text"]
	var guide: bool = line["who"] == DialogueLines.GUIDE_TITLE
	for l in [speaker, text]:
		if guide:
			l.add_theme_font_override("font", GUIDE_FONT)
		else:
			l.remove_theme_font_override("font")
	_fit()
	# the narrator speaks in a dimmer, quieter tone than the Keeper
	text.modulate = Color(0.9, 0.86, 0.79) if line["who"] == "" else Color(1, 1, 1)
	_shown = 0.0
	text.visible_characters = 0

## A long line is set closer and, if it must be, a little smaller, so that all of it stays inside the frame.
func _fit() -> void:
	var fs := 27
	text.add_theme_font_size_override("font_size", fs)
	text.add_theme_constant_override("line_spacing", 10)
	while tall() > ROOM and fs > 20:
		text.add_theme_constant_override("line_spacing", -14)
		text.add_theme_font_size_override("font_size", fs)
		fs -= 1

func tall() -> float:
	return text.get_line_count() * (text.get_line_height() + text.get_theme_constant("line_spacing"))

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
	if _open:
		Sound.hush(0.2)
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
	Ink.frame(self, Rect2(Vector2.ZERO, size))
	var way := -1.0 if Lang.arabic() else 1.0      # the way the words are read
	if _lines.size() > 1:                          # how far the talk has come
		for k in _lines.size():
			var at := Vector2(size.x * 0.5 + (k - (_lines.size() - 1) * 0.5) * 16.0 * way, size.y - 22.0)
			Ink.diamond(self, at, 5.0 if k == _i else 3.5, Color(Ink.GOLD, 1.0 if k == _i else (0.6 if k < _i else 0.25)))
	if line_done():                                # "more", where the line ends
		var tip := Vector2(size.x * 0.5 + way * (size.x * 0.5 - 34.0) + way * sin(_t * 4.0) * 3.0, size.y - 32.0)
		draw_line(tip - Vector2(26.0 * way, 0), tip - Vector2(10.0 * way, 0), Color(Ink.GOLD, 0.6), 1.5, true)
		Ink.diamond(self, tip, 7.0, Ink.GOLD)
