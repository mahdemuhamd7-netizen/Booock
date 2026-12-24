class_name GameLogo
extends Control
## The game's name under its sign. `write` runs 0 to 1: the rings draw themselves, the book opens, and
## letters gather from all round to become the title, right to left as it is read.

const TITLE := "المكتبة المنسية"
const BOX := Vector2(620, 330)
const SIZE := 96

var write := 0.0
var _t := 0.0
var _loose: Array = []    # [letter, start offset, place along the title 0..1, size]
var _wide := 0.0

func _init() -> void:
	custom_minimum_size = BOX
	size = BOX
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 46:
		var a := rng.randf() * TAU
		_loose.append([Ink.LETTERS[i % Ink.LETTERS.size()], Vector2(cos(a), sin(a) * 0.7) * rng.randf_range(260, 560), rng.randf(), rng.randi_range(22, 44)])
	_wide = Ink.bold().get_string_size(TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	# the words themselves sit in a window that opens from the right
	var window := Control.new()
	window.name = "Window"
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := InkPanel.words(TITLE, SIZE, Ink.PAPER, true)
	l.name = "Words"
	l.add_theme_color_override("font_shadow_color", Color(Ink.GOLD, 0.35))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.add_theme_constant_override("shadow_outline_size", 14)
	window.add_child(l)
	add_child(window)

func _process(delta: float) -> void:
	_t += delta
	var pen := smoothstep(0.35, 0.95, write)
	var left := (BOX.x - _wide) * 0.5 - 20.0
	var full := _wide + 40.0
	var window: Control = $Window
	window.position = Vector2(left + full * (1.0 - pen), 140)
	window.size = Vector2(full * pen, 150)
	var l: Label = $Window/Words
	l.size = Vector2(full, 150)
	l.position = Vector2(-full * (1.0 - pen), -8)
	queue_redraw()

func _draw() -> void:
	var c := Vector2(BOX.x * 0.5, 84)
	Ink.emblem(self, c, 66.0, _t, smoothstep(0.0, 0.45, write))
	var pen := smoothstep(0.35, 0.95, write)
	var right := (BOX.x + _wide) * 0.5
	for l in _loose:
		var place: float = l[2]
		var home := Vector2(right - place * _wide, 236.0)
		var t := clampf((write - place * 0.45) / 0.45, 0.0, 1.0)
		if write <= 0.0 or t >= 1.0:
			continue
		var e := t * t * (3.0 - 2.0 * t)
		var at := home + (l[1] as Vector2).rotated((1.0 - e) * 1.1) * (1.0 - e)
		draw_string(Ink.bold(), at, l[0], HORIZONTAL_ALIGNMENT_CENTER, -1, l[3], Color(Ink.GOLD, sin(t * PI) * 0.95))
	if pen > 0.0 and pen < 1.0:
		SoftGlow.paint(self, Vector2(right - _wide * pen, 214), 60.0, Color(Ink.GOLD, 0.8))
	# a fine rule with a diamond, and the name in Latin letters beneath
	var rule := smoothstep(0.8, 1.0, write)
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(c.x + side * 14, 286), Vector2(c.x + side * (14 + 210 * rule), 286), Color(Ink.GOLD, 0.7 * rule), 1.5, true)
	Ink.diamond(self, Vector2(c.x, 286), 7.0 * rule, Ink.GOLD)
	var latin := "T H E   F O R G O T T E N   L I B R A R Y"
	var w := Ink.regular().get_string_size(latin, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_string(Ink.regular(), Vector2(c.x - w * 0.5, 318), latin, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(Ink.PAPER, 0.7 * rule))
