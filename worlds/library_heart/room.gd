class_name LibraryHeart
extends Node2D
## The library, built from its plan (resources/library/library_layout.gd): the round hall, the Grand
## Archive, three storeys high under a dome; the archive hall under it and the deep archive under that;
## and six wings around it: Time and Matter on the upper storey, Shadows and Dreams on the ground floor,
## Memory off the archive, and the Deleted wing far down in the deep archive. Stairs of ledges climb the
## hall, a winding stair goes down to the archive, and an old lift runs to the deep archive.
## Everything is drawn in code, in the game's placeholder style (now its permanent style).

const HALL_X0 := 3000.0
const HALL_W := 2400.0
const HALL_X1 := HALL_X0 + HALL_W
const CENTER_X := HALL_X0 + HALL_W * 0.5
const WIDTH := 8400.0
const FLOOR_Y := 620.0
const LEVELS := [620.0, 60.0, -500.0]   # the hall's storeys, ground up: ground, upper, top
const LOWER_Y := 1180.0                 # the archive hall's floor
const DEEP_Y := 1740.0                  # the deep archive's floor
const BOTTOM_Y := 1800.0
const L := preload("res://resources/library/library_layout.gd")
const TOP_Y := -1150.0                  # the roof; the dome's crown sits just under it
const SLAB := 40.0                      # thickness of an upper floor
const GALLERY_W := 600.0
const INDEX_X := CENTER_X
const TEST_SHELF_X := INDEX_X + 230.0   # the three test books stand here
## the winding stair down to the archive: a one-way landing over its well (down and jump drops through),
## and ledges inside to climb back up, every rise 70
const WELL := Rect2(3040, 620, 260, 560)
const WELL_COLUMNS := [3060.0, 3190.0]
const WELL_LEDGE_W := 100.0
const WELL_CLIMB := [[1110.0, 1], [1040.0, 0], [970.0, 1], [900.0, 0], [830.0, 1], [760.0, 0], [690.0, 1]]
const SHAFT := Rect2(5240, 620, 120, 1120)   # the lift's shaft
const DEEP_X0 := 4900.0                       # where the deep archive's passage starts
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
const EDGE := Color(0.66, 0.5, 0.31)     # the lit lip on everything that can be stood on, and only on that
const ARCHIVE_LAMPS := [3480.0, 3880.0, 4280.0, 4680.0]
const LAMP_Y := 800.0

var wings := {}           # id -> WingSection
var ledges: Array = []    # Rect2 of every stair ledge, both sides
var well_ledges: Array = []   # ledges inside the well down to the archive
var _spines: Array = []   # per shelf: list of [rect, colour, faded]
var _rings: Array = []    # book spines on the far curve of the hall: [rect, colour]
var _font: Font

func _ready() -> void:
	_font = load("res://resources/fonts/Amiri-Bold.ttf")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_build_shell()
	for s in SHELVES:
		_add_box(Rect2(s[0], s[2], s[1] - s[0], 14), true)
		_spines.append(_make_spines(rng, s))
	for c in CLIMB:
		var x0: float = COLUMNS[c[1]]
		for r in [Rect2(x0, c[0], LEDGE_W, 14), Rect2(2.0 * CENTER_X - x0 - LEDGE_W, c[0], LEDGE_W, 14)]:
			ledges.append(r)
			_add_box(r, true)
	for id in L.WINGS:
		var wd: Array = L.WINGS[id]
		var w := WingSection.new()
		w.name = "Wing%d" % id
		w.position = Vector2(wd[2], L.storey_y(wd[0]))
		w.setup(BookManager.wing(id), wd[1], wd[0])
		add_child(w)
		wings[id] = w
	_build_parts()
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
	for id in wings:
		if wings[id].contains(p):
			return wings[id].wing.display_name()
	if p.y > LOWER_Y + 40.0:
		return "الأرشيف العميق"
	if p.y > FLOOR_Y + 40.0:
		return "قاعة الأرشيف"
	return "قلب المكتبة"

## How far the camera stands back there: wider in the hall, close in the wings.
func zoom_at(p: Vector2) -> float:
	for id in wings:
		if wings[id].contains(p):
			return L.ZOOM.wing
	if p.y > LOWER_Y + 40.0:
		return L.ZOOM.wing
	if p.y > FLOOR_Y + 40.0:
		return L.ZOOM.archive
	return L.ZOOM.hall

## The colour of the air there: warm in the hall, cold in the archive, tinted by its own wing.
func ambient_at(p: Vector2) -> Color:
	for id in wings:
		if wings[id].contains(p):
			return Color(0.84, 0.8, 0.76).lerp(wings[id].wing.colour, 0.22)
	if p.y > LOWER_Y + 40.0:
		return Color(0.6, 0.62, 0.72)
	if p.y > FLOOR_Y + 40.0:
		return Color(0.8, 0.84, 0.96)
	return Color(0.86, 0.75, 0.65)

## The lip of light along a surface that can be stood on, drawn the same way everywhere.
static func walk_edge(on: CanvasItem, r: Rect2) -> void:
	on.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), EDGE)
	on.draw_rect(Rect2(r.position + Vector2(0, 3), Vector2(r.size.x, 4)), EDGE.darkened(0.55))

## The storey a height belongs to: 0 ground, 1 upper, 2 top, -1 archive, -2 deep archive.
static func level_of(y: float) -> int:
	if y > LOWER_Y + 40.0:
		return -2
	if y > FLOOR_Y + 40.0:
		return -1
	return 0 if y > LEVELS[1] + 20.0 else (1 if y > LEVELS[2] + 20.0 else 2)

## Solid stone, floors and walls of the whole building.
func _build_shell() -> void:
	var top_rock := TOP_Y - 300.0
	_add_box(Rect2(-200, top_rock, WIDTH + 400, 300))                       # roof
	_add_box(Rect2(-60, top_rock, 460, BOTTOM_Y - top_rock + 400))          # outer walls
	_add_box(Rect2(8000, top_rock, 460, BOTTOM_Y - top_rock + 400))
	# ground floor, with its well, its cracked stretch and the lift shaft left open
	var crack: Rect2 = L.HIDDEN.fallen_floor[0]
	for span in [[-200.0, WELL.position.x], [WELL.end.x, crack.position.x], [crack.end.x, SHAFT.position.x], [SHAFT.end.x, WIDTH + 200.0]]:
		_add_box(Rect2(span[0], FLOOR_Y, span[1] - span[0], SLAB))
	_add_box(Rect2(WELL.position.x, FLOOR_Y, WELL.size.x, 14), true)       # the landing over the well
	# upper storey and top: wing floors and ceilings, and the hall's galleries and top bridge
	for y in [LEVELS[1], LEVELS[2]]:
		_add_box(Rect2(400, y, HALL_X0 - 400, SLAB))
		_add_box(Rect2(HALL_X1, y, 8000 - HALL_X1, SLAB))
		_add_box(Rect2(HALL_X0, y, GALLERY_W, 14), true)
		_add_box(Rect2(HALL_X1 - GALLERY_W, y, GALLERY_W, 14), true)
	_add_box(Rect2(HALL_X0 + GALLERY_W, LEVELS[2], HALL_W - GALLERY_W * 2.0, 14), true)   # the top bridge
	# solid stone above the top storey outside the hall, leaving the hidden reading room
	var room: Rect2 = L.HIDDEN.top_reading_room[0]
	_add_box(Rect2(-200, top_rock, HALL_X0 + 200, LEVELS[2] - top_rock))
	_add_box(Rect2(room.end.x, top_rock, WIDTH + 200 - room.end.x, LEVELS[2] - top_rock))
	_add_box(Rect2(HALL_X1, top_rock, room.size.x, room.position.y - top_rock))
	# the archive: its floor, and stone beside it under the right-hand wings
	_add_box(Rect2(-200, LOWER_Y, SHAFT.position.x + 200, SLAB))
	_add_box(Rect2(SHAFT.end.x, LOWER_Y, HALL_X1 - SHAFT.end.x, SLAB))
	_add_box(Rect2(HALL_X1, FLOOR_Y + SLAB, 8000 - HALL_X1, LOWER_Y + SLAB - FLOOR_Y - SLAB))
	# the deep archive: stone to the left of its passage, and its floor
	_add_box(Rect2(-200, LOWER_Y + SLAB, DEEP_X0 + 200, DEEP_Y - LOWER_Y - SLAB))
	_add_box(Rect2(-200, DEEP_Y, WIDTH + 400, 400))

## The stairwell, the lift, the hidden places and the people's places.
func _build_parts() -> void:
	for c in WELL_CLIMB:
		var r := Rect2(WELL_COLUMNS[c[1]], c[0], WELL_LEDGE_W, 14)
		well_ledges.append(r)
		_add_box(r, true)
	var lift := Lift.new()
	lift.name = "Lift"
	lift.stops = [FLOOR_Y, LOWER_Y, DEEP_Y]
	lift.width = SHAFT.size.x
	lift.position = Vector2(SHAFT.get_center().x, 0)
	add_child(lift)
	var crack: Rect2 = L.HIDDEN.fallen_floor[0]
	var cf := CrackedFloor.new()
	cf.name = "CrackedFloor"
	cf.key = "fallen_floor"
	cf.size = Vector2(crack.size.x, SLAB)
	cf.position = crack.position
	add_child(cf)
	var room: Rect2 = L.HIDDEN.top_reading_room[0]
	var dw := DashWall.new()
	dw.name = "DashWall"
	dw.position = Vector2(room.position.x + 20.0, LEVELS[2])
	add_child(dw)
	var niche: Rect2 = L.HIDDEN.behind_index[0]
	var ls := LibrarySecret.new()
	ls.name = "BehindIndex"
	ls.key = "behind_index"
	ls.size = niche.size
	ls.position = Vector2(niche.position.x, FLOOR_Y)
	add_child(ls)
	var people := {
		"memory_scribe": ["ناسخة الذكريات", Color(0.72, 0.82, 0.95), false, "scribe"],
		"page_merchant": ["بائع الصفحات", Color(0.9, 0.75, 0.45), false, "merchant"],
		"lantern_bearer": ["حامل المصباح", Color(1.0, 0.82, 0.5), false, "bearer"],
		"last_knight": ["مكان الفارس الأخير", Color(0.75, 0.75, 0.78), true, "knight"],
	}
	for id in people:
		var p := LibraryPerson.new()
		p.name = String(id).to_pascal_case()
		p.title = people[id][0]
		p.colour = people[id][1]
		p.reserved = people[id][2]
		p.kind = people[id][3]
		var at: Array = L.PEOPLE[id]
		p.position = Vector2(at[1], L.storey_y(at[0]))
		add_child(p)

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
	_draw_below()
	# ground floor, a slab over the archive, with gaps for the well, the cracked stretch and the lift
	var crack: Rect2 = L.HIDDEN.fallen_floor[0]
	for span in [[-200.0, WELL.position.x], [WELL.end.x, crack.position.x], [crack.end.x, SHAFT.position.x], [SHAFT.end.x, WIDTH + 200.0]]:
		draw_rect(Rect2(span[0], FLOOR_Y, span[1] - span[0], SLAB), STONE_DARK)
		walk_edge(self, Rect2(span[0], FLOOR_Y, span[1] - span[0], 0))
	for i in int(WIDTH / 70.0) + 6:
		var x := -200.0 + i * 70.0 + (i % 3) * 11.0
		if (x > WELL.position.x - 8 and x < WELL.end.x + 8) or (x > SHAFT.position.x - 8 and x < SHAFT.end.x + 8) or (x > crack.position.x - 8 and x < crack.end.x + 8):
			continue
		draw_line(Vector2(x, FLOOR_Y + 6), Vector2(x - 8, FLOOR_Y + 34), Color(0, 0, 0, 0.35), 1.5)
	# the landing over the well: planks, with a mark pointing down
	draw_rect(Rect2(WELL.position.x, FLOOR_Y, WELL.size.x, 14), WOOD)
	walk_edge(self, WELL)
	for k in 9:
		draw_line(Vector2(WELL.position.x + 8 + k * 30.0, FLOOR_Y + 2), Vector2(WELL.position.x + 8 + k * 30.0, FLOOR_Y + 12), WOOD.darkened(0.4), 2.0)
	var mx := WELL.get_center().x
	draw_colored_polygon(PackedVector2Array([Vector2(mx - 10, FLOOR_Y - 26), Vector2(mx + 10, FLOOR_Y - 26), Vector2(mx, FLOOR_Y - 10)]), GOLD * Color(1, 1, 1, 0.5))
	# bookshelves (tops are the platforms)
	for i in SHELVES.size():
		var s: Array = SHELVES[i]
		draw_rect(Rect2(s[0], s[2], s[1] - s[0], FLOOR_Y - s[2]), WOOD.darkened(0.35))
		draw_rect(Rect2(s[0] - 6, s[2], s[1] - s[0] + 12, 14), WOOD)
		walk_edge(self, Rect2(s[0] - 6, s[2], s[1] - s[0] + 12, 0))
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
	_draw_stall()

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
	# walls between the hall and its wings: solid stone, open where a door or the hidden room is
	var dh := WingSection.DOOR_H
	var room: Rect2 = L.HIDDEN.top_reading_room[0]
	var walls := {
		HALL_X0 - 30.0: [[TOP_Y, LEVELS[1] - dh], [LEVELS[1], FLOOR_Y - dh], [FLOOR_Y + SLAB, LOWER_Y - dh]],
		HALL_X1 - 30.0: [[TOP_Y, room.position.y], [LEVELS[2], LEVELS[1] - dh], [LEVELS[1], FLOOR_Y - dh], [FLOOR_Y + SLAB, LOWER_Y], [LOWER_Y + SLAB, DEEP_Y - dh]],
	}
	for x in walls:
		for seg in walls[x]:
			draw_rect(Rect2(x, seg[0], 60, seg[1] - seg[0]), STONE)
			draw_rect(Rect2(x + 52, seg[0], 8, seg[1] - seg[0]), STONE.lightened(0.08))
	# storey slabs seen edge on across the wings' mouths
	for l in [1, 2]:
		var y: float = LEVELS[l]
		for r in [Rect2(HALL_X0 - 30, y, 30 + GALLERY_W, SLAB), Rect2(HALL_X1 - GALLERY_W, y, GALLERY_W + 30, SLAB)]:
			draw_rect(r, STONE_DARK)
			walk_edge(self, r)

## Solid stone, the archive hall and the deep archive's passage.
func _draw_below() -> void:
	var rock := Color(0.07, 0.06, 0.055)
	var room: Rect2 = L.HIDDEN.top_reading_room[0]
	var rocks := [
		Rect2(-200, TOP_Y - 300, HALL_X0 + 200, LEVELS[2] - TOP_Y + 300),
		Rect2(room.end.x, TOP_Y - 300, WIDTH + 200 - room.end.x, LEVELS[2] - TOP_Y + 300),
		Rect2(HALL_X1, TOP_Y - 300, room.size.x, room.position.y - TOP_Y + 300),
		Rect2(HALL_X1, FLOOR_Y + SLAB, 8000 - HALL_X1, LOWER_Y + SLAB - FLOOR_Y - SLAB),
		Rect2(-200, LOWER_Y + SLAB, DEEP_X0 + 200, DEEP_Y - LOWER_Y - SLAB),
		Rect2(-200, DEEP_Y, WIDTH + 400, 400),
	]
	for r: Rect2 in rocks:
		draw_rect(r, rock)
		var k := 0
		var y := r.position.y + 30.0
		while y < r.end.y:
			var x := r.position.x + fmod(k * 97.0, 140.0)
			while x < r.end.x - 60.0:
				draw_line(Vector2(x, y), Vector2(x + 50.0, y), rock.lightened(0.06), 2.0)
				x += 140.0
			y += 46.0
			k += 1
	# the hidden reading room behind its wall of pages
	draw_rect(room, Color(0.1, 0.085, 0.07))
	# the archive hall: cold, orderly, long low shelves and reading tables
	var arch := Rect2(HALL_X0, FLOOR_Y + SLAB, HALL_W, LOWER_Y - FLOOR_Y - SLAB)
	draw_rect(arch, Color(0.06, 0.07, 0.085))
	for row in 3:
		var y := FLOOR_Y + SLAB + 90.0 + row * 130.0
		draw_rect(Rect2(HALL_X0 + 340, y, HALL_W - 700, 8), Color(0.16, 0.17, 0.2))
		var x := HALL_X0 + 350.0
		var i := 0
		while x < HALL_X1 - 370.0:
			var bw := 7.0 + fmod(x * 0.31 + row, 7.0)
			var c := Color(0.2, 0.24, 0.32).lerp(Color(0.5, 0.55, 0.62), fmod(i * 0.37, 1.0) * 0.5)
			draw_rect(Rect2(x, y - 36.0, bw, 36.0), c)
			x += bw + 2.0
			i += 1
	_draw_archive_furniture()
	for tx in [HALL_X0 + 700.0, HALL_X0 + 1300.0, HALL_X0 + 1800.0]:
		draw_rect(Rect2(tx, LOWER_Y - 46.0, 160, 8), Color(0.2, 0.17, 0.14))
		draw_rect(Rect2(tx + 10, LOWER_Y - 38.0, 8, 38), Color(0.15, 0.12, 0.1))
		draw_rect(Rect2(tx + 142, LOWER_Y - 38.0, 8, 38), Color(0.15, 0.12, 0.1))
	draw_rect(Rect2(-200, LOWER_Y, SHAFT.position.x + 200, SLAB), STONE_DARK)
	draw_rect(Rect2(SHAFT.end.x, LOWER_Y, HALL_X1 - SHAFT.end.x, SLAB), STONE_DARK)
	walk_edge(self, Rect2(-200, LOWER_Y, SHAFT.position.x + 200, 0))
	walk_edge(self, Rect2(SHAFT.end.x, LOWER_Y, HALL_X1 - SHAFT.end.x, 0))
	# the well's winding stair
	draw_rect(WELL.grow_individual(0, -SLAB, 0, 0), Color(0.045, 0.045, 0.05))
	for k in 12:   # its courses of stone
		for j in 4:
			var sx := WELL.position.x + 6.0 + j * 65.0 + (k % 2) * 22.0
			draw_rect(Rect2(sx, WELL.position.y + SLAB + 8.0 + k * 43.0, minf(56.0, WELL.end.x - sx - 4.0), 36), Color(0.075, 0.075, 0.085))
	for r: Rect2 in well_ledges:
		draw_rect(r, STONE)
		walk_edge(self, r)
	# the deep archive's passage: almost black
	draw_rect(Rect2(DEEP_X0, LOWER_Y + SLAB, HALL_X1 - DEEP_X0, DEEP_Y - LOWER_Y - SLAB), Color(0.02, 0.02, 0.025))
	walk_edge(self, Rect2(DEEP_X0, DEEP_Y, 8000 - DEEP_X0, 0))

## The page merchant's stall: a counter with pages laid out, and a lamp hung from a crooked post.
func _draw_stall() -> void:
	var mx: float = L.PEOPLE.page_merchant[1]
	var y := L.storey_y(L.PEOPLE.page_merchant[0])
	draw_rect(Rect2(mx - 104, y - 42, 70, 42), Color(0.22, 0.16, 0.1))
	for k in 4:
		draw_line(Vector2(mx - 100 + k * 20.0, y - 32), Vector2(mx - 100 + k * 20.0, y - 2), Color(0.15, 0.1, 0.065), 2.0)
	draw_rect(Rect2(mx - 110, y - 48, 82, 7), Color(0.34, 0.25, 0.15))
	for k in 3:
		draw_rect(Rect2(mx - 104 + k * 24.0, y - 51.0 - k % 2 * 3.0, 18, 3.0 + k % 2 * 3.0), Color(0.72, 0.67, 0.57))
	draw_polyline(PackedVector2Array([Vector2(mx - 114, y), Vector2(mx - 112, y - 112), Vector2(mx - 88, y - 120), Vector2(mx - 76, y - 112)]), Color(0.25, 0.18, 0.11), 3.5)
	draw_circle(Vector2(mx - 76, y - 102), 26.0, Color(1.0, 0.75, 0.4, 0.12))
	draw_circle(Vector2(mx - 76, y - 102), 5.0, Color(1.0, 0.8, 0.5))

## What the archive is furnished with: stone piers and arches between the stacks, ladders, hanging
## lamps, and books and papers left on the reading tables.
func _draw_archive_furniture() -> void:
	var pier := Color(0.11, 0.12, 0.145)
	var top := FLOOR_Y + SLAB
	for i in 6:
		var x := HALL_X0 + 330.0 + i * 340.0
		draw_rect(Rect2(x, top, 26, LOWER_Y - top), pier)
		draw_rect(Rect2(x + 20, top, 6, LOWER_Y - top), pier.lightened(0.08))
		draw_rect(Rect2(x - 8, LOWER_Y - 22, 42, 22), pier.lightened(0.04))
		draw_rect(Rect2(x - 8, top + 74, 42, 10), pier.lightened(0.06))
		if i < 5:
			draw_arc(Vector2(x + 183, top + 160), 172.0, PI * 1.16, PI * 1.84, 24, pier, 12.0)
	for x in [HALL_X0 + 560.0, HALL_X0 + 1560.0]:
		for side in [0.0, 26.0]:
			draw_line(Vector2(x + side, LOWER_Y), Vector2(x + 34 + side, top + 70), Color(0.3, 0.22, 0.14), 4.0)
		for k in 15:
			var t := (k + 0.5) / 15.0
			var p := Vector2(x + 34.0 * t, lerpf(LOWER_Y, top + 70, t))
			draw_line(p, p + Vector2(26, 0), Color(0.25, 0.18, 0.11), 3.0)
	for x in ARCHIVE_LAMPS:
		draw_line(Vector2(x, top), Vector2(x, LAMP_Y - 16), Color(0.05, 0.05, 0.055), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 7, LAMP_Y - 18), Vector2(x + 7, LAMP_Y - 18), Vector2(x + 22, LAMP_Y - 2), Vector2(x - 22, LAMP_Y - 2)]), Color(0.17, 0.13, 0.09))
		draw_circle(Vector2(x, LAMP_Y), 6.0, Color(1.0, 0.86, 0.6))
	for tx in [HALL_X0 + 700.0, HALL_X0 + 1300.0, HALL_X0 + 1800.0]:
		for k in 4:
			draw_rect(Rect2(tx + 14 + (k % 2) * 4.0, LOWER_Y - 53.0 - k * 7.0, 38.0 - k * 3.0, 6), Color.from_hsv(0.03 + k * 0.17, 0.35, 0.34))
		draw_colored_polygon(PackedVector2Array([Vector2(tx + 84, LOWER_Y - 48), Vector2(tx + 108, LOWER_Y - 54), Vector2(tx + 132, LOWER_Y - 48)]), Color(0.72, 0.68, 0.6))

func _draw_stairs() -> void:
	# each ledge is a stone bracket set into a slim column of stacked books
	for r: Rect2 in ledges:
		draw_rect(Rect2(r.position + Vector2(10, 14), Vector2(r.size.x - 20, 22)), WOOD.darkened(0.45))
		for k in 7:
			var bx := r.position.x + 14.0 + k * 13.0
			draw_rect(Rect2(bx, r.position.y + 15, 10, 18), Color.from_hsv(0.03 + 0.01 * k, 0.4, 0.22))
		draw_rect(Rect2(r.position - Vector2(4, 0), Vector2(r.size.x + 8, 14)), STONE)
		walk_edge(self, r.grow_individual(4, 0, 4, 0))
		draw_line(r.position + Vector2(r.size.x * 0.5, 36), r.position + Vector2(r.size.x * 0.5, 64), Color(0, 0, 0, 0.5), 3.0)

func _draw_galleries() -> void:
	# the top bridge across the hall, hung from the dome
	var b := Rect2(HALL_X0 + GALLERY_W, LEVELS[2], HALL_W - GALLERY_W * 2.0, 14)
	for k in 5:
		var hx := b.position.x + 120.0 + k * 240.0
		draw_line(Vector2(hx, b.position.y), Vector2(hx, TOP_Y + 200.0), STONE.darkened(0.3), 3.0)
	draw_rect(Rect2(b.position, Vector2(b.size.x, 24)), STONE_DARK)
	for k in 13:
		draw_rect(Rect2(b.position.x + 20 + k * 96.0, b.position.y + 24, 28, 12), STONE_DARK.darkened(0.2))
	walk_edge(self, b)
	# the near galleries of the upper storeys, with a balustrade along the open edge
	for l in [1, 2]:
		var y: float = LEVELS[l]
		for side in [-1, 1]:
			var x0: float = HALL_X0 if side < 0 else HALL_X1 - GALLERY_W
			draw_rect(Rect2(x0, y, GALLERY_W, 30), STONE_DARK)
			walk_edge(self, Rect2(x0, y, GALLERY_W, 0))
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
