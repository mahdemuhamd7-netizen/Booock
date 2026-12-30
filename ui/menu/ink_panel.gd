class_name InkPanel
extends PanelContainer
## A dark sheet with a double edge, for settings, the pause and questions. `rows` is its column.

var rows := VBoxContainer.new()

func _init(title := "") -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.02, 0.018, 0.016, 0.93)
	box.set_content_margin_all(34)
	add_theme_stylebox_override("panel", box)
	layout_direction = Control.LAYOUT_DIRECTION_LOCALE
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
	l.text_direction = Control.TEXT_DIRECTION_INHERITED
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Ink.bold() if strong else Ink.regular())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l

## A name on the right and what it changes on the left.
func add_row(label: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	var l := words(label, 28, Color(Ink.PAPER, 0.92))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT   # the start of the line, which in Arabic is the right
	l.custom_minimum_size.x = 240
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(control)
	rows.add_child(row)

func _draw() -> void:
	Ink.frame(self, Rect2(Vector2.ZERO, size))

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

const TABS := ["الصوت", "الرسوم", "التحكم", "الحقوق", "المفاتيح"]
const ROW := 62.0           # tall enough for a thumb
## what each key does, for those who play with a keyboard
const KEYS := {"المشي": "A  D   ←  →", "النظر والتصويب": "W  S   ↑  ↓", "القفز": "Space", "الضربة": "J   X", "التفاعل": "E   Enter", "الاندفاع": "Shift   K", "إيقاف الزمن": "L", "الخريطة": "M   (Esc)", "ملء الشاشة": "F11"}

## `reopen` shows the panel afresh on a given tab.
static func settings(on_back: Callable, reopen: Callable, tab := 0) -> InkPanel:
	var p := InkPanel.new("الإعدادات")
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in TABS.size() - int(OS.has_feature("mobile")):      # a phone has no keys to speak of
		var b := InkButton.make(TABS[i], reopen.bind(i), 29)
		b.custom_minimum_size.x = 150
		b.chosen = i == tab
		tabs.add_child(b)
	p.rows.add_child(tabs)
	match tab:
		0:
			p._slide("الصوت العام", "master", 0.0, 1.0)
			p._slide("المؤثرات الصوتية", "effects", 0.0, 1.0)
			p._slide("صوت المكان", "ambience", 0.0, 1.0)
		1:
			p._choose("جودة الرسوم", "quality", {2: "عالية", 1: "متوسطة", 0: "خفيفة"})
			p._choose("الدقة", "resolution", {1.0: "كاملة", 0.75: "متوسطة", 0.5: "خفيفة"})
			p._choose("الإطارات بالثانية", "fps", {0: "أقصى شي", 120: "120", 90: "90", 60: "60", 30: "30"})
			p._choose("السلاسة التلقائية", "auto", {true: "شغّال", false: "مطفي"})
			p._choose("إظهار عدد الإطارات", "show_fps", {false: "مطفي", true: "شغّال"})
			if not OS.has_feature("mobile"):
				p._choose("ملء الشاشة", "fullscreen", {true: "شغّال", false: "مطفي"})
		2:
			p._choose("اللغة", "language", Lang.LANGUAGES)
			p._slide("حجم الأزرار", "button_size", 0.7, 1.3)
			p._slide("وضوح الأزرار", "button_strength", 0.2, 1.0)
			p._choose("اهتزاز الشاشة", "shake", {true: "شغّال", false: "مطفي"})
		3:
			p.rows.add_child(_rights())
		4:
			var grid := GridContainer.new()
			grid.columns = 4
			grid.add_theme_constant_override("h_separation", 18)
			grid.add_theme_constant_override("v_separation", 6)
			for what in KEYS:
				for l in [words(what, 24, Color(Ink.PAPER, 0.92)), words(KEYS[what], 23, Ink.GOLD)]:
					l.custom_minimum_size = Vector2(152, ROW)
					l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
					grid.add_child(l)
			p.rows.add_child(grid)
	p.first = tabs.get_child(tab)
	var gap := Control.new()      # the tabs differ in length; the panel keeps one size
	gap.custom_minimum_size.y = (ROW + 6.0) if tab == 0 else 0.0
	p.rows.add_child(gap)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var back := func():
		Settings.store()
		on_back.call()
	var reset := func():
		Settings.restore()
		reopen.call(tab)
	for b in [InkButton.make("رجوع", back, 30), InkButton.make("إرجاع الأصلي", reset, 30)]:
		b.custom_minimum_size.x = 260
		line.add_child(b)
	p.rows.add_child(line)
	p.set_meta("back", back)
	return p

## Who made the game and what it is made with. The licences of the engine and the fonts ask to go with every copy.
static func _rights() -> Control:
	var t := RichTextLabel.new()
	t.threaded = true          # some thousand lines
	t.custom_minimum_size = Vector2(760, ROW * 4 + 18)
	t.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	t.text_direction = Control.TEXT_DIRECTION_LTR
	t.layout_direction = Control.LAYOUT_DIRECTION_LTR
	t.add_theme_font_override("normal_font", Ink.regular())
	t.add_theme_font_size_override("normal_font_size", 20)
	t.add_theme_color_override("default_color", Color(Ink.PAPER, 0.92))
	var all := PackedStringArray(["%s\n%s\n%s\n\nGodot Engine %s — godotengine.org\n\n%s" % [TranslationServer.translate("المكتبة المنسية"),
		ProjectSettings.get_setting("application/config/version"), TeamLogo.RIGHTS, Engine.get_version_info().string, Engine.get_license_text()]])
	for font in ["OFL", "OFL-EBGaramond", "OFL-ReemKufi", "OFL-ArefRuqaa"]:
		all.append(FileAccess.get_file_as_string("res://resources/fonts/%s.txt" % font))
	for part in Engine.get_copyright_info():
		for x in part.parts:
			all.append("%s: © %s — %s" % [part.name, ", ".join(x.copyright), x.license])
	all.append("In the Android build — Kotlin and kotlinx.coroutines: © JetBrains s.r.o. and contributors — Apache-2.0\nLLVM libc++: © the LLVM contributors — Apache-2.0 with LLVM exception")
	var texts := Engine.get_license_info()
	for l in texts:
		all.append("%s\n%s" % [l, texts[l]])
	t.text = "\n\n".join(all)
	return t

func _slide(label: String, key: String, low: float, high: float) -> void:
	add_row(label, InkSlider.make(low, high, Settings.values[key], func(x): Settings.change(key, x)))

## A button that steps through `options` (value: its name): touched on an arrow, or by the arrow keys, it goes that way.
func _choose(label: String, key: String, options: Dictionary) -> void:
	var b := InkButton.new()
	b.add_theme_font_size_override("font_size", 28)
	b.custom_minimum_size = Vector2(360, ROW)
	b.text = "‹  %s  ›" % tr(options.get(Settings.values[key], options.values()[0]))
	var way := [1]
	b.gui_input.connect(func(e: InputEvent):
		var left := e.is_action_pressed("ui_left")
		if e is InputEventMouseButton and e.pressed:
			way[0] = 1 if (e.position.x < b.size.x * 0.5) == Lang.arabic() else -1
		elif left or e.is_action_pressed("ui_right"):
			way[0] = 1 if left == Lang.arabic() else -1
			b.pressed.emit()
			b.accept_event())
	b.pressed.connect(func():
		var at := options.keys().find(Settings.values[key])
		var next: Variant = options.keys()[posmod(at + way[0], options.size())]
		way[0] = 1
		Settings.change(key, next)
		b.text = "‹  %s  ›" % tr(options[next])
		Sound.play(&"ink", null, 0.05, 10.0))
	add_row(label, b)
