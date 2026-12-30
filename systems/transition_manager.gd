extends CanvasLayer
## Transition Manager: the book-opening and book-closing scenes, the same for every book.
## open_book: the book rises from where it stands into a pool of light, its cover swings open over pages of
## writing, a few leaves turn, light rises from the spine, and the pages rush up to fill the screen.
## reveal: the new world appears through a widening ring of ink. close_book: ink closes in, the book shuts.

const PAGE := Color(0.93, 0.89, 0.8)
const INK := Color(0.03, 0.028, 0.025)
const GOLD := Color(0.97, 0.74, 0.44)

var _mode := ""
var _t := 0.0
var _from := Vector2.ZERO
var _colour := Color.BROWN
var _canvas: Control
var _name := ""
var _under := ""
var _id := &""      # the book in hand: its own mark is on the cover
var _rng := RandomNumberGenerator.new()
var _font: Font = preload("res://resources/fonts/text_bold.tres")

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)
	_rng.seed = 3

## What the dark between two worlds says while the next one is read: where he is going.
func card(name: String, under := "", id := &"") -> void:
	_name = name
	_id = id
	_under = under

func _card(a: float) -> void:
	if a <= 0.0 or _name == "":
		return
	var mid := _canvas.size * 0.5
	SoftGlow.paint(_canvas, mid, 320.0, Color(GOLD, 0.13 * a))
	for l in [[Ink.bold(), _name, -14.0, 48, GOLD], [Ink.regular(), _under, 58.0, 26, Color(PAGE, 0.8)]]:
		_canvas.draw_string(l[0], Vector2(0, mid.y + l[2]), tr(l[1]), HORIZONTAL_ALIGNMENT_CENTER, _canvas.size.x, l[3], Color(l[4], l[4].a * a), TextServer.JUSTIFICATION_NONE, Lang.direction())
	for side in [-1.0, 1.0]:
		_canvas.draw_line(mid + Vector2(16 * side, 12), mid + Vector2(150 * side, 12), Color(GOLD, 0.6 * a), 1.5, true)
	Ink.diamond(_canvas, mid + Vector2(0, 12), 6.0, Color(GOLD, a))

func active() -> bool:
	return _mode != ""

func _run(mode: String, secs: float) -> void:
	_mode = mode
	_t = 0.0
	var tw := create_tween()
	tw.tween_property(self, "_t", 1.0, secs)
	tw.tween_callback(_canvas.queue_redraw)
	await tw.finished

func open_book(screen_pos: Vector2, colour: Color) -> void:
	_from = screen_pos
	_colour = colour
	Sound.play(&"book_open", null, 0.0)
	await _run("rise", 0.5)
	await _run("open", 0.7)
	await _run("fill", 0.45)
	_mode = "black"

func reveal() -> void:
	Sound.play(&"reveal", null, 0.0)
	await _run("reveal", 0.6)
	_mode = ""
	_canvas.queue_redraw()

func close_book(colour: Color) -> void:
	_colour = colour
	Sound.play(&"book_shut", null, 0.0)
	await _run("close_ink", 0.45)
	await _run("shut", 0.55)
	_mode = "black"

func _process(_delta: float) -> void:
	if _mode != "":
		_canvas.queue_redraw()

const COVER := Vector2(200, 280)   # the closed book at full size, in screen pixels

## Where the book's spine sits and how big the book is, from where it stood (t 0) to the middle (t 1).
func _book_at(t: float) -> Array:
	var vp := _canvas.size
	var s := lerpf(0.13, 1.0, t)
	return [_from.lerp(vp * 0.5 + Vector2(0, 10), t), s]

## The book, drawn around its spine at the origin (use with draw_set_transform).
## open 0 shut, 1 lying open; flip 0..1 sends a few loose leaves over from right to left.
func _draw_book(open: float, flip: float, glow: float) -> void:
	var w := COVER.x
	var h := COVER.y
	var top := -h * 0.5
	var cv := _canvas
	var dark := _colour.darkened(0.55)
	# shadow under the book
	cv.draw_rect(Rect2(Vector2(-w * (0.55 + 0.5 * open), h * 0.5 + 2), Vector2(w * (1.1 + open), 10)), Color(0, 0, 0, 0.35))
	# back cover and the right-hand block of pages, with their edges stacked at the outer side
	cv.draw_rect(Rect2(Vector2(-4, top - 4), Vector2(w + 8, h + 8)), dark)
	if open > 0.0:
		_pages(Rect2(Vector2(0, top), Vector2(w - 6, h)), 1.0, open)
	# once the cover has crossed the spine, the left-hand pages lie under it
	var cw := w * cos(open * PI)
	if cw < 0.0:
		# the inside of the cover, with the first pages turned over onto it
		cv.draw_rect(Rect2(Vector2(cw - 4, top - 4), Vector2(-cw + 4, h + 8)), _colour.darkened(0.25))
		if cw < -12.0:
			_pages(Rect2(Vector2(cw + 6, top), Vector2(-cw - 6, h)), -1.0, open)
	# loose leaves turning over
	for k in 3:
		var f := clampf(flip * 1.6 - k * 0.3, 0.0, 1.0)
		if f > 0.0 and f < 1.0:
			var lw := (w - 14.0) * cos(f * PI)
			var leaf := Rect2(Vector2(minf(0.0, lw), top + 4), Vector2(absf(lw), h - 8))
			cv.draw_rect(leaf, PAGE.darkened(0.02 + 0.08 * (1.0 - absf(cos(f * PI)))))
			cv.draw_line(Vector2(lw, top + 4), Vector2(lw, top + h - 4), PAGE.darkened(0.35), 1.5)
	# the front cover, in the book's colour with a gold frame and a mark, until it lies flat on the left
	if cw > 1.0:
		var cr := Rect2(Vector2(0, top - 4), Vector2(cw, h + 8))
		if true:
			cv.draw_rect(cr, _colour)
			var inner := cr.grow(-12.0 * absf(cw) / w)
			cv.draw_rect(inner, GOLD * Color(1, 1, 1, 0.8), false, 2.0)
			cv.draw_rect(inner.grow(-6.0 * absf(cw) / w), GOLD * Color(1, 1, 1, 0.35), false, 1.0)
			var c := inner.get_center()
			var sx := absf(cw) / w
			cv.draw_set_transform_matrix(_xf * Transform2D(0, Vector2(sx, 1), 0, c))
			if BookCover.STYLE.has(_id):
				BookCover._mark(cv, BookCover.STYLE[_id][1], Vector2.ZERO, 34.0, _colour, BookCover.State.AVAILABLE, _t)
			else:
				cv.draw_arc(Vector2.ZERO, 26, 0, TAU, 32, GOLD, 2.5)
			cv.draw_set_transform_matrix(_xf)
	# spine
	cv.draw_rect(Rect2(Vector2(-3, top - 5), Vector2(6, h + 10)), _colour.darkened(0.35))
	# light rising from between the pages
	if glow > 0.0:
		SoftGlow.paint(cv, Vector2(0, -10), 330.0 * (0.6 + glow * 0.6), Color(GOLD, 0.6 * glow))
		cv.draw_rect(Rect2(Vector2(-3, top + 6), Vector2(6, h - 12)), Color(1.0, 0.92, 0.75, 0.8 * glow))

## A block of pages: a stacked edge on the outer side and faint lines of writing.
func _pages(r: Rect2, side: float, open: float) -> void:
	var cv := _canvas
	var outer := r.end.x if side > 0.0 else r.position.x
	for k in 4:
		var e := Rect2(Vector2(outer - (k * 2.0 + 2.0) * side - (0.0 if side > 0.0 else 0.0), r.position.y + k), Vector2(2.0, r.size.y - k * 2.0))
		cv.draw_rect(e, PAGE.darkened(0.25 + 0.06 * k))
	cv.draw_rect(r, PAGE)
	# the page darkens toward the spine, where it curves down into the gutter
	var gut := r.position.x if side > 0.0 else r.end.x - 14.0
	cv.draw_rect(Rect2(Vector2(gut, r.position.y), Vector2(14, r.size.y)), PAGE.darkened(0.14))
	var a := clampf((open - 0.6) / 0.4, 0.0, 1.0)
	if a <= 0.0 or r.size.x < 40.0:
		return
	var y := r.position.y + 34.0
	var row := 0
	while y < r.end.y - 26.0:
		var x := r.position.x + 22.0
		var x_end := r.end.x - 18.0 - (40.0 if row % 5 == 4 else 0.0)
		while x < x_end:
			var len := 10.0 + fmod((x + y) * 7.3, 22.0)
			cv.draw_line(Vector2(x, y), Vector2(minf(x + len, x_end), y), INK * Color(1, 1, 1, 0.45 * a), 2.0)
			x += len + 6.0
		y += 16.0
		row += 1

var _xf := Transform2D.IDENTITY

func _with_book(centre: Vector2, scale: float) -> void:
	_xf = Transform2D(0, Vector2(scale, scale), 0, centre)
	_canvas.draw_set_transform_matrix(_xf)

func _end_book() -> void:
	_xf = Transform2D.IDENTITY
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

## Motes of light and flecks of pages drifting up out of the open book.
func _motes(centre: Vector2, scale: float, amount: float) -> void:
	for i in 26:
		var life := fmod(_t * 0.9 + i * 0.137, 1.0)
		var x := centre.x + (sin(i * 12.9) * 120.0 + sin(life * 6.0 + i) * 14.0) * scale
		var y := centre.y - (20.0 + life * 260.0) * scale
		var a := sin(life * PI) * amount
		if i % 3 == 0:   # a fleck of a page among the motes
			var r := Vector2.from_angle(_t * 2.0 + i) * 6.0 * scale
			var n := r.orthogonal() * 0.7
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, y) - r - n, Vector2(x, y) + r - n, Vector2(x, y) + r + n, Vector2(x, y) - r + n]), Color(GOLD.lightened(0.3), 0.8 * a))
		else:
			SoftGlow.paint(_canvas, Vector2(x, y), (7.0 + (i % 3) * 4.0) * scale, Color(GOLD.lightened(0.3), 0.7 * a))

func _draw_canvas() -> void:
	var vp := _canvas.size
	match _mode:
		"rise":
			var e := ease(_t, -2.2)
			_vignette(vp, 0.72 * e)
			var at := _book_at(e)
			_with_book(at[0], at[1])
			SoftGlow.paint(_canvas, Vector2.ZERO, 330.0 * (0.95 + 0.05 * sin(_t * 6.0)), Color(GOLD, 0.35 * e))
			_draw_book(0.0, 0.0, 0.0)
			_end_book()
		"open":
			_vignette(vp, 0.72)
			var at := _book_at(1.0)
			var e := ease(_t, -2.0)
			_with_book(at[0], at[1])
			_draw_book(e, clampf((_t - 0.55) / 0.45, 0.0, 1.0), clampf((e - 0.3) / 0.7, 0.0, 1.0))
			_end_book()
			_motes(at[0], at[1], clampf((e - 0.5) * 2.0, 0.0, 1.0))
		"fill":
			# the open pages rush up to fill the view while their light swells, then the ink closes over
			var e := ease(_t, 2.2)
			var at := _book_at(1.0)
			var sc := lerpf(1.0, 7.0, e)
			_vignette(vp, 0.72 + 0.28 * e)
			_with_book(at[0] + Vector2(0, 40.0 * e), sc)
			_draw_book(1.0, 1.0, 1.0)
			_end_book()
			_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(1.0, 0.93, 0.78, clampf(e * 1.4 - 0.2, 0.0, 0.85)))
			_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(INK, clampf((_t - 0.65) / 0.35, 0.0, 1.0)))
			_card(clampf((_t - 0.8) / 0.2, 0.0, 1.0))
		"black":
			_canvas.draw_rect(Rect2(Vector2.ZERO, vp), INK)
			_card(1.0)
		"reveal":
			# the world shows through a widening, ragged ring of ink
			var e := ease(_t, -1.8)
			var rad := vp.length() * 0.6 * e
			var poly := PackedVector2Array()
			for k in 48:
				var a := TAU * k / 48.0
				var wob := 1.0 + 0.08 * sin(a * 5.0 + _t * 4.0)
				poly.append(vp * 0.5 + Vector2(cos(a), sin(a)) * rad * wob)
			_ring_outside(poly, vp)
			_card(1.0 - _t * 2.5)
		"close_ink":
			var e := ease(_t, 1.8)
			var rad := vp.length() * 0.6 * (1.0 - e)
			var poly := PackedVector2Array()
			for k in 48:
				var a := TAU * k / 48.0
				var wob := 1.0 + 0.1 * sin(a * 6.0 - _t * 5.0)
				poly.append(vp * 0.5 + Vector2(cos(a), sin(a)) * rad * wob)
			_ring_outside(poly, vp)
		"shut":
			_canvas.draw_rect(Rect2(Vector2.ZERO, vp), INK)
			var e := ease(_t, -2.0)
			_with_book(vp * 0.5 + Vector2(0, 10), 1.0 - e * 0.2)
			_draw_book(1.0 - e, 0.0, 1.0 - e)
			_end_book()
			_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(INK, clampf((_t - 0.7) / 0.3, 0.0, 1.0)))
			_card(clampf((_t - 0.8) / 0.2, 0.0, 1.0))

## darkens the screen, more at the edges than in the middle, so the book stands in a pool of light
func _vignette(vp: Vector2, amount: float) -> void:
	_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.5 * amount))
	for k in 4:
		var m := 40.0 + k * 70.0
		var c := Color(0, 0, 0, 0.12 * amount)
		_canvas.draw_rect(Rect2(Vector2.ZERO, Vector2(vp.x, m)), c)
		_canvas.draw_rect(Rect2(Vector2(0, vp.y - m), Vector2(vp.x, m)), c)
		_canvas.draw_rect(Rect2(Vector2.ZERO, Vector2(m, vp.y)), c)
		_canvas.draw_rect(Rect2(Vector2(vp.x - m, 0), Vector2(m, vp.y)), c)

## fills everything outside the polygon with ink
func _ring_outside(hole: PackedVector2Array, vp: Vector2) -> void:
	if hole.is_empty() or (hole[0] - vp * 0.5).length() < 2.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, vp), INK)
		return
	var n := hole.size()
	var far := vp.length()
	for k in n:
		var a := hole[k]
		var b := hole[(k + 1) % n]
		var da := (a - vp * 0.5).normalized() * far
		var db := (b - vp * 0.5).normalized() * far
		_canvas.draw_colored_polygon(PackedVector2Array([a, b, vp * 0.5 + db, vp * 0.5 + da]), INK)
	_canvas.draw_polyline(hole + PackedVector2Array([hole[0]]), GOLD * Color(1, 1, 1, 0.35), 2.0, true)
