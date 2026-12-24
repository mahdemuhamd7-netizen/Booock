class_name WingMotif
extends Node2D
## The moving sign of a wing on its upper wall, in the wing's colour: clocks for Time, swaying
## shadows and candles for Shadows, drifting letters for Memory, gears for Matter, moons and stars for
## Dreams, and spreading pale blots for the Deleted wing. Only redrawn while the wing is on screen.

var wing_section: WingSection
var _t := 0.0
var _font: Font
const LETTERS := ["ا", "ب", "ج", "د", "ه", "و", "ز", "ح", "ط", "ي", "ك", "ل", "م", "ن", "س", "ع"]

func _ready() -> void:
	_font = load("res://resources/fonts/Amiri-Regular.ttf")

func _on_screen() -> bool:
	var ws := wing_section
	var r := ws.span(0.0, WingSection.LENGTH, -ws.height, ws.height)
	var xf := get_global_transform_with_canvas()
	var screen := Rect2(xf * r.position, Vector2.ZERO).expand(xf * r.end)
	return screen.intersects(get_viewport_rect())

func _process(delta: float) -> void:
	_t += delta
	if _on_screen():
		queue_redraw()

## Points along the band above the cases: [x, y] in local space.
func _spots(step: float, from := 260.0) -> Array:
	var ws := wing_section
	var out := []
	var lx := from
	var band_top := -ws.height + 40.0
	var band_bottom := -WingSection.CASE_H - 30.0
	var i := 0
	while lx < WingSection.LENGTH - 300.0:
		var y := lerpf(band_top, band_bottom, 0.5 + 0.35 * sin(i * 1.9))
		out.append(Vector2(ws.x_of(lx), y))
		lx += step
		i += 1
	return out

func _draw() -> void:
	if wing_section == null:
		return
	var col := wing_section.wing.colour
	_lamps(col)
	match wing_section.wing.id:
		1: _clocks(col)
		2: _shadows(col)
		3: _letters(col)
		4: _gears(col)
		5: _dreams(col)
		6: _blots(col)

func _clocks(col: Color) -> void:
	var i := 0
	for p: Vector2 in _spots(430.0):
		var r := 44.0 + (i % 3) * 10.0
		draw_circle(p, r + 6.0, Color(0.1, 0.08, 0.06))
		draw_circle(p, r, col.darkened(0.7))
		draw_arc(p, r, 0, TAU, 40, col.darkened(0.2), 3.0)
		for k in 12:
			var a := k * TAU / 12.0
			draw_line(p + Vector2(cos(a), sin(a)) * (r - 8.0), p + Vector2(cos(a), sin(a)) * (r - 2.0), col.darkened(0.25), 2.0)
		# each clock keeps its own speed; some barely move
		var speed: float = [0.05, 0.6, 0.0, 0.25][i % 4]
		var a1 := _t * speed + i
		var a2 := _t * speed * 12.0 + i * 2.0
		draw_line(p, p + Vector2(cos(a1 - PI * 0.5), sin(a1 - PI * 0.5)) * r * 0.5, col, 3.0)
		draw_line(p, p + Vector2(cos(a2 - PI * 0.5), sin(a2 - PI * 0.5)) * r * 0.8, col.lightened(0.2), 2.0)
		draw_circle(p, 3.0, col)
		i += 1

func _shadows(col: Color) -> void:
	var i := 0
	for p: Vector2 in _spots(300.0, 200.0):
		var sway := sin(_t * 0.7 + i * 1.3) * 18.0
		var h := 150.0 + (i % 3) * 30.0
		var shade := PackedVector2Array([p + Vector2(-16, h * 0.5), p + Vector2(-10 + sway * 0.5, -h * 0.2), p + Vector2(sway, -h * 0.5), p + Vector2(10 + sway * 0.5, -h * 0.2), p + Vector2(16, h * 0.5)])
		draw_colored_polygon(shade, Color(0.02, 0.015, 0.03, 0.7))
		var flame := p + Vector2(46, h * 0.5 - 20.0)
		var f := 1.0 + 0.2 * sin(_t * 11.0 + i * 3.0)
		draw_rect(Rect2(flame + Vector2(-3, 0), Vector2(6, 18)), Color(0.75, 0.72, 0.68))
		draw_circle(flame + Vector2(0, -5), 4.0 * f, col.lightened(0.3))
		draw_circle(flame + Vector2(0, -5), 14.0 * f, col * Color(1, 1, 1, 0.12))
		i += 1

func _letters(col: Color) -> void:
	var i := 0
	for p: Vector2 in _spots(160.0, 220.0):
		var life := fmod(_t * 0.18 + i * 0.37, 1.0)
		var a := sin(life * PI) * 0.6
		var q := p + Vector2(sin(_t * 0.5 + i) * 12.0, -life * 60.0)
		draw_string(_font, q, LETTERS[i % LETTERS.size()], HORIZONTAL_ALIGNMENT_CENTER, -1, 30 + (i % 3) * 8, col * Color(1, 1, 1, a))
		i += 1

func _gears(col: Color) -> void:
	var i := 0
	for p: Vector2 in _spots(360.0):
		var r := 30.0 + (i % 3) * 14.0
		var teeth := 8 + (i % 3) * 2
		var turn := _t * (0.5 if i % 2 == 0 else -0.7) * 40.0 / r
		var poly := PackedVector2Array()
		for k in teeth * 2:
			var a := turn + k * PI / teeth
			var rr := r if k % 2 == 0 else r * 0.8
			poly.append(p + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(poly, col.darkened(0.6))
		draw_polyline(poly + PackedVector2Array([poly[0]]), col.darkened(0.2), 2.0)
		draw_circle(p, r * 0.3, Color(0.06, 0.08, 0.08))
		# a glass shard catching the light
		var g := p + Vector2(r + 40.0, 20.0)
		var glint := 0.3 + 0.7 * maxf(0.0, sin(_t * 1.3 + i * 2.1))
		draw_colored_polygon(PackedVector2Array([g + Vector2(0, -26), g + Vector2(10, 4), g + Vector2(-8, 12)]), col * Color(1, 1, 1, 0.25 + 0.35 * glint))
		i += 1

func _dreams(col: Color) -> void:
	var i := 0
	for p: Vector2 in _spots(380.0):
		var bob := sin(_t * 0.9 + i) * 10.0
		var m := p + Vector2(0, bob)
		draw_line(Vector2(m.x, -wing_section.height + 26.0), m - Vector2(0, 34), col.darkened(0.5), 1.5)
		draw_circle(m, 30.0, col.darkened(0.15))
		draw_circle(m + Vector2(12, -6), 26.0, col.darkened(0.9).lerp(Color(0.04, 0.035, 0.03), 0.5))
		for k in 4:
			var s := p + Vector2(-120.0 + k * 70.0, 60.0 + sin(k * 2.3 + i) * 40.0)
			var tw := 0.4 + 0.6 * absf(sin(_t * 1.5 + k + i))
			draw_line(s - Vector2(5, 0), s + Vector2(5, 0), col * Color(1, 1, 1, tw), 1.5)
			draw_line(s - Vector2(0, 5), s + Vector2(0, 5), col * Color(1, 1, 1, tw), 1.5)
		i += 1

func _blots(col: Color) -> void:
	var i := 0
	for p: Vector2 in _spots(240.0, 180.0):
		var s := 1.0 + 0.12 * sin(_t * 0.6 + i)
		for k in 7:
			var off := Vector2(cos(k * 1.7 + i) * 26.0, sin(k * 2.3 + i) * 18.0) * s
			draw_circle(p + off, (30.0 - k * 3.0) * s, col * Color(1, 1, 1, 0.16))
		# a line of writing half eaten away
		draw_line(p + Vector2(-70, 50), p + Vector2(-10, 50), Color(0.3, 0.28, 0.26), 2.0)
		draw_line(p + Vector2(-70, 60), p + Vector2(-40, 60), Color(0.3, 0.28, 0.26), 2.0)
		i += 1

## Hanging lanterns down the wing, flickering in a warm light tinted by the wing's colour.
func _lamps(col: Color) -> void:
	var ws := wing_section
	var warm := Color(1.0, 0.78, 0.5).lerp(col, 0.45)
	var i := 0
	for lx in [300.0, 950.0, 1600.0, 2150.0]:
		var top := -ws.height + 26.0
		var p := Vector2(ws.x_of(lx), top + 110.0 + (i % 2) * 30.0)
		draw_line(Vector2(p.x, top), p - Vector2(0, 14), Color(0.08, 0.07, 0.06), 2.0)
		var f := 1.0 + 0.08 * sin(_t * 9.0 + i * 2.7) + 0.05 * sin(_t * 23.0 + i)
		for k in 3:
			draw_circle(p, (34.0 + k * 42.0) * f, warm * Color(1, 1, 1, 0.07 - k * 0.018))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -14), p + Vector2(9, -14), p + Vector2(12, 12), p + Vector2(-12, 12)]), Color(0.1, 0.08, 0.06))
		draw_circle(p, 6.0 * f, warm.lightened(0.35))
		i += 1
