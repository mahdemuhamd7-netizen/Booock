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
	_font = load("res://resources/fonts/text.tres")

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
		1:
			_clocks(col)
			_pendulum(col)
		2:
			_shadows(col)
			_reflections(col)
		3:
			_letters(col)
			_memory_life(col)
		4:
			_gears(col)
			_machine(col)
		5:
			_dreams(col)
			_dream_life(col)
		6:
			_blots(col)
			_loose_pages(col)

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
		Painted.cut(self, shade, Color(0.02, 0.015, 0.03, 0.7))
		var flame := p + Vector2(46, h * 0.5 - 20.0)
		var f := 1.0 + 0.2 * sin(_t * 11.0 + i * 3.0)
		Painted.slab(self, Rect2(flame + Vector2(-3, 0), Vector2(6, 18)), Color(0.75, 0.72, 0.68))
		draw_circle(flame + Vector2(0, -5), 4.0 * f, col.lightened(0.3))
		SoftGlow.paint(self, flame + Vector2(0, -5), 34.0 * f, Color(col, 0.4))
		i += 1

func _letters(col: Color) -> void:
	var i := 0
	for p: Vector2 in _spots(160.0, 220.0):
		var life := fmod(_t * 0.18 + i * 0.37, 1.0)
		var a := sin(life * PI) * 0.6
		var q := p + Vector2(sin(_t * 0.5 + i) * 12.0, -life * 60.0)
		# a loose page drifting up and turning, where letters used to float (the player asked for no letters)
		var r := Vector2.from_angle(sin(_t * 0.7 + i) * 0.6) * (9.0 + (i % 3) * 3.0)
		var n := r.orthogonal() * 1.3
		Painted.cut(self, PackedVector2Array([q - r - n, q + r - n, q + r + n, q - r + n]), col * Color(1, 1, 1, a))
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
		Painted.cut(self, poly, col.darkened(0.6))
		draw_polyline(poly + PackedVector2Array([poly[0]]), col.darkened(0.2), 2.0)
		draw_circle(p, r * 0.3, Color(0.06, 0.08, 0.08))
		# a glass shard catching the light
		var g := p + Vector2(r + 40.0, 20.0)
		var glint := 0.3 + 0.7 * maxf(0.0, sin(_t * 1.3 + i * 2.1))
		Painted.cut(self, PackedVector2Array([g + Vector2(0, -26), g + Vector2(10, 4), g + Vector2(-8, 12)]), col * Color(1, 1, 1, 0.25 + 0.35 * glint))
		i += 1

func _dreams(col: Color) -> void:
	var i := 0
	for p: Vector2 in _spots(380.0):
		var bob := sin(_t * 0.9 + i) * 10.0
		var m := p + Vector2(0, bob)
		draw_line(Vector2(m.x, -wing_section.height + 26.0), m - Vector2(0, 34), col.darkened(0.5), 1.5)
		var moon := PackedVector2Array()
		for k in 17:
			moon.append(m + Vector2.from_angle(0.68 + (TAU - 1.36) * k / 16.0) * 30.0)
		for k in range(1, 12):
			moon.append(m + Vector2(12, 0) + Vector2.from_angle(TAU - 1.03 - (TAU - 2.06) * k / 12.0) * 22.0)
		draw_colored_polygon(moon, col.lightened(0.25))
		draw_polyline(moon + PackedVector2Array([moon[0]]), col.darkened(0.6), 1.5, true)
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
		# where the paper shows through the wall: one torn patch, breathing
		var torn := PackedVector2Array()
		for k in 28:
			var a := k * TAU / 28.0
			torn.append(p + Vector2(cos(a) * 46.0, sin(a) * 27.0) * s * (1.0 + 0.16 * sin(a * 3.0 + i) + 0.07 * sin(a * 8.0 + i * 2.0)))
		draw_colored_polygon(torn, Color(0.86, 0.84, 0.79, 0.5))
		torn.append(torn[0])
		draw_polyline(torn, Color(0.1, 0.09, 0.09, 0.7), 2.0, true)
		# a line of writing half eaten away
		draw_line(p + Vector2(-70, 50), p + Vector2(-10, 50), Color(0.3, 0.28, 0.26), 2.0)
		draw_line(p + Vector2(-70, 60), p + Vector2(-40, 60), Color(0.3, 0.28, 0.26), 2.0)
		i += 1

## Hanging lanterns down the wing, flickering in a warm light tinted by the wing's colour.
func _lamps(col: Color) -> void:
	var ws := wing_section
	var warm := Color(1.0, 0.78, 0.5).lerp(col, 0.45)
	var i := 0
	var spots: Array = {2: [520.0, 1880.0], 6: [1300.0]}.get(ws.wing.id, [300.0, 950.0, 1600.0, 2150.0])
	for lx in spots:
		var top := -ws.height + 26.0
		var p := Vector2(ws.x_of(lx), top + 110.0 + (i % 2) * 30.0)
		draw_line(Vector2(p.x, top), p - Vector2(0, 14), Color(0.08, 0.07, 0.06), 2.0)
		var f := 1.0 + 0.08 * sin(_t * 9.0 + i * 2.7) + 0.05 * sin(_t * 23.0 + i)
		SoftGlow.paint(self, p, 165.0 * f, Color(warm, 0.3))
		Painted.cut(self, PackedVector2Array([p + Vector2(-9, -14), p + Vector2(9, -14), p + Vector2(12, 12), p + Vector2(-12, 12)]), Color(0.1, 0.08, 0.06))
		draw_circle(p, 6.0 * f, warm.lightened(0.35))
		i += 1


# --- the moving parts of each wing's architecture (WingArchitecture draws the still parts) -------

func _p(lx: float, y: float) -> Vector2:
	return Vector2(wing_section.x_of(lx), y)

func _wanderer_local() -> Vector2:
	var w := get_tree().get_first_node_in_group("wanderer") as Node2D
	return to_local(w.global_position) if w else Vector2(INF, INF)

## Time: the great clock's pendulum swings though its hands stand still; sand runs in the hourglass.
func _pendulum(col: Color) -> void:
	var pivot := _p(WingArchitecture.SLOT_B + 100.0, -236.0)
	var a := sin(_t * 2.1) * 0.32
	var bob := pivot + Vector2(sin(a), cos(a)) * 82.0
	draw_line(pivot, bob, col.darkened(0.2), 3.0)
	draw_circle(bob, 13.0, col.darkened(0.1))
	draw_circle(bob, 6.0, col.lightened(0.2))
	var neck := _p(WingArchitecture.SLOT_C + 100.0, -190.0 - 64.0)
	for k in 5:
		var f := fmod(_t * 1.6 + k * 0.2, 1.0)
		draw_circle(neck + Vector2(0, f * 30.0), 1.6, Color(0.9, 0.72, 0.42, 0.9))

## Shadows: each black mirror holds a dark shape of the Wanderer that is a little late to follow
## him; near the low bookcase a door shows in the wall only when he comes close.
var _late := Vector2.ZERO
func _reflections(col: Color) -> void:
	var me := _wanderer_local()
	if me.x == INF:
		return
	_late = _late.lerp(me, 0.04)
	for slot in [WingArchitecture.SLOT_A, WingArchitecture.SLOT_B]:
		var c := _p(slot + 100.0, -230.0)
		var dx := (_late.x - c.x)
		if absf(dx) > 700.0:
			continue
		var p := c + Vector2(clampf(dx * 0.08, -26.0, 26.0), 70.0)
		var a := 0.55 * (1.0 - absf(dx) / 700.0)
		var tone := col.darkened(0.55) * Color(1, 1, 1, a)
		Painted.cut(self, PackedVector2Array([p + Vector2(-12, 0), p + Vector2(12, 0), p + Vector2(8, -40), p + Vector2(0, -52), p + Vector2(-8, -40)]), tone)
		draw_circle(p + Vector2(4, -40), 2.0, Color(0.8, 0.7, 1.0, a))
	var door := _p(2165.0, 0.0)
	var near := clampf(1.0 - absf(me.x - door.x) / 260.0, 0.0, 1.0) * (1.0 if absf(me.y) < 80.0 else 0.0)
	if near > 0.0:
		var frame := PackedVector2Array([door + Vector2(-38, 0), door + Vector2(-38, -150)])
		for k in 9:
			var an := PI + PI * k / 8.0
			frame.append(door + Vector2(cos(an) * 38.0, -150.0 + sin(an) * 38.0))
		frame.append(door + Vector2(38, 0))
		draw_polyline(frame, col.lightened(0.2) * Color(1, 1, 1, 0.6 * near), 3.0)

## Memory: steam over the cup no one drank, the past in the windows coming and going.
func _memory_life(col: Color) -> void:
	var cup := _p(660.0 + 78.0, -60.0)
	for k in 3:
		var pts := PackedVector2Array()
		for j in 8:
			var f := j / 7.0
			pts.append(cup + Vector2((k - 1) * 4.0 + sin(_t * 2.0 + f * 5.0 + k) * 4.0, -f * 34.0))
		draw_polyline(pts, PALE_STEAM * Color(1, 1, 1, 0.35), 1.5)
	for slot in [WingArchitecture.SLOT_A, WingArchitecture.SLOT_C]:
		var c := _p(slot + 100.0, -250.0)
		var fade := 0.5 + 0.5 * sin(_t * 0.4 + slot)
		Painted.slab(self, Rect2(c - Vector2(78, 110), Vector2(156, 220)), Color(0.75, 0.8, 0.88, 0.12 * fade))
const PALE_STEAM := Color(0.9, 0.92, 0.95)

## Matter: liquid running through the glass pipes, the machine's pistons pumping.
func _machine(col: Color) -> void:
	var ws := wing_section
	for i in 2:
		var py := -ws.height + 50.0 + i * 22.0
		var tint := WingArchitecture.AMBER if i == 0 else WingArchitecture.GLASS
		for k in 6:
			var lx := fposmod(_t * (120.0 if i == 0 else -90.0) + k * 430.0, WingSection.LENGTH - 60.0) + 30.0
			draw_circle(_p(lx, py), 5.0, tint * Color(1, 1, 1, 0.75))
			draw_circle(_p(lx, py), 12.0, tint * Color(1, 1, 1, 0.12))
	var m := _p(WingArchitecture.SLOT_B + 100.0, -300.0)
	for k in 2:
		var off := sin(_t * 3.0 + k * PI) * 18.0
		var x := -36.0 + k * 72.0
		Painted.slab(self, Rect2(m + Vector2(x - 6, -150 + off), Vector2(12, 70)), WingArchitecture.COPPER.lightened(0.1))
		Painted.slab(self, Rect2(m + Vector2(x - 12, -86 + off), Vector2(24, 8)), WingArchitecture.COPPER.darkened(0.2))

## Dreams: a door hanging in the air, small islands drifting, plants and leaves glowing softly.
func _dream_life(col: Color) -> void:
	var d := _p(2020.0, -400.0 + sin(_t * 0.8) * 12.0)
	Painted.slab(self, Rect2(d + Vector2(-26, -50), Vector2(52, 100)), Color(0.3, 0.2, 0.36))
	Painted.slab(self, Rect2(d + Vector2(-20, -44), Vector2(40, 88)), col.darkened(0.35))
	draw_circle(d + Vector2(12, 4), 3.0, Color(1.0, 0.85, 0.6))
	for i in 3:
		var lx: float = [1100.0, 1480.0, 2350.0][i]
		var c := _p(lx, -420.0 + sin(_t * 0.7 + i * 2.0) * 10.0)
		Painted.cut(self, PackedVector2Array([c + Vector2(-40, 0), c + Vector2(40, 0), c + Vector2(14, 26), c + Vector2(-10, 30)]), Color(0.22, 0.16, 0.26))
		Painted.slab(self, Rect2(c + Vector2(-40, -4), Vector2(80, 5)), Color(0.35, 0.55, 0.45))
	for lx in [620.0, 1780.0, 2180.0]:
		var g := 0.5 + 0.5 * sin(_t * 1.4 + lx)
		var b := _p(lx, -28.0)
		SoftGlow.paint(self, b, 44.0, Color(col, 0.35 + 0.3 * g))
		draw_circle(b, 4.0, col.lightened(0.4))
	var crown := _p(WingArchitecture.SLOT_A + 100.0, -260.0)
	var gc := 0.5 + 0.5 * sin(_t * 0.9)
	SoftGlow.paint(self, crown, 230.0, Color(col, 0.2 + 0.2 * gc))

## Deleted: pages torn loose, drifting up toward the white.
func _loose_pages(col: Color) -> void:
	var ws := wing_section
	for k in 10:
		var life := fmod(_t * 0.07 + k * 0.1, 1.0)
		var lx := 200.0 + k * 230.0 + sin(_t * 0.5 + k) * 40.0
		var p := _p(lx, -20.0 - life * (ws.height - 60.0))
		var tilt := sin(_t * 1.3 + k) * 0.8
		var dd := Vector2(cos(tilt), sin(tilt)) * 9.0
		var e := Vector2(-dd.y, dd.x) * 0.7
		Painted.cut(self, PackedVector2Array([p - dd - e, p + dd - e, p + dd + e, p - dd + e]), Color(0.92, 0.91, 0.88, sin(life * PI) * 0.8))
