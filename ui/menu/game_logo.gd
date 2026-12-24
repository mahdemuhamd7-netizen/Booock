class_name GameLogo
extends Control
## The game's name in old gold, ringed by the Astral Index's orbit, with the open book above it breathing
## light and letters. `write` runs 0 to 1: the book opens, letters stream out of it and become the title,
## right to left as it is read, and then the orbit closes round it.

const TITLE := "المكتبة المنسية"
const BOX := Vector2(660, 372)
const SIZE := 108
const BOOK := Vector2(330, 112)
const ORBIT := Vector2(318, 74)          # the ring round the name
const ORBIT_AT := Vector2(330, 226)
const TILT := -0.09

var write := 0.0
var _t := 0.0
var _loose: Array = []    # [letter, bend of its path, place along the title 0..1, size]
var _wide := 0.0
var _size := SIZE         # the name shrinks to fit when it is written in a longer language
var _front := Control.new()

func _init() -> void:
	custom_minimum_size = BOX
	size = BOX
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 46:
		_loose.append([Ink.LETTERS[i % Ink.LETTERS.size()], Vector2(rng.randf_range(-330, 330), rng.randf_range(-190, -40)), rng.randf(), rng.randi_range(20, 40)])
	# the words sit in a window that opens from the right
	var window := Control.new()
	window.name = "Window"
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := InkPanel.words(TITLE, SIZE, Color.WHITE, true)
	l.name = "Words"
	l.add_theme_color_override("font_shadow_color", Color(0.16, 0.07, 0.03, 0.95))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 5)
	l.add_theme_constant_override("shadow_outline_size", 10)
	var gilt := ShaderMaterial.new()
	gilt.shader = load("res://shaders/gilded.gdshader")
	l.material = gilt
	window.add_child(l)
	add_child(window)
	# the near half of the orbit passes in front of the words
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(func(): _draw_orbit(_front, true))
	add_child(_front)
	_fit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and has_node("Window/Words"):
		_fit()

func _fit() -> void:
	var name := tr(TITLE)
	_wide = Ink.bold().get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	_size = SIZE
	if _wide > BOX.x - 100.0:
		_size = int(SIZE * (BOX.x - 100.0) / _wide)
		_wide = Ink.bold().get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x
	($Window/Words as Label).add_theme_font_size_override("font_size", _size)

## 1 when the name is written right to left, -1 when left to right
func _way() -> float:
	return 1.0 if Lang.arabic() else -1.0

func _process(delta: float) -> void:
	_t += delta
	var pen := smoothstep(0.35, 0.9, write)
	var left := (BOX.x - _wide) * 0.5 - 20.0
	var full := _wide + 40.0
	var window: Control = $Window
	var rtl := Lang.arabic()
	window.position = Vector2(left + (full * (1.0 - pen) if rtl else 0.0), 134)
	window.size = Vector2(full * pen, 176)
	var l: Label = $Window/Words
	l.size = Vector2(full, 176)
	l.position = Vector2(-full * (1.0 - pen) if rtl else 0.0, (SIZE - _size) * 0.55)
	queue_redraw()
	_front.queue_redraw()

func _draw() -> void:
	if write <= 0.0:
		return
	var open := ease(clampf(write / 0.3, 0.0, 1.0), 0.4)
	var breath := 0.9 + 0.1 * sin(_t * 1.3)
	SoftGlow.paint(self, BOOK + Vector2(0, -8), 190.0 * open, Color(Ink.GOLD, 0.42 * breath))
	SoftGlow.paint(self, ORBIT_AT, 330.0 * smoothstep(0.4, 0.9, write), Color(Ink.INK.lightened(0.2), 0.6))
	_light(open * breath)
	_draw_orbit(self, false)
	_book(BOOK, 92.0, open)
	_letters()
	# a fine rule with a diamond, and the name in Latin letters beneath
	var rule := smoothstep(0.85, 1.0, write)
	var c := Vector2(BOX.x * 0.5, 342)
	# the name in the other language beneath: Latin letters under the Arabic, the Arabic under the English
	var latin := "T H E   F O R G O T T E N   L I B R A R Y" if Lang.arabic() else TITLE
	var fs := 19 if Lang.arabic() else 25
	var w := Ink.regular().get_string_size(latin, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(Ink.regular(), Vector2(c.x - w * 0.5, c.y + 7), latin, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Ink.PAPER, 0.8 * rule))
	for side: float in [-1.0, 1.0]:
		var from := c + Vector2(side * (w * 0.5 + 18.0), 0)
		draw_line(from, from + Vector2(side * 90.0 * rule, 0), Color(Ink.GOLD, 0.7 * rule), 1.5, true)
		Ink.diamond(self, from, 5.0 * rule, Ink.GOLD)

## Rays standing out of the open pages.
func _light(a: float) -> void:
	for k in 7:
		var lean := (k - 3) * 0.23 + 0.03 * sin(_t * 0.6 + k * 1.7)
		var reach := 104.0 + 12.0 * sin(_t * 0.9 + k * 2.3)
		var up := Vector2(sin(lean), -cos(lean)) * reach
		var foot := BOOK + Vector2((k - 3) * 17.0, -14)
		var side := up.orthogonal().normalized() * 13.0
		var lit := Color(Ink.GOLD, (0.2 if k % 2 == 0 else 0.12) * a)
		draw_polygon(PackedVector2Array([foot + side * 0.25, foot - side * 0.25, foot + up - side, foot + up + side]), PackedColorArray([lit, lit, Color(lit, 0), Color(lit, 0)]))

## Letters: first the stream that writes the name, then a few that keep rising from the pages.
func _letters() -> void:
	var right := (BOX.x + _wide * _way()) * 0.5   # where the pen starts: the right end in Arabic, the left in English
	var pen := smoothstep(0.35, 0.9, write)
	for l in _loose:
		var place: float = l[2]
		var t := clampf((write - 0.12 - place * 0.4) / 0.4, 0.0, 1.0)
		if t <= 0.0 or t >= 1.0:
			continue
		var home := Vector2(right - place * _wide * _way(), 236.0)
		var from := BOOK + Vector2(0, -12)
		var e := t * t * (3.0 - 2.0 * t)
		var at := from.lerp(home, e) + (l[1] as Vector2) * sin(e * PI) * 0.8
		draw_string(Ink.bold(), at, l[0], HORIZONTAL_ALIGNMENT_CENTER, -1, l[3], Color(Ink.GOLD, sin(t * PI)))
	if pen > 0.0 and pen < 1.0:
		SoftGlow.paint(self, Vector2(right - _wide * pen * _way(), 222), 66.0, Color(Ink.GOLD, 0.85))
	if write >= 1.0:
		for k in 6:
			var u := fposmod(_t * 0.16 + k / 6.0, 1.0)
			var x := sin(k * 2.4) * 46.0 + sin(_t * 0.8 + k * 1.9) * 9.0
			draw_string(Ink.bold(), BOOK + Vector2(x * (0.5 + u), -14.0 - 88.0 * u), Ink.LETTERS[(k * 4 + 1) % Ink.LETTERS.size()], HORIZONTAL_ALIGNMENT_CENTER, -1, 19, Color(1.0, 0.86, 0.6, sin(u * PI) * 0.85))

## Half of the ring round the name, with the beads that travel on it; it draws itself closed at the end.
func _draw_orbit(on: Control, front: bool) -> void:
	var show := smoothstep(0.6, 1.0, write)
	if show <= 0.0:
		return
	for ring in 2:
		var r := ORBIT * (1.0 if ring == 0 else 1.035) + Vector2(0, 14.0 * ring)
		var pts := PackedVector2Array()
		var tints := PackedColorArray()
		for i in 49:
			var a := (0.0 if front else PI) + PI * i / 48.0
			if i / 48.0 > show:
				break
			pts.append(ORBIT_AT + (Vector2(cos(a), sin(a)) * r).rotated(TILT))
			# it thins to nothing where it would cross the letters' ends
			tints.append(Color(Ink.GOLD, (0.95 if front else 0.4) * (1.0 if ring == 0 else 0.4)))
		if pts.size() > 1:
			on.draw_polyline_colors(pts, tints, 3.0 if ring == 0 and front else 1.5, true)
	for k in 3:
		var a := fposmod(_t * 0.22 + k * TAU / 3.0 + k * 0.6, TAU)
		if (a < PI) != front:
			continue
		var at := ORBIT_AT + (Vector2(cos(a), sin(a)) * ORBIT).rotated(TILT)
		SoftGlow.paint(on, at, 26.0 * show, Color(Ink.GOLD, 0.7 if front else 0.35))
		Ink.diamond(on, at, (8.0 if front else 5.0) * show, Color(1.0, 0.9, 0.68) if front else Ink.GOLD.darkened(0.25))

## An open book seen from a little above: boards, a stack of leaves, two curling pages.
func _book(at: Vector2, w: float, open: float) -> void:
	for side: float in [-1.0, 1.0]:
		_leaf(at + Vector2(0, 12), side * (w + 7.0) * open, 34.0, Color(0.42, 0.13, 0.11), Color(0.78, 0.5, 0.24))
		for k in 3:
			_leaf(at + Vector2(0, 8 - k * 3.4), side * (w - k * 1.6) * open, 34.0, Ink.PAPER.darkened(0.34 - k * 0.09), Color(0.35, 0.26, 0.18, 0.7))
		_leaf(at, side * (w - 5.0) * open, 34.0, Color(1.0, 0.95, 0.84) if side > 0.0 else Color(0.93, 0.86, 0.72), Color(1.0, 0.97, 0.9))
		if open > 0.8:
			for k in 4:
				var pts := PackedVector2Array()
				var ends := 0.86 - 0.2 * ((k + int(side > 0.0)) % 2)
				for i in 7:
					var u := lerpf(0.16, ends, i / 6.0)
					pts.append(at + Vector2(side * (w - 5.0) * u, _sag(u) - 9.0 + k * 9.0))
				draw_polyline(pts, Color(Ink.INK, 0.62), 2.0, true)
	draw_line(at + Vector2(0, -16), at + Vector2(0, 26), Color(0.4, 0.24, 0.14), 2.5, true)

static func _sag(u: float) -> float:   # how a page rises from the spine and falls away to its edge
	return -20.0 * sin(pow(u, 0.62) * PI * 0.92)

func _leaf(at: Vector2, wide: float, deep: float, colour: Color, edge: Color) -> void:
	if absf(wide) < 3.0:
		return
	var top := PackedVector2Array()
	var foot := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		top.append(at + Vector2(wide * u, _sag(u) - deep * 0.5))
		foot.append(at + Vector2(wide * u, _sag(u) + deep * 0.5 + 6.0))
	foot.reverse()
	draw_colored_polygon(top + foot, colour)
	draw_polyline(top + foot + PackedVector2Array([top[0]]), edge, 1.4, true)
