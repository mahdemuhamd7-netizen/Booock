extends CanvasLayer
## Transition Manager: the book-opening and book-closing scenes, the same for every book.
## open_book: the book rises from where it stands, opens, ink spreads from the spine, the pages fill the screen.
## reveal: the new world appears through a widening ring of ink. close_book: ink closes in, the book shuts.

const PAGE := Color(0.93, 0.89, 0.8)
const INK := Color(0.03, 0.028, 0.025)
const GOLD := Color(0.97, 0.74, 0.44)

var _mode := ""
var _t := 0.0
var _from := Vector2.ZERO
var _colour := Color.BROWN
var _canvas: Control
var _rng := RandomNumberGenerator.new()
var _veins: Array = []

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)
	_rng.seed = 3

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
	_veins.clear()
	for i in 9:
		_veins.append([_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.5, 1.0), _rng.randf_range(0, TAU)])
	await _run("rise", 0.7)
	await _run("open", 0.9)
	await _run("fill", 0.6)
	_mode = "black"

func reveal() -> void:
	await _run("reveal", 0.8)
	_mode = ""
	_canvas.queue_redraw()

func close_book(colour: Color) -> void:
	_colour = colour
	await _run("close_ink", 0.6)
	await _run("shut", 0.7)
	_mode = "black"

func _process(_delta: float) -> void:
	if _mode != "":
		_canvas.queue_redraw()

func _book_rect(t: float) -> Rect2:
	var vp := _canvas.size
	var big := Vector2(240, 320)
	var small := Vector2(26, 36)
	var s := small.lerp(big, t)
	var c := _from.lerp(vp * 0.5, t)
	return Rect2(c - s * 0.5, s)

func _draw_book(r: Rect2, open: float) -> void:
	var spine := r.position.x + r.size.x * 0.5
	# right page under the cover, then the cover swinging over the spine to the left
	var right := Rect2(Vector2(spine, r.position.y), Vector2(r.size.x * 0.5, r.size.y))
	_canvas.draw_rect(right.grow(2), _colour.darkened(0.3))
	_canvas.draw_rect(right, PAGE.darkened(0.05) if open > 0.0 else _colour)
	var cover_w := r.size.x * 0.5 * cos(open * PI)        # +half (closed) to -half (open to the left)
	var cover := Rect2(Vector2(spine + minf(0.0, cover_w), r.position.y), Vector2(absf(cover_w), r.size.y))
	_canvas.draw_rect(cover, _colour if cover_w > 0.0 else PAGE.darkened(0.1))
	if cover_w > 0.0:
		_canvas.draw_rect(Rect2(cover.position + Vector2(cover.size.x * 0.18, r.size.y * 0.2), Vector2(cover.size.x * 0.64, 3)), GOLD * Color(1, 1, 1, 0.7))
	_canvas.draw_line(Vector2(spine, r.position.y), Vector2(spine, r.end.y), _colour.darkened(0.5), 3.0)

func _draw_veins(r: Rect2, grow: float, alpha: float) -> void:
	var spine := Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5)
	for v in _veins:
		var pts := PackedVector2Array([spine])
		var dir := Vector2(v[0], -0.2 + v[1] * 0.4).normalized()
		var p := spine
		for k in 10:
			var bend := sin(v[2] + k * 0.8) * 0.35
			dir = dir.rotated(bend * 0.3)
			p += dir * r.size.x * 0.09 * grow
			pts.append(p)
		_canvas.draw_polyline(pts, INK * Color(1, 1, 1, alpha), 3.0 * (1.0 - grow * 0.4), true)

func _draw_canvas() -> void:
	var vp := _canvas.size
	match _mode:
		"rise":
			var e := ease(_t, -2.2)
			_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.55 * e))
			var r := _book_rect(e)
			_canvas.draw_circle(r.get_center(), r.size.x * (0.8 + 0.2 * sin(_t * 6.0)), GOLD * Color(1, 1, 1, 0.12 * e))
			_draw_book(r, 0.0)
		"open":
			_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.55))
			var r := _book_rect(1.0)
			var e := ease(_t, -2.0)
			_canvas.draw_circle(r.get_center(), r.size.x * (0.9 + 0.5 * e), GOLD * Color(1, 1, 1, 0.18 * e))
			_draw_book(r, e)
			if e > 0.5:
				_draw_veins(r, (e - 0.5) * 2.0, 0.9)
		"fill":
			var e := ease(_t, 2.0)
			var r := _book_rect(1.0)
			var page := Rect2(r.position, r.size).grow_individual(r.size.x * 0.5, 0, 0, 0)
			var full := Rect2(Vector2(-40, -40), vp + Vector2(80, 80))
			var cur := Rect2(page.position.lerp(full.position, e), page.size.lerp(full.size, e))
			_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.55 + 0.45 * e))
			_canvas.draw_rect(cur, PAGE.lerp(INK, clampf((e - 0.55) / 0.45, 0.0, 1.0)))
			_draw_veins(Rect2(cur.position + Vector2(cur.size.x * 0.25, 0), Vector2(cur.size.x * 0.5, cur.size.y)), 1.0, 1.0 - e)
		"black":
			_canvas.draw_rect(Rect2(Vector2.ZERO, vp), INK)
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
			_from = vp * 0.5
			var r := _book_rect(1.0 - e * 0.2)
			_draw_book(r, 1.0 - e)
			_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(INK, clampf((_t - 0.7) / 0.3, 0.0, 1.0)))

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
