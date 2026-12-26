class_name WingArchitecture
extends Node2D
## What makes each of the six wings its own place (library design, the wings table): its wall, the
## big pieces of architecture set into it, the skin of its platforms and the things left on its floor.
## Still, so drawn once. `back` draws behind the wing's own drawing (wall and set pieces, in the gaps
## where the wing leaves out a bookcase); the front copy draws after it (floor things, trims).
## The moving parts of each wing are in WingMotif.

const GOLD := Color(0.95, 0.72, 0.42)
const COPPER := Color(0.62, 0.36, 0.2)
const AMBER := Color(1.0, 0.66, 0.28)
const GLASS := Color(0.45, 0.72, 0.85)
const PALE := Color(0.86, 0.85, 0.82)
const INK := Color(0.03, 0.025, 0.03)

## Where each wing leaves out a bookcase for a set piece: distances from the door of the cases skipped.
const SLOT_A := 180.0    # by the door, before the first book; full height
const SLOT_B := 760.0    # before the stair; free above the steps
const SLOT_C := 1920.0   # past the gallery; free above the low bookcase
const FREE := {1: [SLOT_B, SLOT_C], 2: [SLOT_A, SLOT_B], 3: [SLOT_A, SLOT_B, SLOT_C], 4: [SLOT_A, SLOT_B, SLOT_C], 5: [SLOT_A, SLOT_B], 6: [SLOT_B]}

var ws: WingSection
var back := false

static func skipped(id: int) -> Array:
	return FREE.get(id, [])

func _ready() -> void:
	show_behind_parent = back

func _x(lx: float) -> float:
	return ws.x_of(lx)

func _p(lx: float, y: float) -> Vector2:
	return Vector2(ws.x_of(lx), y)

func _draw() -> void:
	var id := ws.wing.id
	var col := ws.wing.colour
	if back:
		match id:
			1: _time_back(col)
			2: _shadow_back(col)
			3: _memory_back(col)
			4: _matter_back(col)
			5: _dream_back(col)
			6: _deleted_back(col)
	else:
		match id:
			1: _time_front(col)
			2: _shadow_front(col)
			3: _memory_front(col)
			4: _matter_front(col)
			5: _dream_front(col)
			6: _deleted_front(col)

func _wall(c: Color) -> void:
	Textures.rect(self, ws.span(30.0, WingSection.LENGTH, -ws.height, ws.height), c)

# --- 1. Time: bronze panels, a great stopped clock, a round door, an hourglass niche ------------

func _time_back(col: Color) -> void:
	_wall(col.darkened(0.9).lerp(Color(0.05, 0.04, 0.03), 0.5))
	var lx := 60.0
	while lx < WingSection.LENGTH:
		Textures.rect(self, ws.span(lx, lx + 110.0, -ws.height + 40.0, ws.height - 60.0), col.darkened(0.86))
		Textures.rect(self, ws.span(lx + 4.0, lx + 106.0, -ws.height + 44.0, 2.0), col.darkened(0.6))
		lx += 120.0
	# half gears sunk in the wall under the band
	for k in 9:
		var c := _p(200.0 + k * 280.0, -WingSection.CASE_H - 6.0)
		_gear(c, 34.0 + (k % 3) * 10.0, 10, col.darkened(0.72), 0.3 * k)
	# the great clock, stopped at five to midnight (the wing's hands stand still)
	var cc := _p(SLOT_B + 100.0, -360.0)
	draw_circle(cc, 132.0, Color(0.09, 0.07, 0.05))
	draw_circle(cc, 120.0, col.darkened(0.62))
	draw_arc(cc, 120.0, 0.0, TAU, 64, col.darkened(0.15), 5.0)
	draw_arc(cc, 98.0, 0.0, TAU, 64, col.darkened(0.4), 2.0)
	for k in 12:
		var a := k * TAU / 12.0
		var d := Vector2(cos(a), sin(a))
		draw_line(cc + d * 100.0, cc + d * (82.0 if k % 3 == 0 else 90.0), col.darkened(0.1), 4.0 if k % 3 == 0 else 2.0)
	draw_line(cc, cc + Vector2(cos(-PI * 0.5 - 0.15), sin(-PI * 0.5 - 0.15)) * 56.0, col.lightened(0.1), 6.0)
	draw_line(cc, cc + Vector2(cos(-PI * 0.5 - 0.52), sin(-PI * 0.5 - 0.52)) * 86.0, col.lightened(0.2), 3.0)
	draw_circle(cc, 8.0, col)
	# its long case, where the pendulum swings (WingMotif)
	Textures.rect(self, Rect2(cc + Vector2(-34, 120), Vector2(68, 100)), Color(0.08, 0.06, 0.045))
	Textures.rect(self, Rect2(cc + Vector2(-34, 120), Vector2(68, 4)), col.darkened(0.3))
	# a round door by the entrance, rimmed in bronze and studs
	var dc := _p(SLOT_A + 100.0, -150.0)
	draw_circle(dc, 118.0, col.darkened(0.55))
	draw_circle(dc, 100.0, Color(0.03, 0.025, 0.02))
	for k in 16:
		var a := k * TAU / 16.0
		draw_circle(dc + Vector2(cos(a), sin(a)) * 109.0, 4.0, col.darkened(0.15))
	Textures.rect(self, Rect2(dc + Vector2(-120, 100), Vector2(240, 50)), col.darkened(0.82))
	# the hourglass niche
	var hc := _p(SLOT_C + 100.0, -230.0)
	var arch := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		arch.append(hc + Vector2(cos(a) * 80.0, -60.0 + sin(a) * 80.0))
	arch.append(hc + Vector2(80, 150))
	arch.append(hc + Vector2(-80, 150))
	draw_colored_polygon(arch, Color(0.06, 0.045, 0.035))
	draw_polyline(arch + PackedVector2Array([arch[0]]), col.darkened(0.35), 3.0)
	_hourglass(hc + Vector2(0, 40), 1.6, col)

func _time_front(col: Color) -> void:
	for c in ws._cases:
		var lx0: float = c[0]
		_hourglass(_p(lx0 + 40.0, float(c[3]) - 10.0), 0.55, col)
	for s in WingSection.STEPS:
		Textures.rect(self, ws.span(s[0] - 2.0, s[1] + 2.0, s[2], 3.0), col.darkened(0.15))
	_sun_moon_window(col)

func _hourglass(base: Vector2, s: float, col: Color) -> void:
	var w := 22.0 * s
	var h := 40.0 * s
	Textures.rect(self, Rect2(base + Vector2(-w - 4, -h * 2 - 4), Vector2(w * 2 + 8, 5 * s)), col.darkened(0.3))
	Textures.rect(self, Rect2(base + Vector2(-w - 4, -1), Vector2(w * 2 + 8, 5 * s)), col.darkened(0.3))
	var glass := PackedVector2Array([base + Vector2(-w, -h * 2), base + Vector2(w, -h * 2), base + Vector2(3 * s, -h),
		base + Vector2(w, 0), base + Vector2(-w, 0), base + Vector2(-3 * s, -h)])
	draw_colored_polygon(glass, Color(0.7, 0.75, 0.8, 0.18))
	draw_polyline(glass + PackedVector2Array([glass[0]]), Color(0.8, 0.8, 0.8, 0.35), 1.5)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.8, 0), base + Vector2(w * 0.8, 0), base + Vector2(0, -h * 0.55)]), Color(0.85, 0.66, 0.36, 0.9))

## The round window shows a day and a night at once: one half pale sky, the other stars.
func _sun_moon_window(col: Color) -> void:
	var c := Vector2(_x(WingSection.STATIONS[2][0]), -ws.height * 0.6)
	var r := minf(130.0, ws.height * 0.22) * 0.78
	var day := PackedVector2Array([c])
	var night := PackedVector2Array([c])
	for k in 17:
		var a := -PI * 0.5 + PI * k / 16.0
		day.append(c + Vector2(cos(a), sin(a)) * r)
		night.append(c + Vector2(-cos(a), sin(a)) * r)
	draw_colored_polygon(day, Color(0.95, 0.78, 0.5, 0.35))
	draw_colored_polygon(night, Color(0.05, 0.06, 0.16, 0.6))
	draw_circle(c + Vector2(r * 0.45, -r * 0.3), r * 0.16, Color(1.0, 0.85, 0.5, 0.8))
	for k in 6:
		draw_circle(c + Vector2(-r * (0.2 + 0.12 * k), -r * 0.5 + fmod(k * 37.0, r)), 1.6, Color(0.9, 0.9, 1.0, 0.8))

# --- 2. Shadows: dark stone, tall thin columns, black mirrors, a door only seen up close ---------

func _shadow_back(col: Color) -> void:
	_wall(Color(0.025, 0.02, 0.035))
	var lx := 120.0
	while lx < WingSection.LENGTH:
		Textures.rect(self, ws.span(lx, lx + 22.0, -ws.height + 26.0, ws.height - 26.0), Color(0.08, 0.07, 0.09))
		Textures.rect(self, ws.span(lx + 18.0, lx + 22.0, -ws.height + 26.0, ws.height - 26.0), col.darkened(0.6))
		lx += 260.0
	for slot in [SLOT_A, SLOT_B]:
		_mirror(_p(slot + 100.0, -230.0), col)
	# light falls in few, hard-edged pools under the wing's two lamps
	for l in [520.0, 1880.0]:
		var top := _p(l, -ws.height + 150.0)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-14, 0), top + Vector2(14, 0), Vector2(top.x + 120, 0), Vector2(top.x - 120, 0)]),
			col.lightened(0.2) * Color(1, 1, 1, 0.06))

func _mirror(c: Vector2, col: Color) -> void:
	var frame := PackedVector2Array()
	var glass := PackedVector2Array()
	for k in 33:
		var a := k * TAU / 32.0
		frame.append(c + Vector2(cos(a) * 62.0, sin(a) * 140.0))
		glass.append(c + Vector2(cos(a) * 50.0, sin(a) * 126.0))
	draw_colored_polygon(frame, Color(0.09, 0.075, 0.1))
	draw_colored_polygon(glass, Color(0.01, 0.008, 0.015))
	draw_polyline(frame, col.darkened(0.3), 3.0)
	draw_line(c + Vector2(-26, -90), c + Vector2(-8, -110), Color(1, 1, 1, 0.12), 3.0)
	draw_line(c + Vector2(-30, -60), c + Vector2(-20, -70), Color(1, 1, 1, 0.08), 2.0)
	Textures.rect(self, Rect2(c + Vector2(-40, 140), Vector2(80, 10)), Color(0.09, 0.075, 0.1))

func _shadow_front(col: Color) -> void:
	# the floor shines a little, like black water, under the mirrors
	Textures.rect(self, ws.span(30.0, WingSection.LENGTH, -2.0, 2.0), col.darkened(0.5) * Color(1, 1, 1, 0.5))

# --- 3. Memory: pale walls, ordered drawers, windows onto the past, traces of people ------------

func _memory_back(col: Color) -> void:
	_wall(col.darkened(0.82).lerp(Color(0.05, 0.06, 0.08), 0.4))
	var y := -ws.height + 60.0
	while y < -20.0:
		Textures.rect(self, ws.span(30.0, WingSection.LENGTH, y, 1.5), col.darkened(0.7))
		y += 44.0
	for slot in [SLOT_A, SLOT_C]:
		_past_window(_p(slot + 100.0, -250.0), col, slot == SLOT_A)
	# a wall of identical drawers, every one labelled
	var r := ws.span(SLOT_B + 10.0, SLOT_B + 190.0, -330.0, 120.0)
	Textures.rect(self, r.grow(6.0), col.darkened(0.7))
	for row in 4:
		for k in 5:
			var d := Rect2(r.position + Vector2(4 + k * 35.0, 4 + row * 29.0), Vector2(31, 25))
			Textures.rect(self, d, col.darkened(0.55))
			Textures.rect(self, Rect2(d.position + Vector2(9, 4), Vector2(13, 5)), PALE * Color(1, 1, 1, 0.55))
			draw_circle(d.get_center() + Vector2(0, 5), 2.0, Color(0.75, 0.78, 0.82))

## A window that shows a room from before: a table and the people who sat at it, faded.
func _past_window(c: Vector2, col: Color, family: bool) -> void:
	var r := Rect2(c - Vector2(78, 110), Vector2(156, 220))
	Textures.rect(self, r.grow(10.0), col.darkened(0.6))
	Textures.rect(self, r, Color(0.62, 0.7, 0.78, 0.35))
	var ghost := Color(0.9, 0.93, 0.97, 0.35)
	var floor_y := r.end.y - 30.0
	Textures.rect(self, Rect2(c.x - 50, floor_y - 34, 100, 6), ghost)
	Textures.rect(self, Rect2(c.x - 44, floor_y - 28, 4, 28), ghost)
	Textures.rect(self, Rect2(c.x + 40, floor_y - 28, 4, 28), ghost)
	var people := [-36.0, 34.0] if family else [-30.0]
	if family:
		people.append(4.0)
	for i in people.size():
		var px: float = people[i]
		var h := 58.0 if i < 2 else 34.0
		draw_circle(Vector2(c.x + px, floor_y - h - 8.0), 8.0 if i < 2 else 6.0, ghost)
		draw_colored_polygon(PackedVector2Array([Vector2(c.x + px - 11, floor_y), Vector2(c.x + px + 11, floor_y), Vector2(c.x + px + 6, floor_y - h), Vector2(c.x + px - 6, floor_y - h)]), ghost)
	draw_line(Vector2(c.x, r.position.y), Vector2(c.x, r.end.y), col.darkened(0.6), 5.0)
	draw_line(Vector2(r.position.x, c.y - 20.0), Vector2(r.end.x, c.y - 20.0), col.darkened(0.6), 5.0)

func _memory_front(col: Color) -> void:
	# someone's chair, still pulled out, and a cup that was never drunk (its steam in WingMotif)
	var base := _p(660.0, 0.0)
	var wood := Color(0.24, 0.22, 0.24)
	Textures.rect(self, Rect2(base + Vector2(-10, -34), Vector2(40, 5)), wood)
	Textures.rect(self, Rect2(base + Vector2(-10, -34), Vector2(4, 34)), wood)
	Textures.rect(self, Rect2(base + Vector2(26, -34), Vector2(4, 34)), wood)
	Textures.rect(self, Rect2(base + Vector2(-10, -80), Vector2(4, 46)), wood)
	Textures.rect(self, Rect2(base + Vector2(50, -46), Vector2(60, 5)), wood)
	Textures.rect(self, Rect2(base + Vector2(56, -41), Vector2(4, 41)), wood)
	Textures.rect(self, Rect2(base + Vector2(100, -41), Vector2(4, 41)), wood)
	Textures.rect(self, Rect2(base + Vector2(72, -56), Vector2(12, 10)), PALE)
	draw_arc(base + Vector2(87, -51), 4.0, -PI * 0.5, PI * 0.5, 8, PALE, 2.0)
	# a coat left on its hook
	var hook := _p(SLOT_B + 20.0, -170.0)
	draw_circle(hook, 4.0, Color(0.6, 0.62, 0.66))
	var coat := col.darkened(0.62)
	draw_colored_polygon(PackedVector2Array([hook + Vector2(-3, 3), hook + Vector2(3, 3), hook + Vector2(18, 14), hook + Vector2(20, 96),
		hook + Vector2(4, 100), hook + Vector2(0, 30), hook + Vector2(-4, 100), hook + Vector2(-20, 96), hook + Vector2(-18, 14)]), coat)
	draw_line(hook + Vector2(0, 14), hook + Vector2(0, 98), coat.darkened(0.4), 1.5)

# --- 4. Matter: riveted copper, glass pipes, a machine, crystals, a mechanical door -------------

func _matter_back(col: Color) -> void:
	_wall(Color(0.06, 0.05, 0.045))
	var lx := 40.0
	while lx < WingSection.LENGTH:
		var y := -ws.height + 30.0
		while y < -20.0:
			Textures.rect(self, ws.span(lx, lx + 116.0, y, 76.0), COPPER.darkened(0.82))
			for corner in [Vector2(6, 6), Vector2(110, 6), Vector2(6, 70), Vector2(110, 70)]:
				draw_circle(_p(lx + corner.x, y + corner.y), 2.0, COPPER.darkened(0.5))
			y += 80.0
		lx += 120.0
	# glass pipes along the ceiling, dropping into the wall here and there (their flow in WingMotif)
	for py in [-ws.height + 50.0, -ws.height + 72.0]:
		Textures.rect(self, ws.span(30.0, WingSection.LENGTH, py - 7.0, 14.0), GLASS * Color(1, 1, 1, 0.22))
		Textures.rect(self, ws.span(30.0, WingSection.LENGTH, py - 7.0, 2.0), Color(0.85, 0.95, 1.0, 0.3))
	for dx in [SLOT_A + 40.0, SLOT_B + 160.0, SLOT_C + 60.0]:
		Textures.rect(self, ws.span(dx, dx + 14.0, -ws.height + 50.0, ws.height - 60.0), GLASS * Color(1, 1, 1, 0.18))
	# the machine: a boiler with gauges and two pistons (moving in WingMotif)
	var m := _p(SLOT_B + 100.0, -300.0)
	Textures.rect(self, Rect2(m + Vector2(-80, -80), Vector2(160, 160)), COPPER.darkened(0.55))
	Textures.rect(self, Rect2(m + Vector2(-80, -80), Vector2(160, 6)), COPPER.darkened(0.2))
	for g in [Vector2(-40, -30), Vector2(30, -30)]:
		draw_circle(m + g, 20.0, Color(0.1, 0.08, 0.06))
		draw_arc(m + g, 20.0, 0.0, TAU, 24, COPPER.lightened(0.1), 3.0)
		draw_line(m + g, m + g + Vector2(12, -10), AMBER, 2.0)
	Textures.rect(self, Rect2(m + Vector2(-60, 20), Vector2(120, 40)), Color(0.08, 0.06, 0.05))
	# the mechanical door by the entrance: a wheel of spokes in a ring of teeth
	var dc := _p(SLOT_A + 100.0, -150.0)
	_gear(dc, 118.0, 20, COPPER.darkened(0.45), 0.0)
	draw_circle(dc, 92.0, Color(0.05, 0.04, 0.035))
	for k in 6:
		var a := k * TAU / 6.0
		draw_line(dc, dc + Vector2(cos(a), sin(a)) * 90.0, COPPER.darkened(0.3), 8.0)
	draw_circle(dc, 22.0, COPPER.darkened(0.2))
	Textures.rect(self, Rect2(dc + Vector2(-120, 110), Vector2(240, 40)), COPPER.darkened(0.7))
	# crystals growing out of the wall
	_crystals(_p(SLOT_C + 100.0, -80.0), 1.6)

func _matter_front(col: Color) -> void:
	for s in WingSection.STEPS + [WingSection.GALLERY]:
		var r := ws.span(s[0], s[1], s[2], 6.0)
		Textures.rect(self, r, COPPER.darkened(0.35))
		var x := r.position.x + 8.0
		while x < r.end.x - 4.0:
			draw_circle(Vector2(x, r.position.y + 3.0), 2.0, COPPER.lightened(0.15))
			x += 22.0
	_crystals(_p(700.0, 0.0), 0.8)
	_crystals(_p(2150.0, 0.0), 1.0)

func _crystals(base: Vector2, s: float) -> void:
	var shapes := [[-30.0, 70.0, 0.3, GLASS], [0.0, 110.0, -0.1, AMBER], [26.0, 60.0, -0.4, GLASS], [-12.0, 44.0, 0.7, AMBER]]
	for c in shapes:
		var h: float = c[1] * s
		var w := 14.0 * s
		var d := Vector2(sin(c[2]), -cos(c[2]))
		var e := Vector2(-d.y, d.x)
		var root := base + Vector2(c[0] * s, 0)
		var pts := PackedVector2Array([root - e * w, root - e * w * 0.7 + d * h * 0.8, root + d * h, root + e * w * 0.7 + d * h * 0.8, root + e * w])
		var tint: Color = c[3]
		draw_colored_polygon(pts, tint * Color(0.6, 0.6, 0.6, 0.75))
		draw_line(root, root + d * h, tint.lightened(0.4) * Color(1, 1, 1, 0.6), 1.5)

# --- 5. Dreams: dusk and stars, buildings that make no sense, a strange tree, stairs to nowhere --

func _dream_back(col: Color) -> void:
	_wall(Color(0.07, 0.05, 0.1))
	Textures.rect(self, ws.span(30.0, WingSection.LENGTH, -ws.height, ws.height * 0.45), Color(0.16, 0.1, 0.2, 0.6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	for k in 70:
		var p := _p(rng.randf_range(40.0, WingSection.LENGTH - 40.0), rng.randf_range(-ws.height + 30.0, -120.0))
		draw_circle(p, rng.randf_range(0.8, 2.0), Color(0.9, 0.85, 1.0, rng.randf_range(0.25, 0.7)))
	# towers leaning every way, one hanging upside down from the ceiling
	for t in [[400.0, 0.12, 1], [1150.0, -0.18, 1], [1500.0, 0.0, -1], [2200.0, 0.22, 1]]:
		var root := _p(t[0], -WingSection.CASE_H - 10.0 if t[2] > 0 else -ws.height + 26.0)
		var up := Vector2(sin(t[1]), -cos(t[1])) * float(t[2])
		var side := Vector2(-up.y, up.x)
		var body := PackedVector2Array([root - side * 22.0, root + side * 22.0, root + side * 18.0 + up * 120.0, root + up * 150.0, root - side * 18.0 + up * 120.0])
		draw_colored_polygon(body, Color(0.12, 0.08, 0.16))
		for w in 3:
			Textures.rect(self, Rect2(root + up * (30.0 + w * 28.0) - Vector2(4, 5), Vector2(8, 10)), Color(1.0, 0.8, 0.95, 0.45))
	# the strange tree by the door: a trunk that curls, leaves that glow (glow pulse in WingMotif)
	var tb := _p(SLOT_A + 100.0, 0.0)
	var trunk := PackedVector2Array()
	for k in 12:
		var t := k / 11.0
		trunk.append(tb + Vector2(sin(t * 5.0) * 34.0 * t, -t * 380.0))
	draw_polyline(trunk, Color(0.2, 0.12, 0.22), 18.0)
	draw_polyline(trunk, Color(0.3, 0.2, 0.32), 4.0)
	for k in 7:
		var leaf := trunk[5 + k % 7] + Vector2((k % 3 - 1) * 60.0, -20.0 * (k % 2))
		draw_circle(leaf, 26.0, col.darkened(0.45) * Color(1, 1, 1, 0.8))
	# stairs that climb and stop in the air
	for k in 7:
		var sx := _x(SLOT_B - 40.0 + k * 40.0) - (44.0 if ws.dir < 0 else 0.0)
		Textures.rect(self, Rect2(sx, -230.0 - k * 30.0, 44, 16), Color(0.3, 0.24, 0.36))
		Textures.rect(self, Rect2(sx, -230.0 - k * 30.0, 44, 3), col.darkened(0.2))
	var last := _p(SLOT_B - 40.0 + 6 * 40.0 + 22.0, -230.0 - 6 * 30.0)
	for k in 4:
		draw_circle(last + Vector2(sin(k * 2.0) * 14.0, -20.0 - k * 16.0), 3.0 - k * 0.5, col * Color(1, 1, 1, 0.5 - k * 0.1))

func _dream_front(col: Color) -> void:
	for lx in [620.0, 1780.0, 2180.0]:
		var b := _p(lx, 0.0)
		for k in 3:
			var a := -PI * 0.5 + (k - 1) * 0.45
			draw_line(b, b + Vector2(cos(a), sin(a)) * 30.0, Color(0.3, 0.45, 0.4), 3.0)
	for s in WingSection.STEPS:
		Textures.rect(self, ws.span(s[0], s[1], s[2] + 12.0, 6.0), Color(0.22, 0.16, 0.28))

# --- 6. Deleted: pale and broken, holes in the wall, a door half gone, ink ----------------------

func _deleted_back(col: Color) -> void:
	_wall(Color(0.16, 0.155, 0.15))
	# where the wall is missing there is only white, with a ragged edge
	for hole in [[560.0, -470.0, 170.0, 90.0], [1470.0, -470.0, 140.0, 80.0], [2280.0, -470.0, 180.0, 90.0]]:
		var r := ws.span(hole[0], hole[0] + hole[2], hole[1], hole[3])
		var pts := PackedVector2Array()
		var n := 24
		for k in n:
			var a := k * TAU / n
			var j := 0.86 + 0.1 * sin(k * 2.7 + hole[0]) + 0.04 * sin(k * 7.3)
			pts.append(r.get_center() + Vector2(cos(a) * r.size.x * 0.5 * j, sin(a) * r.size.y * 0.5 * j))
		draw_colored_polygon(pts, Color(0.2, 0.19, 0.18))
		pts = PackedVector2Array(Array(pts).map(func(q: Vector2): return r.get_center() + (q - r.get_center()) * 0.88))
		draw_colored_polygon(pts, Color(0.96, 0.95, 0.92))
	# a door with its other half erased: one whole post, half the arch, a stub of the other post
	var dc := _p(SLOT_B + 100.0, 0.0)
	var stone := Color(0.32, 0.31, 0.3)
	Textures.rect(self, Rect2(dc + Vector2(-78, -230), Vector2(16, 230)), stone)
	draw_arc(dc + Vector2(0, -230), 70.0, PI, PI * 1.42, 14, stone, 14.0)
	Textures.rect(self, Rect2(dc + Vector2(62, -54), Vector2(16, 54)), stone)
	for k in 5:
		Textures.rect(self, Rect2(dc + Vector2(30 + k * 9.0, -80 - k * 22.0), Vector2(6, 6)), stone * Color(1, 1, 1, 0.6 - k * 0.1))
	# black ink running down the wall
	for k in 6:
		var p := _p(260.0 + k * 410.0, -ws.height + 120.0 + fmod(k * 77.0, 90.0))
		var run := 60.0 + (k % 3) * 40.0
		for b in 4:
			draw_circle(p + Vector2(cos(b * 1.9 + k) * 12.0, sin(b * 2.3 + k) * 7.0), 10.0 + (b % 2) * 6.0, INK)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 0), p + Vector2(6, 0), p + Vector2(2, run), p + Vector2(-2, run)]), INK)
		draw_circle(p + Vector2(0, run), 4.0, INK)

func _deleted_front(col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	for k in 14:
		var p := _p(rng.randf_range(120.0, WingSection.LENGTH - 120.0), -1.0)
		if k % 2 == 0:
			# a torn book, its pages spilled
			Textures.rect(self, Rect2(p + Vector2(-16, -7), Vector2(32, 7)), Color(0.3, 0.29, 0.28))
			draw_colored_polygon(PackedVector2Array([p + Vector2(14, -6), p + Vector2(34, -2), p + Vector2(30, 0), p + Vector2(12, 0)]), PALE)
		else:
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(18, -3), p + Vector2(17, 0), p + Vector2(1, 2)]), PALE * Color(1, 1, 1, 0.8))
	for k in 4:
		var p := _p(400.0 + k * 600.0, 0.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-50, 0), p + Vector2(-20, -4), p + Vector2(30, -3), p + Vector2(55, 0)]), INK)
	# the far end, where the colours are eaten, fading the whole wing toward white
	for k in 8:
		var lx0 := WingSection.LENGTH - 900.0 + k * 112.0
		Textures.rect(self, ws.span(lx0, lx0 + 112.0, -ws.height, ws.height), Color(0.95, 0.94, 0.9, 0.03 + k * 0.012))

# --- shared ---------------------------------------------------------------------------------

func _gear(c: Vector2, r: float, teeth: int, col: Color, turn: float) -> void:
	var poly := PackedVector2Array()
	for k in teeth * 2:
		var a := turn + k * PI / teeth
		var rr := r if k % 2 == 0 else r * 0.86
		poly.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(poly, col)
	draw_circle(c, r * 0.28, col.darkened(0.4))
