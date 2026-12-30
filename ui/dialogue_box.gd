class_name DialogueBox
extends Control
## Arabic dialogue box: white text on black with a hand-drawn edge. Tap once to show the whole line,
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
	text.text = line["text"]
	var guide: bool = line["who"] == DialogueLines.GUIDE_TITLE
	for l in [speaker, text]:
		if guide:
			l.add_theme_font_override("font", GUIDE_FONT)
		else:
			l.remove_theme_font_override("font")
	_fit()
	# the narrator speaks in a dimmer, quieter tone than the Keeper
	text.modulate = Color(0.82, 0.78, 0.72) if line["who"] == "" else Color(1, 1, 1)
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

static var _frame := _painted_frame()

static func _painted_frame() -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://ui/art/panel.png")
	s.set_texture_margin_all(46.0)
	return s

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
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(_frame, r)
	# "more" mark at the end of the line (left side, since Arabic reads right to left)
	if line_done():
		var y := size.y - 22.0 + sin(_t * 4.0) * 2.0
		Ink.diamond(self, Vector2(34, y), 6.0, Color(Ink.GOLD, 0.9))
		draw_line(Vector2(44, y), Vector2(64, y), Color(Ink.GOLD, 0.5), 1.5, true)
