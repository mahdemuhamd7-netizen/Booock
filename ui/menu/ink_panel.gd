class_name InkPanel
extends PanelContainer
## A dark sheet with a double edge, for settings, the pause and questions. `rows` is its column.

var rows := VBoxContainer.new()

func _init(title := "") -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.02, 0.018, 0.016, 0.93)
	box.set_content_margin_all(34)
	add_theme_stylebox_override("panel", box)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	rows.add_theme_constant_override("separation", 6)
	add_child(rows)
	if title != "":
		rows.add_child(words(title, 38, Ink.GOLD, true))

static func words(text: String, size: int, colour: Color, strong := false) -> Label:
	var l := Label.new()
	l.text = text
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Ink.bold() if strong else Ink.regular())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l

## A name on the right and what it changes on the left.
func add_row(label: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	var l := words(label, 27, Color(Ink.PAPER, 0.92))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT   # the start of the line, which in Arabic is the right
	l.custom_minimum_size.x = 210
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(control)
	rows.add_child(row)

func _draw() -> void:
	for k in 2:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-7.0 - k * 5.0), Color(1, 1, 1, 0.7 if k == 0 else 0.22), false, 1.6 - k * 0.6)
	for c in [Vector2(9, 9), Vector2(size.x - 9, 9), Vector2(9, size.y - 9), size - Vector2(9, 9)]:
		Ink.diamond(self, c, 8.0, Ink.GOLD)

## A question with two answers.
static func ask(question: String, yes: String, on_yes: Callable, on_no: Callable) -> InkPanel:
	var p := InkPanel.new()
	p.rows.add_child(words(question, 28, Ink.PAPER))
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for b in [InkButton.make(yes, on_yes, 30), InkButton.make("لا، رجوع", on_no, 30)]:
		b.custom_minimum_size.x = 250
		line.add_child(b)
	p.rows.add_child(line)
	p.first = line.get_child(1)      # the safe answer waits under the thumb
	return p

var first: Control = null    # what takes the focus when it opens

## `reopen` shows the panel afresh, after the original settings are put back.
static func settings(on_back: Callable, reopen: Callable) -> InkPanel:
	var p := InkPanel.new("الإعدادات")
	var v: Dictionary = Settings.values
	for row in [["الصوت العام", "master", 0.0, 1.0], ["المؤثرات الصوتية", "effects", 0.0, 1.0], ["صوت المكان", "ambience", 0.0, 1.0], ["حجم الأزرار", "button_size", 0.7, 1.3], ["وضوح الأزرار", "button_strength", 0.2, 1.0]]:
		var s := InkSlider.make(row[2], row[3], v[row[1]], func(x): Settings.change(row[1], x))
		p.add_row(row[0], s)
		if p.first == null:
			p.first = s
	var shake := InkButton.new()
	shake.add_theme_font_size_override("font_size", 27)
	shake.custom_minimum_size = Vector2(330, 50)
	shake.text = "شغّال" if v.shake else "مطفي"
	shake.pressed.connect(func():
		Settings.change("shake", not Settings.values.shake)
		shake.text = "شغّال" if Settings.values.shake else "مطفي"
		Sound.play(&"ink", null, 0.05, 10.0))
	p.add_row("اهتزاز الشاشة", shake)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var back := func():
		Settings.store()
		on_back.call()
	var reset := func():
		Settings.restore()
		reopen.call()
	for b in [InkButton.make("رجوع", back, 30), InkButton.make("إرجاع الأصلي", reset, 30)]:
		b.custom_minimum_size.x = 260
		line.add_child(b)
	p.rows.add_child(line)
	p.set_meta("back", back)
	return p
