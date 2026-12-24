class_name LibraryHeart
extends Node2D
## The library: a round hall, the heart, three storeys high under a dome, with six wings running out
## of it, one on each side of every storey. The ground floor keeps the stage 1 room (shelves and the
## stone index). Stairs of ledges climb each side of the hall to the galleries of the upper storeys.
## Everything is drawn in code, in the game's placeholder style (now its permanent style).

const HALL_X0 := 3000.0
const HALL_W := 2400.0
const HALL_X1 := HALL_X0 + HALL_W
const CENTER_X := HALL_X0 + HALL_W * 0.5
const WIDTH := 8400.0
const FLOOR_Y := 620.0
const LEVELS := [620.0, 60.0, -500.0]   # floor line of each storey
const TOP_Y := -1150.0                  # the roof; the dome's crown sits just under it
const SLAB := 40.0                      # thickness of an upper floor
const GALLERY_W := 600.0
const INDEX_X := CENTER_X
const TEST_SHELF_X := INDEX_X + 230.0   # the three test books stand here
## wing id -> [storey, side]; side -1 runs left out of the hall, +1 right
const WING_SLOT := {1: [0, -1], 2: [0, 1], 3: [1, -1], 4: [1, 1], 5: [2, -1], 6: [2, 1]}
## Shelf tops the Wanderer can stand on: [left, right, top]. Each is drawn as a full bookshelf to the floor.
const SHELVES := [
	[HALL_X0 + 300.0, HALL_X0 + 520.0, 525.0], [HALL_X0 + 560.0, HALL_X0 + 760.0, 430.0],
	[HALL_X0 + 1640.0, HALL_X0 + 1840.0, 430.0], [HALL_X0 + 1880.0, HALL_X0 + 2100.0, 525.0],
]
## The left stair, as [top, column]; the right stair mirrors it about the hall's centre.
## Column A starts 20 px past the gallery's end, B steps out beside it; every rise is 60 to 70 px.
const LEDGE_W := 120.0
const COLUMNS := [HALL_X0 + 620.0, HALL_X0 + 770.0]
const CLIMB := [
	[370.0, 0], [310.0, 1], [250.0, 0], [190.0, 1], [125.0, 0],
	[-10.0, 0], [-80.0, 1], [-150.0, 0], [-220.0, 1], [-290.0, 0], [-360.0, 1], [-430.0, 0],
]

const STONE := Color(0.19, 0.165, 0.14)
const STONE_DARK := Color(0.11, 0.095, 0.08)
const WOOD := Color(0.13, 0.095, 0.07)
const GOLD := Color(0.95, 0.72, 0.42)

var wings := {}           # id -> WingSection
var ledges: Array = []    # Rect2 of every stair ledge, both sides
var _spines: Array = []   # per shelf: list of [rect, colour, faded]
var _rings: Array = []    # book spines on the far curve of the hall: [rect, colour]
var _font: Font

func _ready() -> void:
	_font = load("res://resources/fonts/Amiri-Bold.ttf")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_add_box(Rect2(-200, FLOOR_Y, WIDTH + 400, 600))
	_add_box(Rect2(-200, TOP_Y - 300, WIDTH + 400, 300))
	_add_box(Rect2(-60, TOP_Y - 300, 460, FLOOR_Y - TOP_Y + 400))
	_add_box(Rect2(8000, TOP_Y - 300, 460, FLOOR_Y - TOP_Y + 400))
	for l in [1, 2]:
		var y: float = LEVELS[l]
		_add_box(Rect2(400, y, HALL_X0 - 400, SLAB))
		_add_box(Rect2(HALL_X1, y, 8000 - HALL_X1, SLAB))
		_add_box(Rect2(HALL_X0, y, GALLERY_W, 14), true)
		_add_box(Rect2(HALL_X1 - GALLERY_W, y, GALLERY_W, 14), true)
	for s in SHELVES:
		_add_box(Rect2(s[0], s[2], s[1] - s[0], 14), true)
		_spines.append(_make_spines(rng, s))
	for c in CLIMB:
		var x0: float = COLUMNS[c[1]]
		for r in [Rect2(x0, c[0], LEDGE_W, 14), Rect2(2.0 * CENTER_X - x0 - LEDGE_W, c[0], LEDGE_W, 14)]:
			ledges.append(r)
			_add_box(r, true)
	for id in WING_SLOT:
		var slot: Array = WING_SLOT[id]
		var w := WingSection.new()
		w.name = "Wing%d" % id
		w.position = Vector2(HALL_X0 if slot[1] < 0 else HALL_X1, LEVELS[slot[0]])
		w.setup(BookManager.wing(id), slot[1], slot[0])
		add_child(w)
		wings[id] = w
	# hanging ink orbs over the hall: bounce off them with the downward slash
	for p in [Vector2(HALL_X0 + 880.0, 545.0), Vector2(HALL_X0 + 970.0, 470.0)]:
		var orb := PogoTarget.new()
		orb.position = p
		add_child(orb)
	for i in BookManager.catalogue.test_books.size():
		var b := LibraryBook.new()
		b.data = BookManager.catalogue.test_books[i]
		b.position = Vector2(TEST_SHELF_X + i * 64.0, FLOOR_Y)
		b.name = "TestBook%d" % (i + 1)
		add_child(b)
	_make_rings(rng)
	var glow := IndexGlow.new()
	glow.name = "IndexGlow"
	add_child(glow)

## The place the Wanderer stands in, by name, for the corner title.
func area_at(p: Vector2) -> String:
	if p.x >= HALL_X0 and p.x < HALL_X1:
		return "قلب المكتبة"
	for id in wings:
		if wings[id].contains(p):
			return wings[id].wing.display_name()
	return "قلب المكتبة"

## The storey a height belongs to: 0 ground, 1, 2.
static func level_of(y: float) -> int:
	return 0 if y > LEVELS[1] + 20.0 else (1 if y > LEVELS[2] + 20.0 else 2)

func _add_box(r: Rect2, one_way := false) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.get_center()
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)

func _make_spines(rng: RandomNumberGenerator, s: Array) -> Array:
	var out := []
	var rows := int((FLOOR_Y - s[2]) / 48.0)
	for r in rows:
		var y_bottom: float = s[2] + 14.0 + (r + 1) * ((FLOOR_Y - s[2] - 14.0) / rows) - 4.0
		var x: float = s[0] + 10.0
		while x < s[1] - 14.0:
			var w := rng.randf_range(6, 12)
			var h := rng.randf_range(26, 38)
			var c := Color.from_hsv(rng.randf_range(0.02, 0.1), rng.randf_range(0.3, 0.55), rng.randf_range(0.18, 0.32))
			var faded := rng.randf() < 0.16
			out.append([Rect2(x, y_bottom - h, w, h), c, faded])
			x += w + rng.randf_range(0.5, 2.0)
	return out

## The far side of the round hall bows away from us: its galleries curve up toward the middle.
static func ring_y(level_y: float, x: float) -> float:
	var t := (x - CENTER_X) / (HALL_W * 0.5)
	return level_y - 150.0 * sqrt(maxf(0.0, 1.0 - t * t))

func _make_rings(rng: RandomNumberGenerator) -> void:
	# two bands of books on the far wall of every storey, following the curve
	for l in 3:
		for band in 2:
			var x := HALL_X0 + 60.0
			while x < HALL_X1 - 60.0:
				var w := rng.randf_range(7, 13)
				var base := ring_y(LEVELS[l], x) - 40.0 - band * 120.0
				var h := rng.randf_range(30, 44)
				var c := Color.from_hsv(rng.randf_range(0.03, 0.1), rng.randf_range(0.25, 0.5), rng.randf_range(0.11, 0.2))
				if rng.randf() < 0.08:
					c = Color(0.62, 0.6, 0.56)   # a pale, emptied spine
				_rings.append([Rect2(x, base - h, w, h), c])
				x += w + rng.randf_range(0.5, 2.5)

func _draw() -> void:
	_draw_hall_shell()
	# floor
	draw_rect(Rect2(-200, FLOOR_Y, WIDTH + 400, 600), STONE_DARK)
	draw_rect(Rect2(-200, FLOOR_Y, WIDTH + 400, 5), STONE)
	for i in int(WIDTH / 70.0) + 6:
		var x := -200.0 + i * 70.0 + (i % 3) * 11.0
		draw_line(Vector2(x, FLOOR_Y + 6), Vector2(x - 8, FLOOR_Y + 40), Color(0, 0, 0, 0.35), 1.5)
	# bookshelves (tops are the platforms)
	for i in SHELVES.size():
		var s: Array = SHELVES[i]
		draw_rect(Rect2(s[0], s[2], s[1] - s[0], FLOOR_Y - s[2]), WOOD.darkened(0.35))
		draw_rect(Rect2(s[0] - 6, s[2], s[1] - s[0] + 12, 14), WOOD)
		draw_line(Vector2(s[0] - 6, s[2]), Vector2(s[1] + 6, s[2]), GOLD.darkened(0.45), 2.0)
		draw_rect(Rect2(s[0], s[2], 8, FLOOR_Y - s[2]), WOOD)
		draw_rect(Rect2(s[1] - 8, s[2], 8, FLOOR_Y - s[2]), WOOD)
		for sp in _spines[i]:
			var r: Rect2 = sp[0]
			if sp[2]:
				# a spine the Blankness has touched: pale, unreadable
				draw_rect(r, Color(0.86, 0.84, 0.8, 0.8))
			else:
				draw_rect(r, sp[1])
				draw_line(r.position + Vector2(1, 5), r.position + Vector2(r.size.x - 1, 5), GOLD.darkened(0.55), 1.0)
	# the stone index on its plinth (its carved names glow in IndexGlow)
	draw_rect(Rect2(INDEX_X - 170, FLOOR_Y - 40, 340, 40), STONE)
	draw_rect(Rect2(INDEX_X - 150, FLOOR_Y - 52, 300, 14), STONE.lightened(0.05))
	var slab := PackedVector2Array([
		Vector2(INDEX_X - 130, FLOOR_Y - 52), Vector2(INDEX_X - 122, 270), Vector2(INDEX_X - 60, 236),
		Vector2(INDEX_X + 60, 236), Vector2(INDEX_X + 122, 270), Vector2(INDEX_X + 130, FLOOR_Y - 52),
	])
	draw_colored_polygon(slab, STONE)
	draw_polyline(slab, Color(0, 0, 0, 0.6), 3.0)
	_draw_stairs()
	_draw_galleries()

## Far wall, curved bands of books, the dome and the great door frames of the six wings.
func _draw_hall_shell() -> void:
	# far wall of the round hall, darkest at the top
	draw_rect(Rect2(HALL_X0, TOP_Y, HALL_W, LEVELS[2] - TOP_Y), Color(0.05, 0.043, 0.037))
	for l in 3:
		var y: float = LEVELS[l]
		# the far gallery rim of this storey, bowing away
		var rim := PackedVector2Array()
		for k in 41:
			var x := HALL_X0 + HALL_W * k / 40.0
			rim.append(Vector2(x, ring_y(y, x)))
		draw_polyline(rim, STONE.darkened(0.25), 5.0)
		for k in range(2, 40, 2):
			var x := HALL_X0 + HALL_W * k / 40.0
			var ry := ring_y(y, x)
			draw_line(Vector2(x, ry), Vector2(x, ry - 26.0), STONE.darkened(0.4), 2.0)
		draw_polyline(rim + PackedVector2Array(), STONE.darkened(0.25), 2.0)
	for sp in _rings:
		draw_rect(sp[0], sp[1])
	# the dome: ribs rising from the top storey's walls to a round opening of light
	var crown := Vector2(CENTER_X, TOP_Y + 40.0)
	var spring := LEVELS[2] - 300.0
	var dome := PackedVector2Array()
	for k in 33:
		var a := PI + PI * k / 32.0
		dome.append(Vector2(CENTER_X + cos(a) * HALL_W * 0.5, spring + sin(a) * (spring - crown.y)))
	draw_polyline(dome, STONE.darkened(0.1), 10.0)
	for k in range(1, 12):
		var a := PI + PI * k / 12.0
		var foot := Vector2(CENTER_X + cos(a) * HALL_W * 0.5, spring + sin(a) * (spring - crown.y))
		draw_line(foot, crown + (foot - crown).normalized() * 70.0, STONE.darkened(0.3), 4.0)
	draw_circle(crown, 70.0, Color(0.25, 0.2, 0.15))
	draw_arc(crown, 70.0, 0.0, TAU, 40, STONE.lightened(0.1), 5.0)
	draw_circle(crown, 56.0, GOLD * Color(1, 1, 1, 0.35))
	draw_circle(crown, 36.0, Color(1.0, 0.93, 0.8, 0.5))
	# walls between the hall and its wings, with a tall arched opening on every storey
	for x in [HALL_X0 - 30.0, HALL_X1 - 30.0]:
		var top := TOP_Y
		for l in [2, 1, 0]:
			var fy: float = LEVELS[l]
			var door_top: float = fy - WingSection.DOOR_H
			draw_rect(Rect2(x, top, 60, door_top - top), STONE)
			draw_rect(Rect2(x + 52, top, 8, door_top - top), STONE.lightened(0.08))
			top = fy
	# storey slabs seen edge on across the wings' mouths
	for l in [1, 2]:
		var y: float = LEVELS[l]
		for r in [Rect2(HALL_X0 - 30, y, 30 + GALLERY_W, SLAB), Rect2(HALL_X1 - GALLERY_W, y, GALLERY_W + 30, SLAB)]:
			draw_rect(r, STONE_DARK)
			draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), STONE)

func _draw_stairs() -> void:
	# each ledge is a stone bracket set into a slim column of stacked books
	for r: Rect2 in ledges:
		draw_rect(Rect2(r.position + Vector2(10, 14), Vector2(r.size.x - 20, 22)), WOOD.darkened(0.45))
		for k in 7:
			var bx := r.position.x + 14.0 + k * 13.0
			draw_rect(Rect2(bx, r.position.y + 15, 10, 18), Color.from_hsv(0.03 + 0.01 * k, 0.4, 0.22))
		draw_rect(Rect2(r.position - Vector2(4, 0), Vector2(r.size.x + 8, 14)), STONE)
		draw_line(r.position - Vector2(4, 0), r.position + Vector2(r.size.x + 4, 0), GOLD.darkened(0.45), 2.0)
		draw_line(r.position + Vector2(r.size.x * 0.5, 36), r.position + Vector2(r.size.x * 0.5, 64), Color(0, 0, 0, 0.5), 3.0)

func _draw_galleries() -> void:
	# the near galleries of the upper storeys, with a balustrade along the open edge
	for l in [1, 2]:
		var y: float = LEVELS[l]
		for side in [-1, 1]:
			var x0: float = HALL_X0 if side < 0 else HALL_X1 - GALLERY_W
			draw_rect(Rect2(x0, y, GALLERY_W, 30), STONE_DARK)
			draw_rect(Rect2(x0, y, GALLERY_W, 5), STONE)
			for k in 3:
				draw_rect(Rect2(x0 + 30 + k * 200.0, y + 30, 60, 26 - k * 4.0), STONE_DARK.darkened(0.2))
			var edge: float = x0 + GALLERY_W - 6.0 if side < 0 else x0 + 6.0
			draw_line(Vector2(edge, y - 34), Vector2(edge, y), STONE.lightened(0.06), 6.0)
			var rail_from: float = x0 + 40.0 if side < 0 else edge
			var rail_to: float = edge if side < 0 else x0 + GALLERY_W - 40.0
			draw_line(Vector2(rail_from, y - 34), Vector2(rail_to, y - 34), STONE.lightened(0.06), 4.0)
			var bx: float = rail_from
			while bx < rail_to:
				draw_line(Vector2(bx, y - 32), Vector2(bx, y - 2), STONE.darkened(0.15), 3.0)
				bx += 22.0
