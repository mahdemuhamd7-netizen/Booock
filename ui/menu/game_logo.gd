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
## which sign the name stands in, and how it comes: 0 the open book and its orbit (the first one),
## 1 the library's door lined with the eighteen books, 2 a drop of ink that spreads into the name,
## 3 the eighteen stars of the Astral Index. LOGO_STYLE in the environment picks one, for recordings.
var style := 1
var _t := 0.0
var _loose: Array = []    # [letter, bend of its path, place along the title 0..1, size]
var _wide := 0.0
var _size := SIZE         # the name shrinks to fit when it is written in a longer language
var _front := Control.new()

const WINGS := [Color(0.92, 0.68, 0.36), Color(0.56, 0.45, 0.78), Color(0.86, 0.55, 0.5), Color(0.42, 0.78, 0.74), Color(0.6, 0.7, 0.95), Color(0.88, 0.87, 0.84)]
const DOOR := Vector2(330, 300)     # the foot of the arch's middle; the name stands in the doorway
const DOOR_W := 320.0
const DOOR_H := 296.0

func _init() -> void:
	var env := OS.get_environment("LOGO_STYLE")
	if env != "":
		style = int(env)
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
	var pen := _pen()
	var left := (BOX.x - _wide) * 0.5 - 20.0
	var full := _wide + 40.0
	var window: Control = $Window
	var rtl := Lang.arabic()
	window.position = Vector2(left + (full * (1.0 - pen) if rtl else 0.0), 134)
	window.size = Vector2(full * pen, 176)
	var l: Label = $Window/Words
	l.size = Vector2(full, 176)
	l.position = Vector2(-full * (1.0 - pen) if rtl else 0.0, (SIZE - _size) * 0.55)
	# the ink drop writes the name in ink first, and the gold comes into it after
	l.modulate = Color(0.35, 0.33, 0.6).lerp(Color.WHITE, smoothstep(0.82, 1.0, write)) if style == 2 else Color.WHITE
	queue_redraw()
	_front.queue_redraw()

## how much of the name is written, 0 to 1
func _pen() -> float:
	match style:
		1: return smoothstep(0.55, 0.95, write)
		2: return smoothstep(0.38, 0.85, write)
		3: return smoothstep(0.5, 0.92, write)
	return smoothstep(0.35, 0.9, write)

func _draw() -> void:
	if write <= 0.0:
		return
	if style != 0:
		match style:
			1: _door()
			2: _ink_drop()
			3: _stars()
		_beneath()
		return
	var open := ease(clampf(write / 0.3, 0.0, 1.0), 0.4)
	var breath := 0.9 + 0.1 * sin(_t * 1.3)
	SoftGlow.paint(self, BOOK + Vector2(0, -8), 190.0 * open, Color(Ink.GOLD, 0.42 * breath))
	SoftGlow.paint(self, ORBIT_AT, 330.0 * smoothstep(0.4, 0.9, write), Color(Ink.INK.lightened(0.2), 0.6))
	_light(open * breath)
	_draw_orbit(self, false)
	_book(BOOK, 92.0, open)
	_letters()
	_beneath()

## a fine rule with a diamond each side, and the name in the other language beneath
func _beneath() -> void:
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
	if style != 0:
		return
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

# ---- 1: the library's door -------------------------------------------------------------------------

## the arch of the door, from its left foot over the top to its right foot
func _arch(u: float, inset := 0.0) -> Vector2:
	var w := DOOR_W * 0.5 - inset
	var h := DOOR_H - inset
	var a := PI * (1.0 - u)
	if u < 0.25:
		return DOOR + Vector2(-w, -lerpf(0.0, h - w, u / 0.25))
	if u > 0.75:
		return DOOR + Vector2(w, -lerpf(h - w, 0.0, (u - 0.75) / 0.25))
	a = PI * (1.0 - (u - 0.25) / 0.5)
	return DOOR + Vector2(cos(a) * w, -(h - w) - sin(a) * w)

## The door of the library: its arch lined with the eighteen books, three to a wing, in the wings'
## colours. A gold line draws the arch, the books stand into it one by one, then the two dark leaves
## swing open and the light of the library comes out over the name.
func _door() -> void:
	var trace := smoothstep(0.0, 0.3, write)
	var books := smoothstep(0.15, 0.55, write)
	var open := ease(smoothstep(0.45, 0.72, write), 0.5)
	var breath := 0.9 + 0.1 * sin(_t * 1.2)
	# the light from inside, through the opening leaves
	SoftGlow.paint(self, DOOR + Vector2(0, -DOOR_H * 0.45), 260.0 * open, Color(Ink.GOLD, 0.38 * open * breath))
	var inside := PackedVector2Array()
	for i in 33:
		inside.append(_arch(i / 32.0, 14.0))
	draw_colored_polygon(inside, Color(0.04, 0.035, 0.05))
	draw_colored_polygon(inside, Color(1.0, 0.8, 0.5, 0.22 * open * breath))
	# rays falling out across the floor of the name
	for k in 5:
		var lean := (k - 2) * 0.32 + 0.04 * sin(_t * 0.5 + k)
		var foot := DOOR + Vector2((k - 2) * 30.0, -DOOR_H * 0.55)
		var to := foot + Vector2(sin(lean), cos(lean)) * 200.0
		var side := (to - foot).orthogonal().normalized() * (10.0 + 8.0 * (k % 3))
		var lit := Color(Ink.GOLD, 0.13 * open)
		draw_polygon(PackedVector2Array([foot - side * 0.3, foot + side * 0.3, to + side, to - side]), PackedColorArray([lit, lit, Color(lit, 0), Color(lit, 0)]))
	# the two leaves, each the half of the arch on its side, folding back to its hinge as they open
	if open < 0.99:
		for side: float in [-1.0, 1.0]:
			var hinge := DOOR.x + side * (DOOR_W * 0.5 - 14.0)
			var k := 1.0 - open * 0.9
			var leaf := PackedVector2Array([Vector2(DOOR.x, DOOR.y)])
			for i in 17:
				var u := 0.5 + side * 0.5 * (i / 16.0)
				leaf.append(_arch(u, 14.0))
			for i in leaf.size():
				leaf[i] = Vector2(hinge + (leaf[i].x - hinge) * k, leaf[i].y)
			draw_colored_polygon(leaf, Color(0.13, 0.08, 0.06))
			draw_polyline(leaf + PackedVector2Array([leaf[0]]), Color(Ink.GOLD, 0.35), 1.2, true)
			var knob := Vector2(hinge + (DOOR.x - side * 14.0 - hinge) * k, DOOR.y - DOOR_H * 0.38)
			draw_circle(knob, 3.0, Color(Ink.GOLD, 0.8))
	# the eighteen books standing round the arch
	for i in 18:
		var u0 := (i + 0.12) / 18.0
		var u1 := (i + 0.88) / 18.0
		var come := clampf(books * 18.0 - i, 0.0, 1.0)
		if come <= 0.0:
			continue
		var a := _arch(u0, 2.0)
		var b := _arch(u1, 2.0)
		var na := (_arch(u0, 22.0) - a)
		var nb := (_arch(u1, 22.0) - b)
		var drop := Vector2(0, -16.0 * (1.0 - come))
		var col: Color = WINGS[i / 3]
		col = col.darkened(0.35 + 0.1 * (i % 3))
		var spine := PackedVector2Array([a + drop, b + drop, b + nb + drop, a + na + drop])
		draw_colored_polygon(spine, Color(col, come))
		draw_line((a + na * 0.3).lerp(b + nb * 0.3, 0.0) + drop, (b + nb * 0.3) + drop, Color(Ink.GOLD, 0.6 * come), 1.2, true)
		draw_line((a + na * 0.75) + drop, (b + nb * 0.75) + drop, Color(Ink.GOLD, 0.6 * come), 1.2, true)
	# the arch's gold edge, drawn round first
	var edge := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 65:
		var u := i / 64.0
		if u > trace:
			break
		edge.append(_arch(u, -4.0))
		inner.append(_arch(u, 24.0))
	if edge.size() > 1:
		draw_polyline(edge, Ink.GOLD, 3.0, true)
		draw_polyline(inner, Color(Ink.GOLD, 0.45), 1.5, true)
		SoftGlow.paint(self, edge[edge.size() - 1], 30.0 * (1.0 - smoothstep(0.9, 1.0, trace)), Color(Ink.GOLD, 0.9))
	if trace >= 1.0:
		Ink.diamond(self, _arch(0.5, -4.0) + Vector2(0, -2), 9.0, Color(1.0, 0.9, 0.68))
	# dust turning in the light once the door is open
	for k in 14:
		var u := fposmod(_t * 0.05 + k * 0.071, 1.0)
		var x := DOOR.x + sin(k * 3.1 + _t * 0.3) * 80.0
		var y := DOOR.y - 40.0 - u * 170.0
		draw_circle(Vector2(x, y), 1.2 + (k % 3) * 0.5, Color(1.0, 0.88, 0.62, sin(u * PI) * 0.7 * open))

# ---- 2: the drop of ink --------------------------------------------------------------------------

## A drop of ink falls from a nib, strikes the page and spreads into a ring; the name is written out of
## the ring in ink, and the gold comes into it at the end.
func _ink_drop() -> void:
	var nib := smoothstep(0.0, 0.12, write)
	var fall := smoothstep(0.1, 0.24, write)
	var spread := smoothstep(0.22, 0.5, write)
	var gold := smoothstep(0.82, 1.0, write)
	var hit := Vector2(330, 232)
	var top := Vector2(330, 40)
	# the nib, coming down from above
	var n := top + Vector2(0, -40.0 * (1.0 - nib))
	var nibcol := Color(Ink.GOLD.darkened(0.15), nib)
	draw_colored_polygon(PackedVector2Array([n + Vector2(-12, -30), n + Vector2(12, -30), n + Vector2(7, 6), n + Vector2(0, 22), n + Vector2(-7, 6)]), nibcol)
	draw_line(n + Vector2(0, -10), n + Vector2(0, 18), Color(0.05, 0.04, 0.05, nib), 1.5)
	draw_circle(n + Vector2(0, -8), 3.0, Color(0.05, 0.04, 0.05, nib))
	# the drop
	if fall > 0.0 and fall < 1.0:
		var d := n.lerp(hit, fall * fall) + Vector2(0, 22)
		draw_circle(d, 7.0, Ink.INK.lightened(0.15))
		draw_colored_polygon(PackedVector2Array([d + Vector2(-6.2, -2), d + Vector2(0, -16), d + Vector2(6.2, -2)]), Ink.INK.lightened(0.15))
	# the ring the ink spreads into, and the splash it threw
	if spread > 0.0:
		var r := Vector2(300, 80) * ease(spread, 0.35)
		SoftGlow.paint(self, hit, 280.0 * spread, Color(Ink.INK.lightened(0.25), 0.6 * spread))
		var ring := Color(Ink.INK.lightened(0.35).lerp(Ink.GOLD, gold), 0.9)
		for k in 2:
			var pts := PackedVector2Array()
			for i in 65:
				var a := i / 64.0 * TAU
				var wob := 1.0 + 0.03 * sin(a * 7.0 + k * 2.0) * (1.0 - gold)
				pts.append(hit + Vector2(cos(a) * r.x, sin(a) * r.y) * (wob + 0.04 * k))
			draw_polyline(pts, Color(ring, ring.a * (1.0 if k == 0 else 0.35)), 3.0 if k == 0 else 1.5, true)
		for k in 9:
			var a := -PI * 0.5 + (k - 4) * 0.32
			var out := spread * (60.0 + (k % 3) * 22.0)
			var at := hit + Vector2(cos(a) * out * 2.2, sin(a) * out * 0.9 - 10.0)
			draw_circle(at, (3.5 - (k % 3)) * (1.0 - spread * 0.6), Color(Ink.INK.lightened(0.2).lerp(Ink.GOLD, gold), 1.0 - spread * 0.5))
	# small rings that keep spreading from the drop's place, as on still water
	if write >= 1.0:
		for k in 2:
			var u := fposmod(_t * 0.18 + k * 0.5, 1.0)
			var pts := PackedVector2Array()
			for i in 41:
				var a := i / 40.0 * TAU
				pts.append(hit + Vector2(cos(a) * 320.0, sin(a) * 86.0) * (1.0 + u * 0.12))
			draw_polyline(pts, Color(Ink.GOLD, 0.3 * (1.0 - u)), 1.0, true)

# ---- 3: the stars of the Astral Index ------------------------------------------------------------

## the eighteen stars: an arch over the name, three to a wing
func _star(i: int) -> Vector2:
	var a := PI * (0.94 - 0.88 * i / 17.0)
	return Vector2(330, 250) + Vector2(cos(a) * 300.0, -sin(a) * 175.0) + Vector2(0, -8.0 if i % 3 == 1 else 0.0)

## The Astral Index's eighteen stars light wing by wing, the lines of each wing join, and the name
## gathers out of their light.
func _stars() -> void:
	var lit := smoothstep(0.0, 0.5, write)
	var join := smoothstep(0.2, 0.65, write)
	SoftGlow.paint(self, Vector2(330, 200), 330.0 * smoothstep(0.3, 0.9, write), Color(Ink.INK.lightened(0.2), 0.6))
	for w in 6:
		var on := clampf(join * 6.0 - w, 0.0, 1.0)
		if on <= 0.0:
			continue
		var a := _star(w * 3)
		var b := _star(w * 3 + 1)
		var c := _star(w * 3 + 2)
		var col := Color(WINGS[w], 0.55)
		draw_line(a, a.lerp(b, on), col, 1.5, true)
		draw_line(b, b.lerp(c, on), col, 1.5, true)
		if w < 5 and on >= 1.0:
			draw_line(c, c.lerp(_star(w * 3 + 3), clampf(join * 6.0 - w - 1.0, 0.0, 1.0)), Color(Ink.GOLD, 0.25), 1.0, true)
	for i in 18:
		var on := clampf(lit * 18.0 - i, 0.0, 1.0)
		if on <= 0.0:
			continue
		var p := _star(i)
		var tw := 0.75 + 0.25 * sin(_t * (1.4 + (i % 5) * 0.3) + i)
		var col: Color = WINGS[i / 3]
		SoftGlow.paint(self, p, 34.0 * on * tw, Color(col, 0.6 * on))
		var r := (4.5 if i % 3 == 1 else 3.2) * on
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 2.2), p + Vector2(r * 0.5, -r * 0.5), p + Vector2(r * 2.2, 0), p + Vector2(r * 0.5, r * 0.5),
			p + Vector2(0, r * 2.2), p + Vector2(-r * 0.5, r * 0.5), p + Vector2(-r * 2.2, 0), p + Vector2(-r * 0.5, -r * 0.5)]), Color(1.0, 0.94, 0.8, on))
	# the star dust drawn down into the name
	var pen := _pen()
	if pen > 0.0 and pen < 1.0:
		for k in 24:
			var s := _star(k % 18)
			var u := fposmod(pen * 3.0 + k * 0.137, 1.0)
			var to := Vector2(330 + (k - 12) * 18.0, 230)
			draw_circle(s.lerp(to, u), 1.6, Color(Ink.GOLD, sin(u * PI) * 0.8))
