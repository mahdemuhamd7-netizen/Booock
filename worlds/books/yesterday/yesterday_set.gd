class_name YesterdaySet
extends Node2D
## The street itself, behind the Wanderer: the town wall with the broken door's arch, the houses round the
## square of dust and the window over the pit, the upper street, the passage under the room of cracks.
## Everything here is still; only the dust moves a little in the low sun.

const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const STONE := Color(0.2, 0.15, 0.14)
const WOOD := Color(0.3, 0.2, 0.14)
const LANTERNS := [Vector2(800, 330), Vector2(1000, 330)]
var _t := 0.0
var _air := Node2D.new()          # what moves, over what never does

func _ready() -> void:
	_air.draw.connect(_draw_air)
	add_child(_air)

func _process(delta: float) -> void:
	_t += delta
	_air.queue_redraw()

func _draw() -> void:
	# the town wall and the arch over the doorway the broken door stood in
	Strata.wall(self, Rect2(700, 120, 400, 480), STONE, Strata.Kind.EARTH)
	Painted.slab(self, Rect2(860, 380, 80, 220), Color(0.05, 0.04, 0.04))
	draw_arc(Vector2(900, 400), 46.0, PI, TAU, 16, STONE.lightened(0.15), 10.0)
	for k in 7:
		var a := PI + k * PI / 6.0
		draw_line(Vector2(900, 400) + Vector2.from_angle(a) * 40.0, Vector2(900, 400) + Vector2.from_angle(a) * 52.0, STONE.darkened(0.3), 2.0)
	for p in LANTERNS:
		_lantern(p)
	# the square of dust: a house front with a window over the pit
	Strata.wall(self, Rect2(1120, 200, 300, 400), Color(0.18, 0.13, 0.12), Strata.Kind.EARTH)
	const CLAY := Color(0.21, 0.15, 0.135)
	Painted.slab(self, Rect2(1112, 190, 316, 12), CLAY.lightened(0.08))
	Painted.slab(self, Rect2(1186, 172, 168, 20), CLAY.darkened(0.2))
	var dome := PackedVector2Array([Vector2(1348, 174), Vector2(1192, 174)])
	for k in 17:
		var a := PI + k * PI / 16.0
		dome.append(Vector2(1270 + cos(a) * 78.0, 174 + sin(a) * 78.0 * (0.95 + 0.25 * pow(absf(sin(a)), 6.0))))
	Painted.cut(self, dome, CLAY)
	draw_line(Vector2(1270, 82), Vector2(1270, 56), CLAY.darkened(0.2), 3.0)
	draw_circle(Vector2(1270, 66), 5.0, CLAY.lightened(0.1))
	var win := Rect2(1280, 340, 60, 80)
	Painted.slab(self, win, Color(0.98, 0.64, 0.38, 0.5))
	draw_rect(win, WOOD, false, 4.0)
	draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y), WOOD, 3.0)
	Painted.slab(self, Rect2(1128, 480, 52, 90), Color(0.06, 0.05, 0.05))          # the house's own door, shut, clear of where the cart stood
	# the bracket the boards were put up on, too high to reach from the street
	Painted.beam(self, Rect2(1155, 520, 112, 6), WOOD.lightened(0.05))
	for x in [1166.0, 1254.0]:
		draw_line(Vector2(x, 526), Vector2(x - 8, 548), WOOD.darkened(0.2), 4.0)
	# the pit: its rim crumbles, its bottom is dark
	Painted.slab(self, Rect2(1300, 600, 260, 240), Color(0.035, 0.03, 0.035))
	for k in 9:
		draw_circle(Vector2(1304 + k * 31, 604), 4.0 + fmod(k * 1.7, 3.0), Color(0.16, 0.12, 0.1))
	# the high street beyond, and its houses
	Strata.wall(self, Rect2(1920, 80, 380, 270), Color(0.17, 0.12, 0.11), Strata.Kind.EARTH)
	for k in 3:
		Painted.slab(self, Rect2(1950 + k * 110, 160, 40, 60), Color(0.98, 0.64, 0.38, 0.45) if k != 1 else Color(0.1, 0.08, 0.08))
	Painted.slab(self, Rect2(1900, 342, 420, 8), Color(0.3, 0.22, 0.17))
	# the market's far wall and the archway of the corridor
	Strata.wall(self, Rect2(4400, 140, 140, 460), STONE, Strata.Kind.EARTH)
	draw_arc(Vector2(4460, 400), 40.0, PI, TAU, 14, STONE.lightened(0.12), 8.0)
	# the passage under the room of cracks, and the shaft up to the record room
	Painted.slab(self, Rect2(7390, 740, 700, 160), Color(0.03, 0.025, 0.03))
	SoftGlow.paint(self, Vector2(7960, 680), 180.0, Color(DUSK, 0.12))

func _draw_air() -> void:
	for p: Vector2 in LANTERNS:
		SoftGlow.paint(_air, p + Vector2(0, 10), 70.0, Color(1.0, 0.7, 0.4, 0.3 + 0.04 * sin(_t * 3.0)))
	# dust drifting in the low light, all along the street
	var dust := PackedVector2Array()
	for k in 60:
		var x := fmod(k * 137.0, 9000.0)
		var y := 320.0 + fmod(k * 53.0, 260.0) + sin(_t * 0.6 + k) * 8.0
		dust.append(Vector2(x + sin(_t * 0.3 + k * 2.0) * 20.0, y))
	Painted.dots(_air, dust, [1.5], [Color(DUSK, 0.25)])

func _lantern(p: Vector2) -> void:
	draw_line(p + Vector2(0, -30), p, Color(0.1, 0.08, 0.07), 2.0)
	Painted.slab(self, Rect2(p + Vector2(-8, 0), Vector2(16, 22)), Color(0.12, 0.1, 0.09))
	Painted.slab(self, Rect2(p + Vector2(-5, 3), Vector2(10, 15)), Color(1.0, 0.75, 0.42, 0.85))

