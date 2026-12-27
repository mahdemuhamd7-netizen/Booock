class_name GameLogo
extends Control
## The game's sign: an old leather book. `write` runs 0 to 1: the book lies shut, its gold catching the
## light; its cover swings open on the spine, a few leaves turn, and the game's name is written across
## the open pages in gold, right to left as it is read, with light rising off the paper.

const TITLE := "المكتبة المنسية"
const BOX := Vector2(660, 372)
const SIZE := 108

var write := 0.0
## 0 to 1 once the menu comes: the book shuts again and turns to show its spine, the name along it
var close := 0.0
var _t := 0.0

var _wide := 0.0
var _widths := [0.0, 0.0]   # the two words' widths
var _glow := Vector2(-1, -1)   # where the pen is writing, when it is
var _off := Vector2.ZERO       # where the book is drawn from, as it settles
var _size := SIZE         # the name shrinks to fit when it is written in a longer language

const SPINE := Vector2(330, 96)     # the top of the spine, where the two pages meet
const PAGE := Vector2(292, 214)     # one page
const LEATHER := Color(0.36, 0.11, 0.08)
const PARCHMENT := Color(0.88, 0.79, 0.62)    # old paper, warmer and darker than the menus' white
const SAG := 16.0                             # how far a page bows up from the spine
const NAME_FONT := preload("res://resources/fonts/MjYalda.ttf")
const ACT := "الفصل الأول"

func _init() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	custom_minimum_size = BOX
	size = BOX
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# each word sits in a window that opens from where it is read from: the first word on the page read
	# first (the right one in Arabic), the second on the other
	for n in ["First", "Second"]:
		var window := Control.new()
		window.name = n
		window.clip_contents = true
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := InkPanel.words("", SIZE, Color.WHITE, true)
		l.name = "Words"
		l.add_theme_color_override("font_shadow_color", Color(0.16, 0.07, 0.03, 0.95))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 4)
		l.add_theme_constant_override("shadow_outline_size", 8)
		var gilt := ShaderMaterial.new()
		gilt.shader = load("res://shaders/gilded.gdshader")
		l.material = gilt
		window.add_child(l)
		add_child(window)
	_fit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and has_node("First/Words"):
		_fit()

## the name's font: the player's own (Mj Yalda) for Arabic; it has no Latin letters, so English keeps the menus'
func _name_font() -> Font:
	return NAME_FONT if Lang.arabic() else Ink.bold()

## the name split over the two pages: [the word read first, the rest]
func _halves() -> PackedStringArray:
	var name := tr(TITLE)
	var cut := name.find(" ") if Lang.arabic() else name.rfind(" ")
	if cut < 0:
		return PackedStringArray([name, ""])
	return PackedStringArray([name.substr(0, cut), name.substr(cut + 1)])

func _fit() -> void:
	var halves := _halves()
	var f := _name_font()
	_size = SIZE
	for h in halves:
		var w := f.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		if w > PAGE.x - 56.0:
			_size = mini(_size, int(SIZE * (PAGE.x - 56.0) / w))
	_wide = 0.0
	for i in 2:
		var l: Label = get_node(["First", "Second"][i] + "/Words")
		l.text = halves[i]
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", _size)
		_widths[i] = f.get_string_size(halves[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x

## 1 when the name is written right to left, -1 when left to right
func _way() -> float:
	return 1.0 if Lang.arabic() else -1.0

func _process(delta: float) -> void:
	_t += delta
	var pen := _pen()
	var rtl := Lang.arabic()
	_glow = Vector2(-1, -1)
	for i in 2:
		var p := clampf(pen * 2.0 - i, 0.0, 1.0)
		# the page it is written on: the first word on the page read first
		var right_page := (i == 0) == rtl
		var centre := SPINE.x + (PAGE.x * 0.5 if right_page else -PAGE.x * 0.5)
		var full: float = _widths[i] + 30.0
		var left := centre - full * 0.5
		var window: Control = get_node(["First", "Second"][i])
		window.position = Vector2(left + (full * (1.0 - p) if rtl else 0.0), 116)
		window.size = Vector2(full * p, 176)
		var l: Label = window.get_node("Words")
		l.size = Vector2(full, 176)
		l.position = Vector2(-full * (1.0 - p) if rtl else 0.0, (SIZE - _size) * 0.5)
		l.modulate = Color(0.86, 0.52, 0.2, smoothstep(0.0, 0.15, p) * (1.0 - smoothstep(0.0, 0.18, close)))   # deep gold, to stand out on the paper
		if p > 0.0 and p < 1.0:
			_glow = Vector2(left + full * (1.0 - p) if rtl else left + full * p, 204)
	queue_redraw()

## how much of the name is written, 0 to 1
func _pen() -> float:
	return smoothstep(0.58, 0.94, write)

func _draw() -> void:
	if write <= 0.0:
		return
	var shut := smoothstep(0.1, 0.5, close)        # the cover coming back over
	if close >= 0.5:
		_spine_view(smoothstep(0.5, 1.0, close))
		_beneath()
		return
	var appear := smoothstep(0.0, 0.12, write)
	var open := ease(smoothstep(0.18, 0.46, write), -1.8) * (1.0 - shut)     # the cover's swing, slow at both ends
	var leaves := smoothstep(0.42, 0.62, write) if close <= 0.0 else 1.0
	var light := smoothstep(0.5, 0.8, write) * (0.9 + 0.1 * sin(_t * 1.3)) * (1.0 - smoothstep(0.0, 0.3, close))
	# shut, the book lies in the middle; as it opens it settles with its spine in the middle
	var shift := PAGE.x * 0.5 * (1.0 - smoothstep(0.16, 0.42, write) + shut)
	_off = Vector2(shift, 6.0 * (1.0 - appear))
	draw_set_transform(_off, 0.0, Vector2.ONE)
	SoftGlow.paint(self, SPINE + Vector2(0, PAGE.y * 0.5), 300.0 * appear, Color(Ink.INK.lightened(0.2), 0.55 * appear))
	SoftGlow.paint(self, SPINE + Vector2(0, PAGE.y * 0.45), 330.0 * light, Color(Ink.GOLD, 0.32 * light))
	var a := Color(1, 1, 1, appear)
	# the back board and the block of pages on the left
	_board(-1.0, 1.0, a)
	_pages(-1.0, 1.0, a)
	# the leaves turning over from left to right once the cover is open
	for k in 3:
		var u := clampf(leaves * 3.0 - k * 0.8, 0.0, 1.0)
		if u > 0.0 and u < 1.0:
			_leaf(cos(u * PI) * -1.0, a)
	# the cover with the right block of pages, swinging on the spine: its face while it is still on the
	# left, the pages of the right side once it is over
	var s := cos(open * PI)
	if s > 0.0:
		_board(-s, 1.0, a, true)
	else:
		_board(-s, 1.0, a)
		_pages(-s, 1.0, a)
	# the rays and the gold dust rising off the open pages
	if light > 0.0:
		_rays(light)
		for k in 10:
			var u := fposmod(_t * 0.12 + k * 0.1, 1.0)
			var x := SPINE.x + sin(k * 2.7) * 200.0 + sin(_t * 0.7 + k) * 10.0
			var y := SPINE.y + PAGE.y * 0.62 - u * 190.0
			draw_circle(Vector2(x, y), 1.4 + (k % 3) * 0.6, Color(1.0, 0.88, 0.6, sin(u * PI) * 0.75 * light))
	if _glow.x >= 0.0:
		SoftGlow.paint(self, _glow, 60.0, Color(Ink.GOLD, 0.9))
	draw_set_transform(Vector2.ZERO)
	_beneath()

const SPINE_W := 96.0
const STAND := 1.4    # the spine stands taller than the shut book lay, to carry the name

## The shut book turning on its long edge until only its spine faces out, standing as on a shelf, with
## the game's name in gilt along it. `u` 0 is the cover full on, 1 the spine full on.
func _spine_view(u: float) -> void:
	var tall := (PAGE.y + 12.0) * lerpf(1.0, STAND, u)
	var top_y := lerpf(SPINE.y - 6.0, 16.0, u)
	var cw := (PAGE.x + 8.0) * (1.0 - u)
	var sw := SPINE_W * u
	var x0 := BOX.x * 0.5 - (cw + sw) * 0.5
	SoftGlow.paint(self, Vector2(BOX.x * 0.5, top_y + tall * 0.5), 260.0, Color(Ink.INK.lightened(0.2), 0.55))
	# the cover, narrowing as it turns away
	if cw > 1.0:
		var sx := cw / (PAGE.x + 8.0)
		draw_set_transform(Vector2(x0 + cw - sx * SPINE.x, 0), 0.0, Vector2(sx, 1.0))
		_board(-1.0, 1.0, Color(1, 1, 1, 1), u < 0.25)
		draw_set_transform(Vector2.ZERO)
	if sw < 1.0:
		return
	# the spine: rounded leather, raised bands, the name along it, a small gilt star at its foot
	var r := Rect2(x0 + cw, top_y, sw, tall)
	var shade := PackedColorArray([LEATHER.darkened(0.35), LEATHER.lightened(0.08), LEATHER.lightened(0.08), LEATHER.darkened(0.35)])
	draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x * 0.5, 0), r.position + Vector2(r.size.x * 0.5, r.size.y), r.position + Vector2(0, r.size.y)]), PackedColorArray([shade[0], shade[1], shade[1], shade[0]]))
	draw_polygon(PackedVector2Array([r.position + Vector2(r.size.x * 0.5, 0), Vector2(r.end.x, r.position.y), r.end, r.position + Vector2(r.size.x * 0.5, r.size.y)]), PackedColorArray([shade[2], shade[3], shade[3], shade[2]]))
	draw_rect(r, Color(LEATHER.darkened(0.5)), false, 2.0)
	var gold := Color(Ink.GOLD, u)
	for y in [14.0, 22.0, tall - 22.0, tall - 14.0]:
		draw_line(Vector2(r.position.x + 3, top_y + y), Vector2(r.end.x - 3, top_y + y), gold, 2.0, true)
	var name := tr(TITLE)
	var f := _name_font()
	var room := tall - 70.0
	var fs := 52
	var w := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if w > room:
		fs = int(fs * room / w)
		w = f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	fs = mini(fs, int(sw * 0.62))
	w = f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	# written along the spine so that it is read from the top down: the start of the line (the right end in
	# Arabic, the left in English) at the top
	var c := r.get_center() + Vector2(0, -4)
	draw_set_transform(c, -PI * 0.5 if Lang.arabic() else PI * 0.5, Vector2.ONE)
	var base := Vector2(-w * 0.5, fs * 0.32)
	draw_string(f, base + Vector2(0, 2), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.12, 0.04, 0.02, u))
	draw_string(f, base, name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, gold)
	draw_set_transform(Vector2.ZERO)
	SoftGlow.paint(self, c, 70.0, Color(Ink.GOLD, 0.12 * u * (0.8 + 0.2 * sin(_t * 1.3))))
	Ink.diamond(self, Vector2(r.get_center().x, top_y + tall - 34.0), 5.0 * u, gold)

## a board of the binding, `side` -1 left of the spine, 1 right (squeezed toward the spine as it turns)
func _board(side: float, _k: float, a: Color, face := false) -> void:
	var w := (PAGE.x + 8.0) * side
	var top := SPINE + Vector2(0, -6)
	var r := PackedVector2Array([top, top + Vector2(w, 0), top + Vector2(w, PAGE.y + 12.0), top + Vector2(0, PAGE.y + 12.0)])
	draw_colored_polygon(r, Color(LEATHER, a.a))
	draw_polyline(r + PackedVector2Array([r[0]]), Color(LEATHER.darkened(0.45), a.a), 2.0, true)
	if not face:
		return
	# the cover: a gold border, corner pieces, and a round boss in the middle with the eight-point star
	var mid := top + Vector2(w * 0.5, (PAGE.y + 12.0) * 0.5)
	var gold := Color(Ink.GOLD, a.a * 0.9)
	var inset := PackedVector2Array([top + Vector2(w * 0.08, 14), top + Vector2(w * 0.92, 14), top + Vector2(w * 0.92, PAGE.y - 2.0), top + Vector2(w * 0.08, PAGE.y - 2.0)])
	draw_polyline(inset + PackedVector2Array([inset[0]]), gold, 2.0, true)
	for c in inset:
		var d := (mid - c).normalized()
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(d.x * 26.0, 0), c + Vector2(0, d.y * 26.0)]), gold)
	draw_arc(mid, 34.0, 0.0, TAU, 32, gold, 2.0, true)
	var star := PackedVector2Array()
	for k in 16:
		var ang := k * TAU / 16.0 - PI * 0.5
		star.append(mid + Vector2(cos(ang) * absf(w) / PAGE.x, sin(ang)) * (24.0 if k % 2 == 0 else 10.0))
	draw_colored_polygon(star, gold)
	SoftGlow.paint(self, mid, 46.0, Color(Ink.GOLD, a.a * (0.25 + 0.15 * sin(_t * 2.0))))
	# the book's volume, in gilt letters across the top of the cover: the first act
	var squeeze := absf(w) / (PAGE.x + 8.0)
	if squeeze > 0.15:
		var f := NAME_FONT if Lang.arabic() else Ink.bold()
		var act := tr(ACT)
		var fs := 34 if Lang.arabic() else 26
		var tw := f.get_string_size(act, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_set_transform(_off + mid + Vector2(0, -64), 0.0, Vector2(squeeze, 1.0))
		draw_string(f, Vector2(-tw * 0.5, 0), act, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.16, 0.05, 0.03, a.a))
		draw_string(f, Vector2(-tw * 0.5, -2), act, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, gold)
		draw_set_transform(_off, 0.0, Vector2.ONE)
		var rule := 60.0 * squeeze
		draw_line(mid + Vector2(-rule, -52), mid + Vector2(rule, -52), Color(gold, gold.a * 0.7), 1.2, true)
	# the clasp across the fore-edge
	var edge := top.x + w
	draw_rect(Rect2(minf(edge, edge - signf(w) * 22.0), mid.y - 9.0, 22.0, 18.0), gold)

## the block of pages on one side: the stacked edges, and the top page bowing up from the spine
func _pages(side: float, _k: float, a: Color) -> void:
	var w := PAGE.x * side
	# the block's thickness: many leaves, their edges showing under the top one
	for k in 5:
		var off := 10.0 - k * 2.2
		_page_shape(w * (1.0 - 0.004 * k), Vector2(0, off), PARCHMENT.darkened(0.42 - k * 0.07), a.a)
	_page_shape(w, Vector2.ZERO, PARCHMENT if side > 0.0 else PARCHMENT.darkened(0.05), a.a, true)

func _page_shape(w: float, off: Vector2, col: Color, alpha: float, top := false) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		pts.append(SPINE + off + Vector2(w * u, -SAG * sin(pow(u, 0.6) * PI * 0.9)))
	for i in 13:
		var u := 1.0 - i / 12.0
		pts.append(SPINE + off + Vector2(w * u, PAGE.y - SAG * 0.6 * sin(pow(u, 0.6) * PI * 0.9)))
	draw_colored_polygon(pts, Color(col, alpha))
	if top and absf(w) > 20.0:
		# the grain of the paper, and its edges browned with age, darkest at the fore-edge
		var box := Rect2(SPINE + Vector2(minf(0.0, w), -SAG * 0.4), Vector2(absf(w), PAGE.y))
		draw_texture_rect_region(Textures.paper(), box, Rect2(box.position, box.size), Color(1, 1, 1, alpha * 0.9))
		for k in 4:
			var f := 1.0 - k * 0.07
			var band := PackedVector2Array()
			for i in 13:
				var u := lerpf(f, 1.0, i / 12.0)
				band.append(SPINE + Vector2(w * u, -SAG * sin(pow(u, 0.6) * PI * 0.9) + 2.0))
			band.append(SPINE + Vector2(w, PAGE.y - 2.0))
			band.append(SPINE + Vector2(w * f, PAGE.y - SAG * 0.6 * sin(pow(f, 0.6) * PI * 0.9) - 2.0))
			draw_colored_polygon(band, Color(0.42, 0.27, 0.13, alpha * 0.07))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.45, 0.32, 0.2, alpha * 0.7), 1.2, true)
		# the shade in the gutter, and fine rules framing the page
		draw_rect(Rect2(SPINE + Vector2(minf(0.0, w * 0.06), 0), Vector2(absf(w) * 0.06, PAGE.y)), Color(0.3, 0.2, 0.12, alpha * 0.25))
		for y in [18.0, PAGE.y - 22.0]:
			draw_line(SPINE + Vector2(w * 0.12, y), SPINE + Vector2(w * 0.88, y), Color(0.62, 0.42, 0.2, alpha * 0.55), 1.2, true)
			Ink.diamond(self, SPINE + Vector2(w * 0.5, y), 3.5, Color(0.62, 0.42, 0.2, alpha * 0.7))

## one leaf in the middle of its turn, `s` from -1 (lying left) to 1 (lying right)
func _leaf(s: float, a: Color) -> void:
	_page_shape(PAGE.x * s, Vector2(0, -2), PARCHMENT.lerp(Color(0.62, 0.5, 0.36), 1.0 - absf(s)), a.a)

## rays standing up out of the open pages
func _rays(a: float) -> void:
	for k in 7:
		var lean := (k - 3) * 0.24 + 0.03 * sin(_t * 0.6 + k * 1.7)
		var reach := 170.0 + 16.0 * sin(_t * 0.9 + k * 2.3)
		var up := Vector2(sin(lean), -cos(lean)) * reach
		var foot := SPINE + Vector2((k - 3) * 40.0, PAGE.y * 0.55)
		var side := up.orthogonal().normalized() * 18.0
		var lit := Color(Ink.GOLD, (0.16 if k % 2 == 0 else 0.1) * a)
		draw_polygon(PackedVector2Array([foot + side * 0.25, foot - side * 0.25, foot + up - side, foot + up + side]), PackedColorArray([lit, lit, Color(lit, 0), Color(lit, 0)]))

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

