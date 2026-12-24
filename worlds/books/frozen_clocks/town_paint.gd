extends Painted
## The Frozen Clocks town, painted once: streets and houses under a cold moon, the stopped fountain's
## basin, birds hung over the roofs, the clock room's walls of stopped clocks, the frozen canal and the
## gears under it, and the inside of the clock tower. The same ink-and-light hand as the library, in the
## cold light of a town where time stands still. Moving parts are nodes of their own.

const L := preload("res://worlds/books/frozen_clocks/frozen_clocks_layout.gd")

const SKY := Color(0.05, 0.065, 0.095)
const STONE := Color(0.13, 0.145, 0.185)
const STONE_DARK := Color(0.065, 0.07, 0.095)
const STONE_LIT := Color(0.25, 0.29, 0.36)
const ROOF := Color(0.085, 0.09, 0.12)
const TIMBER := Color(0.1, 0.085, 0.08)
const WOOD := Color(0.13, 0.1, 0.085)
const FROST := Color(0.72, 0.84, 0.95)
const BRASS := Color(0.6, 0.5, 0.34)
const ICE := Color(0.42, 0.56, 0.68)
const WINDOW := Color(0.2, 0.3, 0.42)
const INK := Color(0.03, 0.03, 0.04)
const EDGE := Color(0.62, 0.72, 0.84)

## houses round the square: x0, x1, top of the wall, height of the roof's peak over it (0: flat)
const HOUSES := [
	[560.0, 720.0, 330.0, 90.0], [740.0, 960.0, 470.0, 0.0], [960.0, 1150.0, 300.0, 110.0],
	[1440.0, 1560.0, 320.0, 80.0], [1560.0, 1720.0, 450.0, 0.0], [1740.0, 1960.0, 372.0, 0.0],
	[1960.0, 2160.0, 250.0, 120.0], [2160.0, 2380.0, 300.0, 100.0],
]
## birds caught mid-flight above the roofs: position, size, wing angle
const BIRDS := [
	[Vector2(820, 380), 1.0, 0.4], [Vector2(880, 352), 0.8, -0.3], [Vector2(1250, 300), 1.1, 0.1],
	[Vector2(1320, 262), 0.9, 0.6], [Vector2(1780, 300), 1.2, -0.5], [Vector2(1850, 270), 0.9, 0.2],
	[Vector2(1920, 300), 1.0, 0.7], [Vector2(2050, 180), 0.8, -0.2], [Vector2(1120, 220), 0.7, 0.3],
	[Vector2(640, 250), 0.9, -0.6], [Vector2(3600, 360), 1.1, 0.3], [Vector2(3760, 320), 0.8, -0.4],
]

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	area = Rect2(-80, L.TOP - 300.0, L.WIDTH + 160.0, L.BOTTOM - L.TOP + 300.0)
	build()

func paint() -> void:
	_rng.seed = 3
	_street_houses()
	_gate()
	_square()
	_clock_house()
	_clock_room()
	_bridge()
	_gear_hollow()
	_tower()
	_ground()
	_birds()

## ground and its walkable edges, everywhere
func _ground() -> void:
	for r in L.SOLID:
		var b: Rect2 = r
		if b.size.y >= 300.0 or b.position.y >= 800.0:
			rect(b, STONE_DARK)
	# the town's foundations, under its streets
	var row := 0
	for y in range(640, int(L.BOTTOM), 40):
		var off := 0.0 if row % 2 == 0 else 45.0
		for x in range(-80 + int(off), int(L.WIDTH) + 80, 90):
			if x > 3380 and x < 4380 and y < 830:
				continue
			rect(Rect2(x, y, 86, 36), STONE_DARK.lerp(STONE, 0.12 + 0.08 * ((x / 90 + row) % 3)))
		row += 1
	for x in [420.0, 1300.0, 2200.0, 3000.0]:
		var arch := PackedVector2Array()
		for k in 13:
			var a := PI + PI * k / 12.0
			arch.append(Vector2(x, 900) + Vector2(cos(a) * 110.0, sin(a) * 120.0))
		poly(arch, STONE_DARK.darkened(0.35))
	# cobbles along the street
	for x in range(0, 3400, 26):
		var w := 22.0
		rect(Rect2(x + (x / 26 % 2) * 6.0, 606, w, 8), STONE.darkened(0.15))
		rect(Rect2(x + 12.0, 618, w, 7), STONE.darkened(0.3))
	for x in range(4380, 5000, 26):
		rect(Rect2(x, 606, 22, 8), STONE.darkened(0.2))
	for r in L.SOLID:
		var b: Rect2 = r
		if b.size.x > b.size.y:
			rect(Rect2(b.position, Vector2(b.size.x, 3)), EDGE.darkened(0.25))
			rect(Rect2(b.position + Vector2(0, 3), Vector2(b.size.x, 3)), STONE_DARK.darkened(0.3))
	for r in L.ONE_WAY:
		var b: Rect2 = r
		rect(b, WOOD)
		rect(Rect2(b.position, Vector2(b.size.x, 3)), EDGE.darkened(0.2))

func _window(c: Vector2, w: float, h: float, lit := 0.0) -> void:
	rect(Rect2(c - Vector2(w * 0.5 + 4, h * 0.5 + 4), Vector2(w + 8, h + 8)), TIMBER)
	rect(Rect2(c - Vector2(w * 0.5, h * 0.5), Vector2(w, h)), WINDOW.darkened(0.5).lerp(WINDOW, lit))
	line(c - Vector2(0, h * 0.5), c + Vector2(0, h * 0.5), TIMBER, 2.0)
	line(c - Vector2(w * 0.5, 0), c + Vector2(w * 0.5, 0), TIMBER, 2.0)
	if lit > 0.5:
		glow(c, w * 1.4, Color(FROST, 0.08))

func _house(h: Array) -> void:
	var x0: float = h[0]
	var x1: float = h[1]
	var top: float = h[2]
	var peak: float = h[3]
	rect(Rect2(x0, top, x1 - x0, L.FLOOR - top), STONE)
	rect(Rect2(x1 - 6, top, 6, L.FLOOR - top), STONE_DARK)
	rect(Rect2(x0, top, 4, L.FLOOR - top), STONE_LIT.darkened(0.2))
	# timber frame
	line(Vector2(x0, top + 6), Vector2(x1, top + 6), TIMBER, 5.0)
	var mid := top + (L.FLOOR - top) * 0.45
	line(Vector2(x0, mid), Vector2(x1, mid), TIMBER, 4.0)
	for k in int((x1 - x0) / 60.0) + 1:
		var x := x0 + 10.0 + k * 60.0
		if x < x1 - 6.0:
			line(Vector2(x, top + 6), Vector2(x, mid), TIMBER, 3.0)
	# windows: dark, a few catching the moon
	var n := int((x1 - x0) / 70.0)
	for k in n:
		var cx := x0 + (x1 - x0) * (k + 0.5) / n
		_window(Vector2(cx, top + (mid - top) * 0.55), 22, 30, 1.0 if _rng.randf() < 0.3 else 0.0)
		if L.FLOOR - mid > 90.0:
			_window(Vector2(cx, mid + 40), 20, 26, 0.0)
	if peak > 0.0:
		var roof := PackedVector2Array([Vector2(x0 - 12, top), Vector2((x0 + x1) * 0.5, top - peak), Vector2(x1 + 12, top)])
		poly(roof, ROOF)
		line(roof[0], roof[1], EDGE.darkened(0.45), 2.0)
		line(roof[1], roof[2], STONE_DARK, 2.0)
		rect(Rect2(x1 - 50, top - peak * 0.7, 18, peak * 0.7), STONE_DARK)
	else:
		rect(Rect2(x0 - 4, top - 14, x1 - x0 + 8, 14), STONE.darkened(0.2))

func _street_houses() -> void:
	# the town behind, darker and further back
	for k in 26:
		var x := -80.0 + k * 200.0
		if x > 2380.0 and x < 3400.0 or x > 4300.0:
			continue
		var top := 140.0 + _rng.randf() * 180.0
		rect(Rect2(x, top, 190, L.FLOOR - top), STONE_DARK.lerp(SKY, 0.35))
		poly(PackedVector2Array([Vector2(x - 6, top), Vector2(x + 95, top - 70), Vector2(x + 196, top)]), STONE_DARK.lerp(SKY, 0.5))
		for j in 3:
			if _rng.randf() < 0.5:
				rect(Rect2(x + 30 + j * 55, top + 50, 16, 22), WINDOW.darkened(0.6))
	for h in HOUSES:
		_house(h)

func _gate() -> void:
	# the town's gate, an arch the Wanderer came through from the page
	for x in [470.0, 610.0]:
		rect(Rect2(x - 22, 260, 44, 340), STONE)
		rect(Rect2(x - 22, 260, 6, 340), STONE_LIT.darkened(0.15))
		rect(Rect2(x - 28, 250, 56, 14), STONE_LIT.darkened(0.3))
	var arch := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		arch.append(Vector2(540, 300) + Vector2(cos(a) * 92.0, sin(a) * 70.0))
	pline(arch, STONE_LIT.darkened(0.2), 14.0)
	clock(Vector2(540, 196), 30.0, BRASS, Color(0.1, 0.11, 0.15), L.STOPPED[0], L.STOPPED[1])
	# a lamp post whose flame stopped with everything else
	rect(Rect2(388, 430, 6, 170), INK)
	rect(Rect2(380, 410, 22, 26), TIMBER)
	glow(Vector2(391, 423), 46.0, Color(FROST, 0.16))
	circle(Vector2(391, 423), 4.0, FROST)

func _square() -> void:
	var f := L.FOUNTAIN
	# the fountain: basin, column, upper bowl (the water itself is a node of its own)
	rect(Rect2(f.x - 120, f.y, 240, 40), STONE)
	rect(Rect2(f.x - 126, f.y - 4, 252, 8), STONE_LIT.darkened(0.1))
	rect(Rect2(f.x - 112, f.y + 8, 224, 6), ICE.darkened(0.3))
	rect(Rect2(f.x - 9, f.y - 80, 18, 80), STONE)
	rect(Rect2(f.x - 9, f.y - 80, 4, 80), STONE_LIT.darkened(0.1))
	poly(PackedVector2Array([Vector2(f.x - 34, f.y - 84), Vector2(f.x + 34, f.y - 84), Vector2(f.x + 20, f.y - 72), Vector2(f.x - 20, f.y - 72)]), STONE_LIT.darkened(0.2))
	glow(f + Vector2(0, -60), 140.0, Color(FROST, 0.06))
	# the crate and barrel, and the baker's awning
	rect(Rect2(1460, 528, 70, 72), WOOD)
	line(Vector2(1460, 528), Vector2(1530, 600), WOOD.darkened(0.4), 3.0)
	line(Vector2(1530, 528), Vector2(1460, 600), WOOD.darkened(0.4), 3.0)
	rect(Rect2(700, 540, 50, 60), WOOD.darkened(0.1))
	for y in [552.0, 586.0]:
		rect(Rect2(700, y, 50, 4), BRASS.darkened(0.5))
	for k in 7:
		var x := 1560.0 + k * 20.0
		poly(PackedVector2Array([Vector2(x, 456), Vector2(x + 20, 456), Vector2(x + 10, 470)]), Color(0.22, 0.12, 0.12) if k % 2 == 0 else Color(0.3, 0.27, 0.25))
	# a clock on every street: all stopped at the same minute
	for c in [Vector2(1040, 360), Vector2(2060, 330), Vector2(1640, 380)]:
		clock(c, 22.0, BRASS, Color(0.1, 0.11, 0.15), L.STOPPED[0], L.STOPPED[1])
	# washing on a line, still in a wind that stopped
	pline(PackedVector2Array([Vector2(1150, 330), Vector2(1300, 350), Vector2(1440, 335)]), INK, 1.5)
	for k in 5:
		var x := 1180.0 + k * 52.0
		var y := 336.0 + sin(k * 1.3) * 4.0
		poly(PackedVector2Array([Vector2(x, y), Vector2(x + 26, y + 2), Vector2(x + 34, y + 30), Vector2(x + 4, y + 26)]), Color(0.42, 0.45, 0.52).darkened(0.3 * (k % 2)))

## the house of clocks over the clock room, and its front with the door
func _clock_house() -> void:
	rect(Rect2(2380, -500, 920, 760), STONE)
	rect(Rect2(2380, -500, 8, 760), STONE_LIT.darkened(0.1))
	poly(PackedVector2Array([Vector2(2360, -500), Vector2(2840, -760), Vector2(3320, -500)]), ROOF)
	line(Vector2(2360, -500), Vector2(2840, -760), EDGE.darkened(0.4), 2.5)
	for k in 6:
		var cx := 2480.0 + k * 150.0
		_window(Vector2(cx, -380), 34, 50, 1.0 if k % 3 == 1 else 0.0)
		_window(Vector2(cx, 120), 30, 44, 0.0)
	clock(Vector2(2840, -150), 120.0, BRASS, Color(0.1, 0.11, 0.15), L.STOPPED[0], L.STOPPED[1])
	glow(Vector2(2840, -150), 220.0, Color(FROST, 0.05))
	# the street's house front: the wall over the door
	rect(Rect2(2380, -500, 40, 900), STONE_DARK)
	rect(Rect2(2340, 380, 120, 20), STONE_LIT.darkened(0.25))

func _clock_room() -> void:
	var r := Rect2(2420, 300, 880, 300)
	rect(r, WOOD.darkened(0.45))
	for x in range(2420, 3300, 44):
		line(Vector2(x, 300), Vector2(x, 600), WOOD.darkened(0.6), 2.0)
	# the walls are clocks, big and small, every one stopped at the town's minute
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var placed: Array = []
	for k in 400:
		if placed.size() >= 30:
			break
		var c := Vector2(rng.randf_range(2450, 3270), rng.randf_range(322, 520))
		var rr := rng.randf_range(10, 26)
		if c.x > 2940 and c.y > 410:
			continue
		var free := true
		for q in placed:
			if c.distance_to(q[0]) < rr + float(q[1]) + 6.0:
				free = false
				break
		for x in [2520.0, 2760.0, 3080.0]:
			if absf(c.x - x) < 30.0 + rr and c.y + rr > 400.0:
				free = false
		if free:
			placed.append([c, rr])
			clock(c, rr, BRASS.darkened(rng.randf_range(0.0, 0.4)), Color(0.12, 0.12, 0.14), L.STOPPED[0], L.STOPPED[1])
	# tall case clocks, pendulums stopped in mid-swing
	for p in [[2520.0, 0.3], [2760.0, -0.25], [3080.0, 0.2]]:
		var x: float = p[0]
		rect(Rect2(x - 26, 400, 52, 200), WOOD)
		rect(Rect2(x - 20, 470, 40, 120), INK)
		clock(Vector2(x, 432), 20.0, BRASS, Color(0.12, 0.12, 0.14), L.STOPPED[0], L.STOPPED[1])
		var a: float = p[1]
		var bob := Vector2(x, 476) + Vector2(sin(a), cos(a)) * 90.0
		line(Vector2(x, 476), bob, BRASS.darkened(0.2), 2.0)
		circle(bob, 9.0, BRASS)
	# a work bench under the gallery
	rect(Rect2(2960, 540, 160, 12), WOOD.lightened(0.1))
	rect(Rect2(2970, 552, 8, 48), WOOD)
	rect(Rect2(3100, 552, 8, 48), WOOD)
	for k in 5:
		gear(Vector2(2985 + k * 26, 532), 7.0, 8, BRASS.darkened(0.3), k * 0.4)
	# the gallery rail
	for x in range(2960, 3300, 20):
		line(Vector2(x, 450), Vector2(x, 420), WOOD.lightened(0.15), 2.0)
	line(Vector2(2960, 420), Vector2(3300, 420), WOOD.lightened(0.2), 3.0)
	# cold light through the far opening
	glow(Vector2(3300, 470), 200.0, Color(FROST, 0.07))

func _bridge() -> void:
	# the canal: dark walls and water frozen as it stood, with the ice's cracks
	rect(Rect2(3400, 620, 600, 200), STONE_DARK.darkened(0.25))
	rect(Rect2(3400, 800, 600, 20), ICE.darkened(0.2))
	rect(Rect2(3400, 800, 600, 3), FROST.darkened(0.2))
	for k in 9:
		var x := 3420.0 + k * 66.0
		pline(PackedVector2Array([Vector2(x, 806), Vector2(x + 14, 812), Vector2(x + 8, 818)]), FROST.darkened(0.45), 1.0)
	# waves caught standing
	for k in 12:
		var x := 3410.0 + k * 50.0
		poly(PackedVector2Array([Vector2(x, 800), Vector2(x + 14, 786 - (k % 3) * 4), Vector2(x + 30, 800)]), ICE)
	# icicles under both banks
	for x in [3402.0, 3420.0, 3990.0, 3975.0]:
		poly(PackedVector2Array([Vector2(x, 620), Vector2(x + 8, 620), Vector2(x + 4, 650)]), Color(FROST, 0.6))
	# pillars at each end of the bridge, and the machine overhead that drives it
	for x in [3380.0, 3995.0]:
		rect(Rect2(x - 16, 380, 32, 220), STONE)
		rect(Rect2(x - 16, 380, 5, 220), STONE_LIT.darkened(0.2))
		rect(Rect2(x - 22, 370, 44, 14), STONE_LIT.darkened(0.3))
	line(Vector2(3380, 386), Vector2(3995, 386), INK, 6.0)
	for x in [3565.0, 3737.0, 3909.0]:
		line(Vector2(x, 386), Vector2(x, 440), INK.lightened(0.1), 2.0)
	# gears hung in the air above, still
	gear(Vector2(3520, 250), 46.0, 12, BRASS.darkened(0.55), 0.2)
	gear(Vector2(3860, 210), 60.0, 14, BRASS.darkened(0.6), 0.5)
	gear(Vector2(3700, 120), 30.0, 9, BRASS.darkened(0.5), 0.1)

func _gear_hollow() -> void:
	var h := Rect2(4000, 620, 380, 200)
	rect(h, STONE_DARK.darkened(0.4))
	gear(Vector2(4120, 690), 64.0, 14, BRASS.darkened(0.5), 0.3)
	gear(Vector2(4230, 760), 40.0, 10, BRASS.darkened(0.4), 0.1)
	gear(Vector2(4330, 680), 52.0, 12, BRASS.darkened(0.55), 0.6)
	line(Vector2(4000, 640), Vector2(4380, 640), BRASS.darkened(0.6), 6.0)
	glow(Vector2(4300, 790), 70.0, Color(FROST, 0.08))

func _tower() -> void:
	var x0 := 4420.0
	var x1 := 5000.0
	# outside: the tower rising over the town
	rect(Rect2(4360, L.TOP - 300.0, 660, 300), STONE)
	poly(PackedVector2Array([Vector2(4340, L.TOP), Vector2(4710, L.TOP - 300.0), Vector2(5040, L.TOP)]), ROOF)
	# inside: stone courses, lit from tall windows
	rect(Rect2(x0, L.TOP, x1 - x0, L.FLOOR - L.TOP), STONE_DARK)
	var row := 0
	for y in range(int(L.TOP), int(L.FLOOR), 34):
		var off := 0.0 if row % 2 == 0 else 30.0
		for x in range(int(x0 + off), int(x1), 60):
			rect(Rect2(x, y, 56, 30), STONE.darkened(0.25 + 0.15 * ((x / 60 + row) % 3) / 2.0))
		row += 1
	for c in [Vector2(4700, 450), Vector2(4520, -150), Vector2(4950, -150), Vector2(4700, -800)]:
		rect(Rect2(c - Vector2(16, 70), Vector2(32, 140)), WINDOW.darkened(0.3))
		rect(Rect2(c - Vector2(16, 70), Vector2(32, 4)), FROST.darkened(0.3))
		glow(c, 150.0, Color(FROST, 0.1))
		poly(PackedVector2Array([c + Vector2(-16, -70), c + Vector2(16, -70), c + Vector2(140, 260), c + Vector2(40, 260)]), Color(FROST, 0.035))
	# the tower's outer wall, and the door from the bridge
	rect(Rect2(4380, L.TOP - 300.0, 40, 700 - L.TOP), STONE)
	rect(Rect2(4380, L.TOP - 300.0, 6, 700 - L.TOP), STONE_LIT.darkened(0.15))
	rect(Rect2(4370, 390, 60, 14), STONE_LIT.darkened(0.3))
	# the bell floor's beam
	rect(Rect2(4440, -480, 360, 14), WOOD)
	# the lift shaft's frame
	line(Vector2(4846, L.TOP), Vector2(4846, L.FLOOR), INK, 3.0)
	line(Vector2(4994, L.TOP), Vector2(4994, L.FLOOR), INK, 3.0)
	for y in range(int(L.TOP), int(L.FLOOR), 80):
		line(Vector2(4846, y), Vector2(4994, y + 80), INK.lightened(0.05), 1.5)
	gear(Vector2(4920, L.TOP + 70.0), 44.0, 12, BRASS.darkened(0.5), 0.4)

func _birds() -> void:
	for b in BIRDS:
		var p: Vector2 = b[0]
		var s: float = b[1]
		var a: float = b[2]
		var lw := p + Vector2(-14, -6 + a * 10) * s
		var rw := p + Vector2(14, -6 - a * 10) * s
		poly(PackedVector2Array([lw, p + Vector2(-3, 0) * s, p + Vector2(0, 3) * s, p + Vector2(3, 0) * s, rw, p + Vector2(0, -2) * s]), INK)
		line(lw, p, EDGE.darkened(0.5), 1.0)
