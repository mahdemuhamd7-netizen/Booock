class_name InkButton
extends Button
## A line of a menu. Touching or reaching it lays a brush stroke behind the words.

var chosen := false      # the tab being shown keeps a line under it
var _hot := 0.0
var _under: Control

static func make(label: String, action: Callable, size := 34) -> InkButton:
	var b := InkButton.new()
	b.text = label
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func(): Sound.play(&"page"))
	b.pressed.connect(action)
	return b

func _init() -> void:
	flat = true
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_direction = Control.TEXT_DIRECTION_INHERITED
	custom_minimum_size = Vector2(300, 60)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_theme_font_override("font", Ink.bold())
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_color_override("font_color", Color(Ink.PAPER, 0.82))
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, Color(1.0, 0.98, 0.92))
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	add_theme_constant_override("outline_size", 6)

func _ready() -> void:
	_under = Control.new()
	_under.show_behind_parent = true
	_under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under.draw.connect(_draw_under)
	add_child(_under)
	focus_entered.connect(func(): if is_visible_in_tree(): Sound.play(&"ink", null, 0.1, 6.0))

func _process(delta: float) -> void:
	var want := 1.0 if button_pressed or has_focus() or is_hovered() else 0.0
	if want != _hot:
		_hot = move_toward(_hot, want, delta * 5.5)
		_under.queue_redraw()

func _draw_under() -> void:
	var t := ease(_hot, 0.35)
	var words := get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x
	var w := words + 90.0
	var r := Rect2((size.x - w) * 0.5, size.y * 0.2, w, size.y * 0.62)
	Ink.stroke(_under, r, t, Color(Ink.INK, 0.92), Color(Ink.GOLD, 0.9 * t), text.hash())
	if chosen:
		_under.draw_line(Vector2(r.position.x + 30.0, r.end.y + 1.0), Vector2(r.end.x - 30.0, r.end.y + 1.0), Ink.GOLD, 2.5, true)
	if t > 0.02:
		Ink.diamond(_under, Vector2(r.end.x + 12.0, r.get_center().y), 7.0 * t, Ink.GOLD)
