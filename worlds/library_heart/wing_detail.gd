class_name WingDetail
extends Node2D
## The furnishings of a wing, each beside the book it belongs to, so what stands round a book tells of
## the world inside it: a stopped clock by the stopped clocks, a calendar losing its days by "Yesterday",
## sand running upward by "Tomorrow", and so on for every wing. Between the books stand things of the
## wing's own trade. Drawn facing along the wing, whichever way it runs; redrawn only while on screen.

const INK := Color(0.07, 0.06, 0.055)
const WOOD := Color(0.16, 0.115, 0.085)
const BRASS := Color(0.86, 0.66, 0.36)
const PAPER := Color(0.88, 0.84, 0.74)
const GLASS := Color(0.75, 0.88, 0.95)
## where things stand: [distance from the door, height] (0 the floor, -280 the gallery, -24 the dais)
const BY_BOOK := [[[395.0, 0.0], [620.0, 0.0]], [[1330.0, -280.0], [1630.0, -280.0]], [[2290.0, -24.0], [2520.0, -24.0]]]
const BETWEEN := [[1340.0, 0.0], [1580.0, 0.0], [1820.0, 0.0], [2160.0, 0.0]]
const WIDEST := 420.0       # no thing reaches further than this from where it stands

var ws: WingSection
var _t := 0.0
var _font: Font

func _ready() -> void:
	_font = load("res://resources/fonts/text.tres")
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

func _process(delta: float) -> void:
	_t += delta
	var r := ws.span(0.0, WingSection.LENGTH, -ws.height, ws.height)
	var xf := get_global_transform_with_canvas()
	if Rect2(xf * r.position, Vector2.ZERO).expand(xf * r.end).intersects(get_viewport_rect()):
		queue_redraw()

## starts drawing a thing standing at a spot, facing along the wing
func _at(spot: Array) -> void:
	draw_set_transform(Vector2(ws.x_of(spot[0]), spot[1]), 0.0, Vector2(float(ws.dir), 1.0))

func _draw() -> void:
	if ws == null:
		return
	var col := ws.wing.colour
	var fns: Array = []
	match ws.wing.id:
		1: fns = [[_still_clock, _watches], [_calendar, _hourglass_down], [_hourglass_up, _telescope], [_parts_chest, _wall_clock, _sundial, _watches]]
		2: fns = [[_wandering_shadow, _dim_lantern], [_last_candle, _stubs], [_black_mirror, _shards], [_wax_pool, _curtain, _snuffer, _dim_lantern]]
		3: fns = [[_name_tags, _drawers], [_sleeping_town, _moth_lamp], [_letter_desk, _letter_slot], [_letter_piles, _trunk, _inkpot, _letter_piles]]
		4: fns = [[_crystals, _glass_crown], [_tiny_city, _gauge], [_upside_sea, _ship_bottle], [_springs, _scales, _anvil, _springs]]
		5: fns = [[_garden, _watering_can], [_cradle, _picture_books], [_seven_doors, _seven_keys], [_feathers, _paper_moon, _feathers, _paper_moon]]
		6: fns = [[_empty_chair, _crumples], [_white_page, _sketch_shelf], [_ink_seed, _ink_sprout], [_ink_spill, _crossed_words, _sketch_chair, _crumples]]
	var seen := (get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()).grow(WIDEST)
	for b in 4:
		var spots: Array = BY_BOOK[b] if b < 3 else BETWEEN
		for k in spots.size():
			if seen.has_point(Vector2(ws.x_of(spots[k][0]), spots[k][1])):
				_at(spots[k])
				fns[b][k].call(col)
	draw_set_transform(Vector2.ZERO)

# ---------------- Time ----------------

## a tall case clock, stopped at five to midnight like the city in "The Stopped Clocks"
func _still_clock(col: Color) -> void:
	Painted.slab(self, Rect2(-16, -150, 32, 150), WOOD)
	Textures.paint(self, Rect2(-16, -150, 32, 150), Textures.wood(), 0.5)
	Painted.slab(self, Rect2(-20, -158, 40, 10), WOOD.lightened(0.1))
	Painted.slab(self, Rect2(-8, -96, 16, 70), INK)
	draw_line(Vector2(0, -92), Vector2(0, -44), BRASS.darkened(0.3), 2.0)
	draw_circle(Vector2(0, -40), 6.0, BRASS.darkened(0.2))
	ClockFace.draw_on(self, Vector2(0, -126), 13.0, BRASS, INK, 11.0, 55.0)

func _watches(col: Color) -> void:
	Painted.slab(self, Rect2(-26, -34, 52, 6), WOOD.lightened(0.05))
	Painted.slab(self, Rect2(-22, -28, 4, 28), WOOD)
	Painted.slab(self, Rect2(18, -28, 4, 28), WOOD)
	for i in 3:
		var c := Vector2(-14 + i * 14, -42 + (i % 2) * 2)
		draw_arc(c, 6.0, 0, TAU, 14, BRASS, 1.5, true)
		ClockFace.draw_on(self, c, 5.0, BRASS.darkened(0.2), INK, 11.0, 55.0)

## a wall calendar for "Yesterday": its pages lift and fly back onto it, never forward
func _calendar(col: Color) -> void:
	Painted.slab(self, Rect2(-18, -120, 36, 44), PAPER.darkened(0.2))
	Painted.slab(self, Rect2(-18, -120, 36, 8), col.darkened(0.3))
	for k in 3:
		draw_line(Vector2(-12, -104 + k * 8), Vector2(12, -104 + k * 8), Color(INK, 0.4), 1.0)
	for k in 3:
		var u := fposmod(_t * 0.25 + k / 3.0, 1.0)
		var p := Vector2(-18 + 60.0 * (1.0 - u), -150.0 + 40.0 * u + sin(u * 6.0 + k) * 6.0)   # coming back in
		Painted.cut(self, PackedVector2Array([p, p + Vector2(10, 2), p + Vector2(9, 12), p + Vector2(-1, 10)]), Color(PAPER, 0.7 * sin(u * PI)))

func _hourglass_down(col: Color) -> void:
	_glass(col, false)

## for "Tomorrow": its sand runs upward
func _hourglass_up(col: Color) -> void:
	_glass(col, true)

func _glass(col: Color, up: bool) -> void:
	Painted.slab(self, Rect2(-14, -62, 28, 4), WOOD.lightened(0.1))
	Painted.slab(self, Rect2(-14, -2, 28, 4), WOOD.lightened(0.1))
	Painted.cut(self, PackedVector2Array([Vector2(-11, -58), Vector2(11, -58), Vector2(0, -30)]), Color(GLASS, 0.18))
	Painted.cut(self, PackedVector2Array([Vector2(-11, -2), Vector2(11, -2), Vector2(0, -30)]), Color(GLASS, 0.18))
	var u := fposmod(_t * 0.08, 1.0)
	var full := u if up else 1.0 - u
	var sand := Color(0.85, 0.65, 0.38)
	if full > 0.05:
		Painted.cut(self, PackedVector2Array([Vector2(-11 * full, -58 + 28 * (1 - full)), Vector2(11 * full, -58 + 28 * (1 - full)), Vector2(0, -32)]), sand)
	if full < 0.95:
		Painted.cut(self, PackedVector2Array([Vector2(-11, -2), Vector2(11, -2), Vector2(11 * (1 - full) * 0.8, -2 - 26 * (1 - full)), Vector2(-11 * (1 - full) * 0.8, -2 - 26 * (1 - full))]), sand)
	for k in 4:
		var g := fposmod(_t * 1.6 + k * 0.25, 1.0)
		draw_circle(Vector2(0, (-2.0 - 28.0 * g) if up else (-32.0 + 28.0 * g)), 1.1, sand.lightened(0.2))
	if up:
		SoftGlow.paint(self, Vector2(0, -30), 40.0, Color(col, 0.15))

func _telescope(col: Color) -> void:
	draw_line(Vector2(-10, 0), Vector2(0, -36), INK, 2.5)
	draw_line(Vector2(10, 0), Vector2(0, -36), INK, 2.5)
	draw_line(Vector2(0, 0), Vector2(0, -36), INK, 2.0)
	draw_set_transform(Vector2(ws.x_of(BY_BOOK[2][1][0]), BY_BOOK[2][1][1] - 40.0), -0.7 * ws.dir, Vector2(float(ws.dir), 1.0))
	Painted.slab(self, Rect2(-22, -5, 44, 10), BRASS.darkened(0.25))
	Painted.slab(self, Rect2(22, -7, 10, 14), BRASS.darkened(0.1))
	Painted.slab(self, Rect2(-30, -3, 8, 6), BRASS.darkened(0.4))

func _parts_chest(col: Color) -> void:
	Painted.slab(self, Rect2(-24, -26, 48, 26), WOOD)
	Textures.paint(self, Rect2(-24, -26, 48, 26), Textures.wood(), 0.5)
	Painted.slab(self, Rect2(-26, -30, 52, 6), WOOD.lightened(0.1))
	for k in 4:
		var c := Vector2(-14 + k * 9, -34 - (k % 2) * 3)
		for s in 6:
			draw_line(c, c + Vector2.from_angle(s * TAU / 6 + _t * 0.2) * 4.0, BRASS.darkened(0.2), 1.5)

func _wall_clock(col: Color) -> void:
	var c := Vector2(0, -170)
	ClockFace.draw_on(self, c, 16.0, BRASS, INK, 11.0, 55.0)
	var a := sin(_t * 2.4) * 0.35
	draw_line(c + Vector2(0, 18), c + Vector2(0, 18) + Vector2(sin(a), cos(a)) * 40.0, BRASS.darkened(0.3), 1.5)
	draw_circle(c + Vector2(0, 18) + Vector2(sin(a), cos(a)) * 40.0, 4.0, BRASS)

func _sundial(col: Color) -> void:
	Painted.slab(self, Rect2(-8, -40, 16, 40), Color(0.2, 0.17, 0.15))
	Painted.slab(self, Rect2(-18, -46, 36, 6), Color(0.24, 0.2, 0.17))
	Painted.cut(self, PackedVector2Array([Vector2(-2, -46), Vector2(2, -46), Vector2(0, -62)]), BRASS.darkened(0.2))
	draw_line(Vector2(0, -46), Vector2(16, -44), Color(0, 0, 0, 0.5), 2.0)

# ---------------- Shadows ----------------

## for "The Living Shadow": a candle whose shadow on the wall does not move as the flame does
func _wandering_shadow(col: Color) -> void:
	_candle(Vector2.ZERO, 34.0, col)
	var lean := sin(_t * 0.6) * 0.5
	var sh := PackedVector2Array([Vector2(-6, -36), Vector2(6, -36), Vector2(30 + lean * 40, -150), Vector2(10 + lean * 40, -170)])
	Painted.cut(self, sh, Color(0, 0, 0, 0.35))
	draw_circle(Vector2(20 + lean * 40, -172), 10.0, Color(0, 0, 0, 0.35))

func _candle(at: Vector2, h: float, col: Color) -> void:
	Painted.slab(self, Rect2(at + Vector2(-4, -h), Vector2(8, h)), PAPER.darkened(0.15))
	var f := sin(_t * 9.0 + at.x) * 1.2
	SoftGlow.paint(self, at + Vector2(0, -h - 6), 46.0, Color(col.lerp(Color(1, 0.8, 0.5), 0.5), 0.25))
	Painted.cut(self, PackedVector2Array([at + Vector2(-3, -h - 2), at + Vector2(3, -h - 2), at + Vector2(f, -h - 13)]), Color(1.0, 0.85, 0.55))

func _dim_lantern(col: Color) -> void:
	var g := 0.4 + 0.3 * sin(_t * 3.1) * sin(_t * 1.7)
	SoftGlow.paint(self, Vector2(0, -20), 50.0, Color(col, 0.12 * g + 0.05))
	Painted.slab(self, Rect2(-9, -34, 18, 30), Color(col, 0.25 + 0.3 * g))
	Painted.slab(self, Rect2(-11, -38, 22, 5), INK)
	Painted.slab(self, Rect2(-11, -5, 22, 5), INK)
	draw_line(Vector2(-4, -34), Vector2(4, -8), Color(1, 1, 1, 0.4), 1.0)    # a crack in its glass

## for "The Last Light": one candle on a tall holder, its glow wide and wavering
func _last_candle(col: Color) -> void:
	Painted.slab(self, Rect2(-3, -60, 6, 60), INK)
	Painted.slab(self, Rect2(-14, -4, 28, 4), INK)
	Painted.slab(self, Rect2(-10, -64, 20, 4), BRASS.darkened(0.3))
	SoftGlow.paint(self, Vector2(0, -90), 130.0 + sin(_t * 5.0) * 10.0, Color(1.0, 0.8, 0.5, 0.18))
	_candle(Vector2(0, -64), 20.0, col)

func _stubs(col: Color) -> void:
	for k in 4:
		_candle(Vector2(-18 + k * 12, 0), 6.0 + (k * 5) % 11, col)
	for k in 2:   # smoke from the ones gone out
		var u := fposmod(_t * 0.3 + k * 0.5, 1.0)
		draw_circle(Vector2(-6 + k * 12 + sin(u * 8.0) * 4, -16 - u * 50), 3.0 + u * 4, Color(0.6, 0.6, 0.65, 0.18 * (1 - u)))

## for "The Black Mirrors": a mirror on a stand that shows a darker room than this one
func _black_mirror(col: Color) -> void:
	draw_line(Vector2(-14, 0), Vector2(0, -20), INK, 3.0)
	draw_line(Vector2(14, 0), Vector2(0, -20), INK, 3.0)
	var c := Vector2(0, -62)
	draw_set_transform(Vector2(ws.x_of(BY_BOOK[2][0][0]), BY_BOOK[2][0][1]) + c, 0.0, Vector2(float(ws.dir) * 0.7, 1.0))
	draw_circle(Vector2.ZERO, 40.0, Color(0.02, 0.02, 0.04))
	draw_arc(Vector2.ZERO, 40.0, 0, TAU, 32, col.darkened(0.2), 3.0, true)
	draw_arc(Vector2.ZERO, 30.0, -2.2, -1.2, 10, Color(1, 1, 1, 0.25), 2.0, true)
	var s := sin(_t * 0.5) * 6.0
	draw_circle(Vector2(s, -6), 6.0, Color(col, 0.25))      # a figure in it that isn't quite his

func _shards(col: Color) -> void:
	for k in 5:
		var p := Vector2(-20 + k * 10, -2)
		var tw := 0.5 + 0.5 * sin(_t * 2.0 + k * 1.3)
		Painted.cut(self, PackedVector2Array([p, p + Vector2(6, -1), p + Vector2(2, -5 - k % 3)]), Color(0.7, 0.75, 0.85, 0.3 + 0.4 * tw))

func _wax_pool(col: Color) -> void:
	draw_set_transform(Vector2(ws.x_of(BETWEEN[0][0]), -1), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 22.0, PAPER.darkened(0.3))
	draw_circle(Vector2(6, 0), 12.0, PAPER.darkened(0.2))

func _curtain(col: Color) -> void:
	for k in 4:
		var x := -24.0 + k * 16.0
		var sway := sin(_t * 0.7 + k) * 3.0
		Painted.cut(self, PackedVector2Array([Vector2(x, -240), Vector2(x + 16, -240), Vector2(x + 18 + sway, 0), Vector2(x - 2 + sway, 0)]), Color(0.06, 0.05, 0.08).lightened(0.03 * (k % 2)))
	Painted.slab(self, Rect2(-30, -246, 66, 6), BRASS.darkened(0.4))

func _snuffer(col: Color) -> void:
	# standing in its iron cup, not leaning on air
	Painted.slab(self, Rect2(-7, -10, 14, 10), Color(0.14, 0.14, 0.16))
	Painted.slab(self, Rect2(-9, -12, 18, 3), Color(0.2, 0.2, 0.22))
	draw_line(Vector2(0, -10), Vector2(3, -52), BRASS.darkened(0.3), 2.0)
	Painted.cut(self, PackedVector2Array([Vector2(3, -52), Vector2(-5, -58), Vector2(9, -60)]), BRASS.darkened(0.2))

# ---------------- Memory ----------------

## for "The Lost Names": tags on hooks, every one of them blank
func _name_tags(col: Color) -> void:
	Painted.slab(self, Rect2(-30, -150, 60, 4), WOOD)
	for k in 5:
		var x := -24.0 + k * 12.0
		var sw := sin(_t * 1.1 + k) * 0.12
		var end := Vector2(x, -146) + Vector2(sin(sw), cos(sw)) * (20 + (k % 2) * 8)
		draw_line(Vector2(x, -146), end, INK, 1.0)
		Painted.slab(self, Rect2(end + Vector2(-5, 0), Vector2(10, 14)), PAPER.darkened(0.15))

func _drawers(col: Color) -> void:
	Painted.slab(self, Rect2(-28, -70, 56, 70), WOOD)
	Textures.paint(self, Rect2(-28, -70, 56, 70), Textures.wood(), 0.5)
	for r in 4:
		for c in 3:
			var d := Rect2(-24 + c * 17, -66 + r * 16, 14, 12)
			draw_rect(d, WOOD.lightened(0.08), false, 1.0)
			draw_circle(d.get_center(), 1.4, BRASS)
	var open := 4.0 + 3.0 * sin(_t * 0.4)     # one drawer stands a little open
	Painted.slab(self, Rect2(-7, -34, 14, 12), INK)
	Painted.slab(self, Rect2(-7 + open, -34, 14, 12), WOOD.lightened(0.2))

## for "The Sleeping City": a small town of card on a table, all dark but one window
func _sleeping_town(col: Color) -> void:
	Painted.slab(self, Rect2(-40, -30, 80, 4), WOOD.lightened(0.05))
	Painted.slab(self, Rect2(-36, -26, 4, 26), WOOD)
	Painted.slab(self, Rect2(32, -26, 4, 26), WOOD)
	for k in 5:
		var x := -34.0 + k * 14.0
		var h := 14.0 + (k * 7) % 12
		Painted.slab(self, Rect2(x, -30 - h, 12, h), Color(0.2, 0.2, 0.26))
		Painted.cut(self, PackedVector2Array([Vector2(x - 1, -30 - h), Vector2(x + 13, -30 - h), Vector2(x + 6, -38 - h)]), Color(0.16, 0.16, 0.22))
	var blink := 0.5 + 0.5 * sin(_t * 0.9)
	Painted.slab(self, Rect2(-6, -40, 3, 3), Color(1.0, 0.85, 0.55, 0.3 + 0.6 * blink))

func _moth_lamp(col: Color) -> void:
	_candle(Vector2.ZERO, 26.0, col)
	for k in 3:
		var a := _t * (2.0 + k) + k * 2.0
		var p := Vector2(0, -40) + Vector2(cos(a) * 14, sin(a * 1.3) * 8)
		draw_line(p + Vector2(-2, -1), p + Vector2(2, 1), Color(0.9, 0.88, 0.8, 0.7), 1.5)

## for "The Last Letter": a desk with a letter half written and the seal waiting
func _letter_desk(col: Color) -> void:
	Painted.slab(self, Rect2(-34, -34, 68, 5), WOOD.lightened(0.08))
	Painted.slab(self, Rect2(-30, -29, 4, 29), WOOD)
	Painted.slab(self, Rect2(26, -29, 4, 29), WOOD)
	Painted.cut(self, PackedVector2Array([Vector2(-18, -35), Vector2(12, -37), Vector2(14, -35), Vector2(-16, -33)]), PAPER)
	for k in 2:
		draw_line(Vector2(-14, -36 + k), Vector2(2 - k * 6, -36.5 + k), Color(INK, 0.5), 0.8)
	var q := Vector2(6 + sin(_t * 1.5) * 2, -38)
	draw_line(q, q + Vector2(12, -18), PAPER.darkened(0.1), 2.0)
	draw_circle(Vector2(22, -37), 3.0, Color(0.6, 0.15, 0.12))

func _letter_slot(col: Color) -> void:
	Painted.slab(self, Rect2(-14, -90, 28, 40), WOOD.darkened(0.1))
	Painted.slab(self, Rect2(-9, -76, 18, 3), INK)
	var out := 4.0 + 2.0 * sin(_t * 0.6)
	Painted.slab(self, Rect2(-7, -78 - out, 14, out + 1), PAPER)

func _letter_piles(col: Color) -> void:
	for k in 5:
		Painted.slab(self, Rect2(-14 + (k % 2) * 3, -4 - k * 4, 26, 4), PAPER.darkened(0.12 + 0.04 * (k % 3)))
	draw_line(Vector2(0, -24), Vector2(0, 0), Color(0.5, 0.2, 0.15), 1.0)

func _trunk(col: Color) -> void:
	Painted.slab(self, Rect2(-30, -30, 60, 30), WOOD)
	Textures.paint(self, Rect2(-30, -30, 60, 30), Textures.wood(), 0.5)
	Painted.slab(self, Rect2(-30, -34, 60, 6), WOOD.lightened(0.1))
	for x in [-20.0, 20.0]:
		Painted.slab(self, Rect2(x - 2, -34, 4, 34), BRASS.darkened(0.45))
	Painted.slab(self, Rect2(-4, -26, 8, 8), BRASS.darkened(0.2))

func _inkpot(col: Color) -> void:
	Painted.slab(self, Rect2(-7, -12, 14, 12), Color(0.08, 0.08, 0.12))
	Painted.slab(self, Rect2(-4, -15, 8, 3), Color(0.12, 0.12, 0.16))
	draw_line(Vector2(0, -14), Vector2(12, -40), PAPER, 1.5)

# ---------------- Matter ----------------

## for "The Glass Kingdom": a cluster of crystals splitting the light
func _crystals(col: Color) -> void:
	for k in 5:
		var x := -18.0 + k * 9.0
		var h := 18.0 + (k * 13) % 26
		var tw := 0.5 + 0.5 * sin(_t * 1.3 + k)
		Painted.cut(self, PackedVector2Array([Vector2(x - 5, 0), Vector2(x + 5, 0), Vector2(x + 2, -h), Vector2(x - 1, -h - 6)]), Color(GLASS, 0.35 + 0.2 * tw))
		draw_line(Vector2(x, -2), Vector2(x - 0.5, -h - 4), Color(1, 1, 1, 0.5 * tw), 1.0)
	SoftGlow.paint(self, Vector2(0, -20), 50.0, Color(GLASS, 0.12))

func _glass_crown(col: Color) -> void:
	Painted.slab(self, Rect2(-12, -12, 24, 12), Color(0.35, 0.12, 0.12))
	var pts := PackedVector2Array([Vector2(-10, -12), Vector2(-10, -24), Vector2(-5, -18), Vector2(0, -28), Vector2(5, -18), Vector2(10, -24), Vector2(10, -12)])
	Painted.cut(self, pts, Color(GLASS, 0.45))
	draw_polyline(pts, Color(1, 1, 1, 0.6), 1.0, true)

## for "The Mechanical City": a working model of a town, its gears turning and a tram going round
func _tiny_city(col: Color) -> void:
	Painted.slab(self, Rect2(-44, -34, 88, 5), WOOD.lightened(0.05))
	for k in 4:
		var x := -40.0 + k * 22.0
		Painted.slab(self, Rect2(x, -34 - 18 - (k % 2) * 8, 16, 18 + (k % 2) * 8), BRASS.darkened(0.5))
	for k in 2:
		var c := Vector2(-20 + k * 40, -62)
		for s in 8:
			draw_line(c, c + Vector2.from_angle(s * TAU / 8 + _t * (1.0 if k == 0 else -1.0)) * 7.0, BRASS.darkened(0.15), 2.0)
	var u := fposmod(_t * 0.25, 1.0)
	Painted.slab(self, Rect2(-40 + 74 * u, -40, 8, 5), col)
	Painted.slab(self, Rect2(-36, -29, 4, 29), WOOD)
	Painted.slab(self, Rect2(32, -29, 4, 29), WOOD)

func _gauge(col: Color) -> void:
	Painted.slab(self, Rect2(-3, -160, 6, 160), BRASS.darkened(0.45))
	Painted.slab(self, Rect2(-30, -140, 30, 6), BRASS.darkened(0.45))
	draw_circle(Vector2(0, -100), 11.0, INK)
	draw_arc(Vector2(0, -100), 11.0, 0, TAU, 16, BRASS, 2.0, true)
	var a := -2.4 + 1.4 * (0.5 + 0.5 * sin(_t * 0.8))
	draw_line(Vector2(0, -100), Vector2(0, -100) + Vector2.from_angle(a) * 9.0, Color(0.9, 0.3, 0.2), 1.5)
	var u := fposmod(_t * 0.5, 1.0)
	draw_circle(Vector2(-30 + 4 * u, -146 - 20 * u), 4.0 + 6 * u, Color(0.8, 0.8, 0.8, 0.2 * (1 - u)))

## for "The Inverted Sea": a tank whose water sits at the top, bubbles sinking through it
func _upside_sea(col: Color) -> void:
	var r := Rect2(-26, -80, 52, 78)
	Painted.slab(self, r, Color(GLASS, 0.1))
	Painted.slab(self, Rect2(r.position, Vector2(r.size.x, 46)), Color(0.3, 0.5, 0.7, 0.45))
	draw_line(Vector2(-26, -34 + sin(_t * 2.0) * 1.5), Vector2(26, -34 - sin(_t * 2.0) * 1.5), Color(0.7, 0.85, 1, 0.6), 1.5)
	for k in 4:
		var u := fposmod(_t * 0.4 + k * 0.25, 1.0)
		draw_circle(Vector2(-16 + k * 10, -76 + 40 * u), 2.0, Color(1, 1, 1, 0.5))
	var fx := sin(_t * 0.7) * 14.0
	Painted.cut(self, PackedVector2Array([Vector2(fx - 6, -58), Vector2(fx + 4, -62), Vector2(fx + 4, -54)]), col)    # a fish, belly up
	draw_rect(r, Color(GLASS, 0.5), false, 1.5)

func _ship_bottle(col: Color) -> void:
	draw_set_transform(Vector2(ws.x_of(BY_BOOK[2][1][0]), BY_BOOK[2][1][1] - 8), 0.0, Vector2(float(ws.dir), -1.0))   # on its head, as its world is
	Painted.slab(self, Rect2(-20, -8, 40, 16), Color(GLASS, 0.2))
	Painted.slab(self, Rect2(20, -4, 8, 8), Color(GLASS, 0.2))
	Painted.cut(self, PackedVector2Array([Vector2(-12, 4), Vector2(12, 4), Vector2(8, 7), Vector2(-8, 7)]), WOOD.lightened(0.2))
	Painted.cut(self, PackedVector2Array([Vector2(0, 4), Vector2(0, -6), Vector2(8, 2)]), PAPER)

func _springs(col: Color) -> void:
	Painted.slab(self, Rect2(-20, -18, 40, 18), WOOD)
	for k in 3:
		var x := -12.0 + k * 12.0
		var pts := PackedVector2Array()
		for i in 9:
			pts.append(Vector2(x + (3 if i % 2 else -3), -18 - i * 2.5 - sin(_t * 3 + k) * 1.0))
		draw_polyline(pts, BRASS.darkened(0.1), 1.2, true)

func _scales(col: Color) -> void:
	Painted.slab(self, Rect2(-2, -60, 4, 60), BRASS.darkened(0.3))
	Painted.slab(self, Rect2(-12, -4, 24, 4), BRASS.darkened(0.4))
	var tilt := sin(_t * 0.6) * 0.12
	var l := Vector2(-24, 0).rotated(tilt) + Vector2(0, -60)
	var rr := Vector2(24, 0).rotated(tilt) + Vector2(0, -60)
	draw_line(l, rr, BRASS, 2.0)
	for e in [l, rr]:
		draw_line(e, e + Vector2(0, 16), BRASS.darkened(0.3), 1.0)
		draw_arc(e + Vector2(0, 16), 8.0, 0, PI, 8, BRASS, 2.0, true)

func _anvil(col: Color) -> void:
	Painted.slab(self, Rect2(-8, -22, 16, 22), INK)
	Painted.cut(self, PackedVector2Array([Vector2(-22, -34), Vector2(18, -34), Vector2(26, -28), Vector2(14, -22), Vector2(-14, -22)]), Color(0.14, 0.14, 0.16))
	draw_line(Vector2(-20, -34), Vector2(16, -34), Color(1, 1, 1, 0.2), 1.0)
	draw_line(Vector2(-6, -36), Vector2(-24, -52), WOOD.lightened(0.2), 2.5)
	Painted.slab(self, Rect2(-30, -58, 10, 8), Color(0.14, 0.14, 0.16))

# ---------------- Dreams ----------------

## for "The Last Garden": pots of flowers that glow, petals drifting off them
func _garden(col: Color) -> void:
	for k in 3:
		var x := -20.0 + k * 20.0
		Painted.cut(self, PackedVector2Array([Vector2(x - 8, -14), Vector2(x + 8, -14), Vector2(x + 6, 0), Vector2(x - 6, 0)]), Color(0.4, 0.22, 0.16))
		var h := 26.0 + k * 6.0
		draw_line(Vector2(x, -14), Vector2(x + sin(_t + k) * 2, -14 - h), Color(0.3, 0.5, 0.3), 1.5)
		var g := 0.5 + 0.5 * sin(_t * 1.2 + k)
		SoftGlow.paint(self, Vector2(x, -14 - h), 22.0, Color(col, 0.2 * g))
		for p in 5:
			draw_circle(Vector2(x, -14 - h) + Vector2.from_angle(p * TAU / 5 + _t * 0.3) * 4.0, 2.4, col.lightened(0.3))
	var u := fposmod(_t * 0.2, 1.0)
	draw_circle(Vector2(-20 + 50 * u, -50 - 60 * u + sin(u * 9) * 6), 2.0, Color(col.lightened(0.3), 1 - u))

func _watering_can(col: Color) -> void:
	Painted.slab(self, Rect2(-12, -18, 22, 18), Color(0.35, 0.42, 0.45))
	draw_line(Vector2(10, -12), Vector2(24, -24), Color(0.35, 0.42, 0.45), 3.0)
	draw_arc(Vector2(-1, -18), 8.0, PI, TAU, 8, Color(0.35, 0.42, 0.45), 2.0)

## for "The Child Who Forgets to Sleep": a little bed, its night-light on, stars turning over it
func _cradle(col: Color) -> void:
	Painted.slab(self, Rect2(-34, -20, 68, 14), WOOD.lightened(0.1))
	Painted.slab(self, Rect2(-34, -40, 5, 40), WOOD)
	Painted.slab(self, Rect2(29, -32, 5, 32), WOOD)
	Painted.slab(self, Rect2(-28, -26, 22, 8), PAPER)
	Painted.slab(self, Rect2(-6, -24, 34, 6), col.darkened(0.3))
	SoftGlow.paint(self, Vector2(24, -50), 50.0, Color(1.0, 0.85, 0.55, 0.2))
	draw_circle(Vector2(24, -46), 4.0, Color(1.0, 0.85, 0.55))
	draw_line(Vector2(0, -120), Vector2(0, -92), INK, 1.0)
	for k in 4:
		var a := _t * 0.5 + k * TAU / 4
		var p := Vector2(cos(a) * 16, -88 + sin(a) * 3)
		draw_line(Vector2(0, -92), p, Color(INK, 0.6), 0.8)
		_star(p + Vector2(0, 6), 4.0, col.lightened(0.3))

func _star(c: Vector2, r: float, colour: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		pts.append(c + Vector2.from_angle(-PI * 0.5 + k * PI / 5) * (r if k % 2 == 0 else r * 0.45))
	Painted.cut(self, pts, colour)

func _picture_books(col: Color) -> void:
	for k in 3:
		Painted.slab(self, Rect2(-14 + k * 2, -6 - k * 6, 26 - k * 2, 6), [col.darkened(0.3), Color(0.5, 0.3, 0.3), Color(0.3, 0.4, 0.5)][k])
	draw_circle(Vector2(18, -6), 5.0, PAPER.darkened(0.2))   # a soft ball

## for "The Seven Doors": seven small door frames, and light behind the one left ajar
func _seven_doors(col: Color) -> void:
	for k in 7:
		var x := -42.0 + k * 12.0
		var r := Rect2(x, -30, 10, 30)
		Painted.slab(self, r, Color(0.1, 0.08, 0.1))
		draw_rect(r, col.darkened(0.3), false, 1.2)
		if k == 4:
			var g := 0.6 + 0.4 * sin(_t * 1.5)
			Painted.slab(self, Rect2(x + 1, -29, 3, 29), Color(1.0, 0.9, 0.7, 0.8 * g))
			SoftGlow.paint(self, Vector2(x + 3, -14), 26.0, Color(col, 0.25 * g))

func _seven_keys(col: Color) -> void:
	draw_line(Vector2(0, -100), Vector2(0, -88), INK, 1.5)
	draw_arc(Vector2(0, -82), 6.0, 0, TAU, 12, BRASS, 1.5, true)
	for k in 7:
		var a := -0.6 + k * 0.2 + sin(_t + k) * 0.03
		var tip := Vector2(0, -82) + Vector2(sin(a), cos(a)) * 18.0
		draw_line(Vector2(0, -82) + Vector2(sin(a), cos(a)) * 6.0, tip, BRASS.darkened(0.15), 1.5)

func _feathers(col: Color) -> void:
	for k in 3:
		var u := fposmod(_t * 0.12 + k / 3.0, 1.0)
		var p := Vector2(sin(u * 8 + k) * 20, -200 * (1 - u))
		draw_line(p, p + Vector2(8, -4).rotated(sin(u * 10) * 0.6), Color(PAPER, 0.8 * sin(u * PI)), 2.0)

func _paper_moon(col: Color) -> void:
	var c := Vector2(0, -260 + sin(_t * 0.6) * 6)
	draw_line(Vector2(0, -400), c + Vector2(0, -14), Color(INK, 0.6), 1.0)
	draw_circle(c, 14.0, PAPER.darkened(0.05))
	draw_circle(c + Vector2(6, -3), 12.0, Color(0.1, 0.09, 0.14))

# ---------------- Deleted ----------------

## by "The Unknown Author": a desk with its chair pushed back, nobody at it
func _empty_chair(col: Color) -> void:
	Painted.slab(self, Rect2(4, -34, 44, 5), WOOD.lightened(0.06))
	Painted.slab(self, Rect2(8, -29, 4, 29), WOOD)
	Painted.slab(self, Rect2(40, -29, 4, 29), WOOD)
	Painted.slab(self, Rect2(-30, -20, 22, 4), WOOD)
	Painted.slab(self, Rect2(-30, -50, 4, 50), WOOD)
	Painted.slab(self, Rect2(-12, -16, 4, 16), WOOD)
	Painted.slab(self, Rect2(20, -40, 8, 6), Color(0.08, 0.08, 0.1))
	draw_line(Vector2(24, -40), Vector2(30, -58), PAPER, 1.2)

func _crumples(col: Color) -> void:
	for k in 4:
		var c := Vector2(-18 + k * 12, -5 - (k % 2) * 2)
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(c + Vector2.from_angle(i * TAU / 7 + k) * (5.0 + (i % 2) * 1.5))
		Painted.cut(self, pts, PAPER.darkened(0.1 + 0.05 * (k % 2)))

## for "The White Page": a page on an easel where the white keeps spreading and drawing back
func _white_page(col: Color) -> void:
	draw_line(Vector2(-14, 0), Vector2(0, -80), WOOD, 2.5)
	draw_line(Vector2(14, 0), Vector2(0, -80), WOOD, 2.5)
	Painted.slab(self, Rect2(-20, -72, 40, 50), PAPER.darkened(0.25))
	for k in 5:
		draw_line(Vector2(-16, -66 + k * 9), Vector2(16, -66 + k * 9), Color(INK, 0.4), 1.0)
	var r := 10.0 + 12.0 * (0.5 + 0.5 * sin(_t * 0.5))
	draw_circle(Vector2(2, -48), r, Color(0.97, 0.96, 0.93, 0.9))

## something half rubbed out: only its pencil lines are left
func _sketch_shelf(col: Color) -> void:
	var c := Color(PAPER, 0.25)
	draw_rect(Rect2(-24, -110, 48, 110), c, false, 1.2)
	for k in 3:
		draw_line(Vector2(-24, -80 + k * 30), Vector2(24, -80 + k * 30), c, 1.0)

func _sketch_chair(col: Color) -> void:
	var c := Color(PAPER, 0.25)
	draw_polyline(PackedVector2Array([Vector2(-10, -50), Vector2(-10, 0), Vector2(-10, -22), Vector2(12, -22), Vector2(12, 0)]), c, 1.2)

## for "The Ink Seed": a drop of ink under a glass dome, with fine roots of ink reaching out of it
func _ink_seed(col: Color) -> void:
	Painted.slab(self, Rect2(-18, -6, 36, 6), WOOD)
	draw_arc(Vector2(0, -6), 18.0, PI, TAU, 18, Color(GLASS, 0.5), 1.5, true)
	var pulse := 1.0 + 0.1 * sin(_t * 2.0)
	draw_circle(Vector2(0, -14), 5.0 * pulse, Color(0.03, 0.03, 0.05))
	SoftGlow.paint(self, Vector2(0, -14), 30.0, Color(col, 0.18))
	for k in 4:
		var a := -PI * 0.5 + (k - 1.5) * 0.6 + sin(_t * 0.7 + k) * 0.1
		var pts := PackedVector2Array([Vector2(0, -14)])
		for i in 4:
			pts.append(Vector2(0, -14) + Vector2.from_angle(a + i * 0.25 * sin(k + 1)) * (3 + i * 3))
		draw_polyline(pts, Color(0.03, 0.03, 0.05), 1.0, true)

func _ink_sprout(col: Color) -> void:
	Painted.cut(self, PackedVector2Array([Vector2(-10, -14), Vector2(10, -14), Vector2(7, 0), Vector2(-7, 0)]), Color(0.3, 0.22, 0.18))
	var h := 24.0 + 2.0 * sin(_t)
	draw_line(Vector2(0, -14), Vector2(2, -14 - h), Color(0.03, 0.03, 0.05), 2.0)
	draw_circle(Vector2(2, -14 - h), 3.0, Color(0.03, 0.03, 0.05))
	Painted.cut(self, PackedVector2Array([Vector2(1, -24), Vector2(10, -30), Vector2(3, -28)]), Color(0.03, 0.03, 0.05))

func _ink_spill(col: Color) -> void:
	draw_set_transform(Vector2(ws.x_of(BETWEEN[0][0]), -1), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 26.0, Color(0.03, 0.03, 0.05))
	draw_circle(Vector2(20, 4), 10.0, Color(0.03, 0.03, 0.05))
	draw_arc(Vector2(-6, -6), 14.0, -2.0, -1.0, 8, Color(col, 0.4), 2.0)

func _crossed_words(col: Color) -> void:
	for k in 2:
		var y := -120.0 - k * 30.0 + sin(_t * 0.5 + k) * 6.0
		var w := 40.0 - k * 10.0
		draw_line(Vector2(-w * 0.5, y), Vector2(w * 0.5, y), Color(PAPER, 0.35), 3.0)
		draw_line(Vector2(-w * 0.5 - 2, y + 3), Vector2(w * 0.5 + 2, y - 3), Color(0.03, 0.03, 0.05, 0.6), 2.0)
