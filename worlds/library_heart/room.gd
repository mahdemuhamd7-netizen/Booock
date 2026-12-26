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
const WINDOWS := [CENTER_X - 560.0, CENTER_X, CENTER_X + 560.0]   # the great windows of the far wall
const WINDOW_FOOT := -600.0

var wings := {}           # id -> WingSection
var ledges: Array = []    # Rect2 of every stair ledge, both sides
var well_ledges: Array = []   # ledges inside the well down to the archive
var _spines: Array = []   # per shelf: list of [rect, colour, faded]
var _rings: Array = []    # book spines on the far curve of the hall: [rect, colour]
var _font: Font

func _ready() -> void:
	_font = load("res://resources/fonts/text_bold.tres")
	_make_chunks()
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
	var astral := AstralIndex.new()
	astral.name = "AstralIndex"
	astral.position = L.ASTRAL_INDEX
	add_child(astral)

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

## The same place as a short id, for its sound and its air: hall, archive, deep, wing1 to wing6.
func zone_at(p: Vector2) -> String:
	for id in wings:
		if wings[id].contains(p):
			return "wing%d" % id
	if p.y > LOWER_Y + 40.0:
		return "deep"
	return "archive" if p.y > FLOOR_Y + 40.0 else "hall"

## The open air of that place, without the rock and floors around it.
func space_of(zone: String) -> Rect2:
	match zone:
		"hall": return Rect2(HALL_X0 + 30.0, TOP_Y + 60.0, HALL_W - 60.0, FLOOR_Y - TOP_Y - 60.0)
		"archive": return Rect2(HALL_X0 + 30.0, FLOOR_Y + SLAB, HALL_W - 60.0, LOWER_Y - FLOOR_Y - SLAB)
		"deep": return Rect2(DEEP_X0, LOWER_Y + SLAB, HALL_X1 - DEEP_X0, DEEP_Y - LOWER_Y - SLAB)
	var w: WingSection = wings[int(zone.trim_prefix("wing"))]
	var r := w.span(0.0, WingSection.LENGTH, -w.height, w.height)
	r.position += w.global_position
	return r

## How far the camera stands back there: wider in the hall, close in the wings.
func zoom_at(p: Vector2) -> float:
	for id in wings:
		if wings[id].contains(p):
			return L.ZOOM.wing
	if p.y > LOWER_Y + 40.0:
		return L.ZOOM.wing
	if p.y > FLOOR_Y + 40.0:
		return L.ZOOM.archive
	# by the stone index it steps back, so the whole of it and the Astral Index fit
	var at_index := smoothstep(650.0, 250.0, absf(p.x - INDEX_X)) if level_of(p.y) == 0 else 0.0
	return lerpf(L.ZOOM.hall, L.ZOOM.index, at_index)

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
## Near the stone index the camera lifts its eyes, so the Astral Index above is in the picture.
func look_at_from(p: Vector2) -> Vector2:
	var dx := absf(p.x - INDEX_X)
	if level_of(p.y) != 0 or dx > 650.0:
		return Vector2.ZERO
	return Vector2(0, -150.0 * smoothstep(650.0, 250.0, dx))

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
	var walls := hall_walls()
	for x in walls:
		for seg in walls[x]:
			_add_box(Rect2(x, seg[0], 60, seg[1] - seg[0]))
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
		p.roam = L.ROAM.get(id, Vector2.ZERO)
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
				var behind_window := false
				if l == 2:
					for wx in WINDOWS:
						if absf(x - wx) < 115.0:
							behind_window = true
				if behind_window:
					x += w + 1.0
					continue
				if rng.randf() < 0.08:
					c = Color(0.62, 0.6, 0.56)   # a pale, emptied spine
				_rings.append([Rect2(x, base - h, w, h), c])
				x += w + rng.randf_range(0.5, 2.5)

## The stone between the hall and its wings, by its left x: spans of [top, bottom], open at each door
## and at the hidden reading room. Drawn by the hall and solid too, so nothing slips through above a door.
static func hall_walls() -> Dictionary:
	var dh := WingSection.DOOR_H
	var room: Rect2 = L.HIDDEN.top_reading_room[0]
	return {
		HALL_X0 - 30.0: [[TOP_Y, LEVELS[1] - dh], [LEVELS[1], FLOOR_Y - dh], [FLOOR_Y + SLAB, LOWER_Y - dh]],
		HALL_X1 - 30.0: [[TOP_Y, room.position.y], [LEVELS[2], LEVELS[1] - dh], [LEVELS[1], FLOOR_Y - dh], [FLOOR_Y + SLAB, LOWER_Y], [LOWER_Y + SLAB, DEEP_Y - dh]],
	}

## The room's own drawing is still, so it is painted once into tiles (Chunk) instead of one huge item:
## a light then only redraws the tiles it touches, and tiles off screen are skipped. That was the stutter.
func _paint() -> void:
	_draw_hall_shell()
	_draw_below()
	# ground floor, a slab over the archive, with gaps for the well, the cracked stretch and the lift
	var crack: Rect2 = L.HIDDEN.fallen_floor[0]
	for span in [[-200.0, WELL.position.x], [WELL.end.x, crack.position.x], [crack.end.x, SHAFT.position.x], [SHAFT.end.x, WIDTH + 200.0]]:
		_rect(Rect2(span[0], FLOOR_Y, span[1] - span[0], SLAB), STONE_DARK)
		_edge(Rect2(span[0], FLOOR_Y, span[1] - span[0], 0))
	for i in int(WIDTH / 70.0) + 6:
		var x := -200.0 + i * 70.0 + (i % 3) * 11.0
		if (x > WELL.position.x - 8 and x < WELL.end.x + 8) or (x > SHAFT.position.x - 8 and x < SHAFT.end.x + 8) or (x > crack.position.x - 8 and x < crack.end.x + 8):
			continue
		_line(Vector2(x, FLOOR_Y + 6), Vector2(x - 8, FLOOR_Y + 34), Color(0, 0, 0, 0.35), 1.5)
	# the landing over the well: planks, with a mark pointing down
	_rect(Rect2(WELL.position.x, FLOOR_Y, WELL.size.x, 14), WOOD)
	_edge(WELL)
	for k in 9:
		_line(Vector2(WELL.position.x + 8 + k * 30.0, FLOOR_Y + 2), Vector2(WELL.position.x + 8 + k * 30.0, FLOOR_Y + 12), WOOD.darkened(0.4), 2.0)
	var mx := WELL.get_center().x
	_poly(PackedVector2Array([Vector2(mx - 10, FLOOR_Y - 26), Vector2(mx + 10, FLOOR_Y - 26), Vector2(mx, FLOOR_Y - 10)]), GOLD * Color(1, 1, 1, 0.5))
	# bookshelves (tops are the platforms)
	for i in SHELVES.size():
		var s: Array = SHELVES[i]
		_rect(Rect2(s[0], s[2], s[1] - s[0], FLOOR_Y - s[2]), WOOD.darkened(0.35))
		_rect(Rect2(s[0] - 6, s[2], s[1] - s[0] + 12, 14), WOOD)
		_edge(Rect2(s[0] - 6, s[2], s[1] - s[0] + 12, 0))
		_rect(Rect2(s[0], s[2], 8, FLOOR_Y - s[2]), WOOD)
		_rect(Rect2(s[1] - 8, s[2], 8, FLOOR_Y - s[2]), WOOD)
		for sp in _spines[i]:
			var r: Rect2 = sp[0]
			if sp[2]:
				# a spine the Blankness has touched: pale, unreadable
				_rect(r, Color(0.86, 0.84, 0.8, 0.8))
			else:
				_rect(r, sp[1])
				_line(r.position + Vector2(1, 5), r.position + Vector2(r.size.x - 1, 5), GOLD.darkened(0.55), 1.0)
	# the stone index on its plinth (its carved names glow in IndexGlow)
	_rect(Rect2(INDEX_X - 170, FLOOR_Y - 40, 340, 40), STONE)
	_rect(Rect2(INDEX_X - 150, FLOOR_Y - 52, 300, 14), STONE.lightened(0.05))
	var slab := PackedVector2Array([
		Vector2(INDEX_X - 130, FLOOR_Y - 52), Vector2(INDEX_X - 122, 270), Vector2(INDEX_X - 60, 236),
		Vector2(INDEX_X + 60, 236), Vector2(INDEX_X + 122, 270), Vector2(INDEX_X + 130, FLOOR_Y - 52),
	])
	_poly(slab, STONE)
	_pline(slab, Color(0, 0, 0, 0.6), 3.0)
	_draw_stairs()
	_draw_galleries()
	_draw_bridge()
	_draw_stall()
	_draw_corners()
	_draw_details()

## Far wall, curved bands of books, the dome and the great door frames of the six wings.
func _draw_hall_shell() -> void:
	# far wall of the round hall, darkest at the top
	_rect(Rect2(HALL_X0, TOP_Y, HALL_W, LEVELS[2] - TOP_Y), Color(0.05, 0.043, 0.037))
	for wx in WINDOWS:
		_window(wx, 190.0 if wx == CENTER_X else 150.0)
	for l in 3:
		var y: float = LEVELS[l]
		# the far gallery rim of this storey, bowing away
		var rim := PackedVector2Array()
		for k in 41:
			var x := HALL_X0 + HALL_W * k / 40.0
			rim.append(Vector2(x, ring_y(y, x)))
		_pline(rim, STONE.darkened(0.25), 5.0)
		for k in range(2, 40, 2):
			var x := HALL_X0 + HALL_W * k / 40.0
			var ry := ring_y(y, x)
			_line(Vector2(x, ry), Vector2(x, ry - 26.0), STONE.darkened(0.4), 2.0)
		_pline(rim + PackedVector2Array(), STONE.darkened(0.25), 2.0)
	for sp in _rings:
		_rect(sp[0], sp[1])
	# the dome: ribs rising from the top storey's walls to a round opening of light
	var crown := Vector2(CENTER_X, TOP_Y + 40.0)
	var spring := LEVELS[2] - 300.0
	var dome := PackedVector2Array()
	for k in 33:
		var a := PI + PI * k / 32.0
		dome.append(Vector2(CENTER_X + cos(a) * HALL_W * 0.5, spring + sin(a) * (spring - crown.y)))
	_pline(dome, STONE.darkened(0.1), 10.0)
	for k in range(1, 12):
		var a := PI + PI * k / 12.0
		var foot := Vector2(CENTER_X + cos(a) * HALL_W * 0.5, spring + sin(a) * (spring - crown.y))
		_line(foot, crown + (foot - crown).normalized() * 70.0, STONE.darkened(0.3), 4.0)
	_circle(crown, 70.0, Color(0.25, 0.2, 0.15))
	_arcd(crown, 70.0, 0.0, TAU, 40, STONE.lightened(0.1), 5.0)
	_circle(crown, 56.0, GOLD * Color(1, 1, 1, 0.35))
	_circle(crown, 36.0, Color(1.0, 0.93, 0.8, 0.5))
	# a gold star of eight points set round the opening
	for k in 16:
		var a := k * TAU / 16.0
		var len := 104.0 if k % 2 == 0 else 86.0
		_line(crown + Vector2(cos(a), sin(a)) * 74.0, crown + Vector2(cos(a), sin(a)) * len, GOLD.darkened(0.35), 4.0 if k % 2 == 0 else 2.0)
	_arcd(crown, 104.0, 0.0, TAU, 48, GOLD.darkened(0.55), 2.0)
	# walls between the hall and its wings: solid stone, open where a door or the hidden room is
	var walls := hall_walls()
	for x in walls:
		for seg in walls[x]:
			_rect(Rect2(x, seg[0], 60, seg[1] - seg[0]), STONE)
			_rect(Rect2(x + 52, seg[0], 8, seg[1] - seg[0]), STONE.lightened(0.08))
			_column_trim(x, seg[0], seg[1])
	# storey slabs seen edge on across the wings' mouths
	for l in [1, 2]:
		var y: float = LEVELS[l]
		for r in [Rect2(HALL_X0 - 30, y, 30 + GALLERY_W, SLAB), Rect2(HALL_X1 - GALLERY_W, y, GALLERY_W + 30, SLAB)]:
			_rect(r, STONE_DARK)
			_edge(r)
			_rect(Rect2(r.position.x, r.end.y - 6, r.size.x, 2), GOLD.darkened(0.55))
			var mx: float = r.position.x + 40.0
			while mx < r.end.x - 20.0:
				_rect(Rect2(mx, r.position.y + 14, 10, 10), GOLD.darkened(0.6))
				mx += 80.0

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
		_rect(r, rock)
		var k := 0
		var y := r.position.y + 30.0
		while y < r.end.y:
			var x := r.position.x + fmod(k * 97.0, 140.0)
			while x < r.end.x - 60.0:
				_line(Vector2(x, y), Vector2(x + 50.0, y), rock.lightened(0.06), 2.0)
				x += 140.0
			y += 46.0
			k += 1
	# the hidden reading room behind its wall of pages
	_rect(room, Color(0.1, 0.085, 0.07))
	# the archive hall: cold, orderly, long low shelves and reading tables
	var arch := Rect2(HALL_X0, FLOOR_Y + SLAB, HALL_W, LOWER_Y - FLOOR_Y - SLAB)
	_rect(arch, Color(0.06, 0.07, 0.085))
	for row in 3:
		var y := FLOOR_Y + SLAB + 90.0 + row * 130.0
		_rect(Rect2(HALL_X0 + 340, y, HALL_W - 700, 8), Color(0.16, 0.17, 0.2))
		var x := HALL_X0 + 350.0
		var i := 0
		while x < HALL_X1 - 370.0:
			var bw := 7.0 + fmod(x * 0.31 + row, 7.0)
			var c := Color(0.2, 0.24, 0.32).lerp(Color(0.5, 0.55, 0.62), fmod(i * 0.37, 1.0) * 0.5)
			_rect(Rect2(x, y - 36.0, bw, 36.0), c)
			x += bw + 2.0
			i += 1
	_draw_archive_furniture()
	for tx in [HALL_X0 + 700.0, HALL_X0 + 1300.0, HALL_X0 + 1800.0]:
		_rect(Rect2(tx, LOWER_Y - 46.0, 160, 8), Color(0.2, 0.17, 0.14))
		_rect(Rect2(tx + 10, LOWER_Y - 38.0, 8, 38), Color(0.15, 0.12, 0.1))
		_rect(Rect2(tx + 142, LOWER_Y - 38.0, 8, 38), Color(0.15, 0.12, 0.1))
	_rect(Rect2(-200, LOWER_Y, SHAFT.position.x + 200, SLAB), STONE_DARK)
	_rect(Rect2(SHAFT.end.x, LOWER_Y, HALL_X1 - SHAFT.end.x, SLAB), STONE_DARK)
	_edge(Rect2(-200, LOWER_Y, SHAFT.position.x + 200, 0))
	_edge(Rect2(SHAFT.end.x, LOWER_Y, HALL_X1 - SHAFT.end.x, 0))
	# the well's winding stair
	_rect(WELL.grow_individual(0, -SLAB, 0, 0), Color(0.045, 0.045, 0.05))
	for k in 12:   # its courses of stone
		for j in 4:
			var sx := WELL.position.x + 6.0 + j * 65.0 + (k % 2) * 22.0
			_rect(Rect2(sx, WELL.position.y + SLAB + 8.0 + k * 43.0, minf(56.0, WELL.end.x - sx - 4.0), 36), Color(0.075, 0.075, 0.085))
	for r: Rect2 in well_ledges:
		_rect(r, STONE)
		_edge(r)
	# the deep archive's passage: almost black
	_rect(Rect2(DEEP_X0, LOWER_Y + SLAB, HALL_X1 - DEEP_X0, DEEP_Y - LOWER_Y - SLAB), Color(0.02, 0.02, 0.025))
	# its walls fade into the dark instead of stopping on a hard edge, with faint courses of stone
	var deep_top := LOWER_Y + SLAB
	for k in 6:
		var a := 0.5 - k * 0.08
		_rect(Rect2(DEEP_X0 + k * 14.0, deep_top, 14, DEEP_Y - deep_top), Color(0.07, 0.06, 0.055, a))
	var cy := deep_top + 40.0
	while cy < DEEP_Y - 20.0:
		_rect(Rect2(DEEP_X0 + 90.0, cy, HALL_X1 - DEEP_X0 - 120.0, 2), Color(0.06, 0.055, 0.06, 0.6))
		cy += 64.0
	_edge(Rect2(DEEP_X0, DEEP_Y, 8000 - DEEP_X0, 0))

## The page merchant's stall: a counter with pages laid out, and a lamp hung from a crooked post.
func _draw_stall() -> void:
	var mx: float = L.PEOPLE.page_merchant[1]
	var y := L.storey_y(L.PEOPLE.page_merchant[0])
	_rect(Rect2(mx - 104, y - 42, 70, 42), Color(0.22, 0.16, 0.1))
	for k in 4:
		_line(Vector2(mx - 100 + k * 20.0, y - 32), Vector2(mx - 100 + k * 20.0, y - 2), Color(0.15, 0.1, 0.065), 2.0)
	_rect(Rect2(mx - 110, y - 48, 82, 7), Color(0.34, 0.25, 0.15))
	for k in 3:
		_rect(Rect2(mx - 104 + k * 24.0, y - 51.0 - k % 2 * 3.0, 18, 3.0 + k % 2 * 3.0), Color(0.72, 0.67, 0.57))
	_pline(PackedVector2Array([Vector2(mx - 114, y), Vector2(mx - 112, y - 112), Vector2(mx - 88, y - 120), Vector2(mx - 76, y - 112)]), Color(0.25, 0.18, 0.11), 3.5)
	_glow(Vector2(mx - 76, y - 102), 60.0, Color(1.0, 0.75, 0.4, 0.5))
	_circle(Vector2(mx - 76, y - 102), 5.0, Color(1.0, 0.8, 0.5))

## A corner of their own for the others: the scribe's pages hung to dry, the bearer's camp of spent
## lanterns, and the knight's place under a banner, with candles somebody keeps lit.
func _draw_corners() -> void:
	var sx: float = L.PEOPLE.memory_scribe[1]
	var line_y := LOWER_Y - 167.0
	var cord := PackedVector2Array()
	for k in 9:
		cord.append(Vector2(sx - 58 + k * 28.0, line_y + sin(k / 8.0 * PI) * 5.0))
	_pline(cord, Color(0.34, 0.3, 0.26), 1.4)
	for k in range(1, 8):
		var at := cord[k]
		var lean := sin(k * 2.7) * 2.0
		_poly(PackedVector2Array([at + Vector2(-7, 0), at + Vector2(7, 0), at + Vector2(7 + lean, 15), at + Vector2(-7 + lean, 15)]), Color(0.76, 0.73, 0.66).darkened(0.12 * (k % 3)))
		for j in 3:
			_line(at + Vector2(-4 + lean * 0.4, 4 + j * 3.6), at + Vector2(3 - (k + j) % 3 + lean * 0.4, 4 + j * 3.6), Color(0.24, 0.25, 0.42), 1.0)
	var bx: float = L.PEOPLE.lantern_bearer[1] - 190.0
	_rect(Rect2(bx - 24, DEEP_Y - 30, 48, 30), Color(0.17, 0.125, 0.085))
	for k in 3:
		_line(Vector2(bx - 24, DEEP_Y - 23 + k * 9.0), Vector2(bx + 24, DEEP_Y - 23 + k * 9.0), Color(0.1, 0.07, 0.05), 1.5)
	_poly(PackedVector2Array([Vector2(bx - 28, DEEP_Y - 34), Vector2(bx + 20, DEEP_Y - 35), Vector2(bx + 27, DEEP_Y - 14), Vector2(bx + 14, DEEP_Y - 18), Vector2(bx + 2, DEEP_Y - 12), Vector2(bx - 12, DEEP_Y - 19), Vector2(bx - 26, DEEP_Y - 13)]), Color(0.3, 0.16, 0.12))
	for l in [[-12.0, -35.0, true], [40.0, 0.0, false], [58.0, 0.0, false]]:
		_spent_lantern(Vector2(bx + l[0], DEEP_Y + l[1]), l[2])
	var kx: float = L.PEOPLE.last_knight[1]
	for side in [-1, 1]:   # either side of the window behind him
		_banner(Vector2(kx + side * 210.0, LEVELS[2] - 325.0), 170.0)
	for c in [[-62.0, 15.0], [-50.0, 8.0], [-74.0, 10.0], [58.0, 13.0], [70.0, 7.0], [82.0, 17.0]]:
		_candle(Vector2(kx + c[0], LEVELS[2]), c[1])

func _spent_lantern(p: Vector2, lit: bool) -> void:
	var iron := Color(0.21, 0.17, 0.13)
	if lit:
		_glow(p - Vector2(0, 8), 46.0, Color(1.0, 0.72, 0.4, 0.5))
	_rect(Rect2(p.x - 5, p.y - 14, 10, 12), Color(1.0, 0.78, 0.45, 0.8) if lit else Color(0.09, 0.09, 0.1))
	_rect(Rect2(p.x - 7, p.y - 2.5, 14, 2.5), iron)
	_poly(PackedVector2Array([p + Vector2(-7, -14), p + Vector2(0, -20), p + Vector2(7, -14)]), iron)
	for x in [-5.0, 0.0, 5.0]:
		_line(p + Vector2(x, -14), p + Vector2(x, -2), iron, 1.2)

## What the archive is furnished with: stone piers and arches between the stacks, ladders, hanging
## lamps, and books and papers left on the reading tables.
func _draw_archive_furniture() -> void:
	var pier := Color(0.11, 0.12, 0.145)
	var top := FLOOR_Y + SLAB
	for i in 6:
		var x := HALL_X0 + 330.0 + i * 340.0
		_rect(Rect2(x, top, 26, LOWER_Y - top), pier)
		_rect(Rect2(x + 20, top, 6, LOWER_Y - top), pier.lightened(0.08))
		_rect(Rect2(x - 8, LOWER_Y - 22, 42, 22), pier.lightened(0.04))
		_rect(Rect2(x - 8, top + 74, 42, 10), pier.lightened(0.06))
		for row in 3:   # brass labels for the rows
			_rect(Rect2(x + 4, top + 106.0 + row * 130.0, 18, 9), Color(0.55, 0.42, 0.22))
		if i < 5:
			_arcd(Vector2(x + 183, top + 160), 172.0, PI * 1.16, PI * 1.84, 24, pier, 12.0)
	for x in [HALL_X0 + 880.0, HALL_X0 + 1560.0]:   # clear of the scribe's walk from the drawers to the table
		for side in [0.0, 26.0]:
			_line(Vector2(x + side, LOWER_Y), Vector2(x + 34 + side, top + 70), Color(0.3, 0.22, 0.14), 4.0)
		for k in 15:
			var t := (k + 0.5) / 15.0
			var p := Vector2(x + 34.0 * t, lerpf(LOWER_Y, top + 70, t))
			_line(p, p + Vector2(26, 0), Color(0.25, 0.18, 0.11), 3.0)
	for x in ARCHIVE_LAMPS:
		_line(Vector2(x, top), Vector2(x, LAMP_Y - 16), Color(0.05, 0.05, 0.055), 2.0)
		_poly(PackedVector2Array([Vector2(x - 7, LAMP_Y - 18), Vector2(x + 7, LAMP_Y - 18), Vector2(x + 22, LAMP_Y - 2), Vector2(x - 22, LAMP_Y - 2)]), Color(0.17, 0.13, 0.09))
		_circle(Vector2(x, LAMP_Y), 6.0, Color(1.0, 0.86, 0.6))
	for tx in [HALL_X0 + 700.0, HALL_X0 + 1300.0, HALL_X0 + 1800.0]:
		for k in 4:
			_rect(Rect2(tx + 14 + (k % 2) * 4.0, LOWER_Y - 53.0 - k * 7.0, 38.0 - k * 3.0, 6), Color.from_hsv(0.03 + k * 0.17, 0.35, 0.34))

func _draw_stairs() -> void:
	# each ledge is a stone bracket set into a slim column of stacked books
	for r: Rect2 in ledges:
		_rect(Rect2(r.position + Vector2(10, 14), Vector2(r.size.x - 20, 22)), WOOD.darkened(0.45))
		for k in 7:
			var bx := r.position.x + 14.0 + k * 13.0
			_rect(Rect2(bx, r.position.y + 15, 10, 18), Color.from_hsv(0.03 + 0.01 * k, 0.4, 0.22))
		_rect(Rect2(r.position - Vector2(4, 0), Vector2(r.size.x + 8, 14)), STONE)
		_edge(r.grow_individual(4, 0, 4, 0))
		_line(r.position + Vector2(r.size.x * 0.5, 36), r.position + Vector2(r.size.x * 0.5, 64), Color(0, 0, 0, 0.5), 3.0)

## The narrow bridge across the hall under the dome: planks on iron hangers, a thin rail, gold trim.
func _draw_bridge() -> void:
	var y: float = LEVELS[2]
	var x0 := HALL_X0 + GALLERY_W
	var x1 := HALL_X1 - GALLERY_W
	var iron := Color(0.09, 0.08, 0.07)
	var hx := x0 + 100.0
	while hx < x1:
		_line(Vector2(hx, y), Vector2(hx, y - 560.0), iron, 3.0)
		hx += 300.0
	_rect(Rect2(x0, y, x1 - x0, 14), WOOD)
	_rect(Rect2(x0, y + 14, x1 - x0, 6), WOOD.darkened(0.4))
	_edge(Rect2(x0, y, x1 - x0, 0))
	var px := x0
	while px < x1:
		_line(Vector2(px, y + 2), Vector2(px, y + 12), WOOD.darkened(0.5), 1.5)
		px += 34.0
	_line(Vector2(x0, y - 30), Vector2(x1, y - 30), iron, 3.0)
	var bx := x0 + 10.0
	while bx < x1:
		_line(Vector2(bx, y - 30), Vector2(bx, y), iron, 2.0)
		bx += 40.0

func _draw_galleries() -> void:
	# the near galleries of the upper storeys, with a balustrade along the open edge
	for l in [1, 2]:
		var y: float = LEVELS[l]
		for side in [-1, 1]:
			var x0: float = HALL_X0 if side < 0 else HALL_X1 - GALLERY_W
			_rect(Rect2(x0, y, GALLERY_W, 30), STONE_DARK)
			_edge(Rect2(x0, y, GALLERY_W, 0))
			for k in 3:
				_rect(Rect2(x0 + 30 + k * 200.0, y + 30, 60, 26 - k * 4.0), STONE_DARK.darkened(0.2))
			var edge: float = x0 + GALLERY_W - 6.0 if side < 0 else x0 + 6.0
			_line(Vector2(edge, y - 34), Vector2(edge, y), STONE.lightened(0.06), 6.0)
			var rail_from: float = x0 + 40.0 if side < 0 else edge
			var rail_to: float = edge if side < 0 else x0 + GALLERY_W - 40.0
			_line(Vector2(rail_from, y - 34), Vector2(rail_to, y - 34), STONE.lightened(0.06), 4.0)
			var bx: float = rail_from
			while bx < rail_to:
				_line(Vector2(bx, y - 32), Vector2(bx, y - 2), STONE.darkened(0.15), 3.0)
				bx += 22.0


## Small things that make the rooms feel used: the same flat, code-drawn style, just more of it.
## Seeded, so every tile paints exactly the same piece.
func _draw_details() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	# a worn runner leading to the stone index, its fringe in gold
	_rect(Rect2(INDEX_X - 420, FLOOR_Y - 2, 840, 6), Color(0.3, 0.09, 0.07))
	_rect(Rect2(INDEX_X - 420, FLOOR_Y - 2, 840, 1.5), Color(0.42, 0.16, 0.1))
	for k in 29:
		_rect(Rect2(INDEX_X - 414 + k * 29.0, FLOOR_Y + 1, 10, 2), GOLD.darkened(0.55))
	# candles on the index's plinth
	for side in [-1, 1]:
		for k in 3:
			var cx: float = INDEX_X + side * (136.0 - k * 20.0)
			var h := 22.0 - k * 5.0
			_candle(Vector2(cx, FLOOR_Y - 52), h)
	# piles of books left on the floor, and loose pages
	# two archive tables near the index, a reading lamp on each
	for t in [[HALL_X0 + 800.0, 150.0], [HALL_X0 + 2108.0, 118.0]]:
		_table(Vector2(t[0], FLOOR_Y), t[1])
	_book_pile(rng, Vector2(HALL_X0 + 840.0, FLOOR_Y - 46), 4)
	_open_book(Vector2(HALL_X0 + 910.0, FLOOR_Y - 46))
	_candle(Vector2(HALL_X0 + 940.0, FLOOR_Y - 46), 18.0)
	_book_pile(rng, Vector2(HALL_X0 + 2150.0, FLOOR_Y - 46), 5)
	for pile in [[HALL_X0 + 1590.0, 3], [HALL_X0 + 1000.0, 2]]:
		_book_pile(rng, Vector2(pile[0], FLOOR_Y), pile[1])
	for k in 9:
		_page(Vector2(HALL_X0 + 820.0 + k * 170.0 + rng.randf_range(-30, 30), FLOOR_Y - 1), rng.randf_range(-0.5, 0.5))
	# tattered banners under the upper galleries, one each side
	for bx in [HALL_X0 + 150.0, HALL_X1 - 150.0]:
		_banner(Vector2(bx, LEVELS[1] + 30.0), 135.0)
	# old webs in the corners under the galleries
	for corner in [[HALL_X0, 1], [HALL_X1, -1]]:
		for l in [1, 2]:
			_web(Vector2(corner[0], LEVELS[l] + 30.0), corner[1], 70.0)

	# the archive hall: candles and open books on the reading tables
	for tx in [HALL_X0 + 700.0, HALL_X0 + 1300.0, HALL_X0 + 1800.0]:
		_candle(Vector2(tx + 130, LOWER_Y - 46), 16.0)
		_open_book(Vector2(tx + 86, LOWER_Y - 46))
	# the index cabinet of little drawers, by the memory scribe
	var cab := Rect2(HALL_X0 + 330, LOWER_Y - 120, 110, 120)
	_rect(cab, Color(0.2, 0.15, 0.1))
	for r in 5:
		for c in 3:
			var d := Rect2(cab.position.x + 8 + c * 33.0, cab.position.y + 8 + r * 22.0, 28, 17)
			_rect(d, Color(0.27, 0.2, 0.13))
			_rect(Rect2(d.get_center() - Vector2(3, 1), Vector2(6, 3)), GOLD.darkened(0.4))
	_rect(Rect2(cab.position.x - 6, cab.position.y - 8, cab.size.x + 12, 8), Color(0.25, 0.18, 0.11))
	# flagstones of the archive floor
	for k in int(HALL_W / 90.0):
		var x := HALL_X0 + k * 90.0 + (k % 2) * 20.0
		if x > SHAFT.position.x - 10 and x < SHAFT.end.x + 10:
			continue
		_line(Vector2(x, LOWER_Y + 6), Vector2(x - 6, LOWER_Y + 30), Color(0, 0, 0, 0.3), 1.5)

	# the deep passage: books fallen from somewhere above, and chains
	for k in 6:
		var x := DEEP_X0 + 60.0 + k * 70.0 + rng.randf_range(-15, 15)
		if x > SHAFT.position.x - 20 and x < SHAFT.end.x + 20:
			continue
		_book_pile(rng, Vector2(x, DEEP_Y), 1 + rng.randi() % 3)
	for cx in [DEEP_X0 + 120.0, DEEP_X0 + 420.0]:
		var y := LOWER_Y + SLAB
		while y < LOWER_Y + SLAB + 260.0:
			_rect(Rect2(cx - 3, y, 6, 10), Color(0.05, 0.05, 0.055))
			_rect(Rect2(cx - 5, y + 11, 10, 5), Color(0.05, 0.05, 0.055))
			y += 18.0

## One of the three great windows high in the far wall: a pointed arch of amber glass, its lead
## lines and a small rose at the top. Its light falls as a beam (shafts.gd).
func _window(cx: float, w: float) -> void:
	var foot := WINDOW_FOOT
	var top := foot - 430.0 - (40.0 if cx == CENTER_X else 0.0)
	var frame := _lancet(cx, w + 30.0, top - 18.0, foot + 16.0)
	_poly(frame, STONE.darkened(0.15))
	_poly(_lancet(cx, w, top, foot), Color(0.42, 0.24, 0.1))
	_poly(_lancet(cx, w - 26.0, top + 22.0, foot - 10.0), Color(0.62, 0.38, 0.16))
	var lead := Color(0.12, 0.09, 0.07)
	for k in [-1, 0, 1]:
		var x: float = cx + k * w / 3.0
		_line(Vector2(x, foot), Vector2(x, top + w * 0.55 + absf(k) * 20.0), lead, 4.0)
	var y := foot - 60.0
	while y > top + w * 0.6:
		_line(Vector2(cx - w * 0.5, y), Vector2(cx + w * 0.5, y), lead, 3.0)
		y -= 70.0
	var rose := Vector2(cx, top + w * 0.42)
	_circle(rose, w * 0.2, lead)
	_circle(rose, w * 0.2 - 4.0, Color(0.72, 0.46, 0.2))
	for k in 6:
		var a := k * TAU / 6.0
		_line(rose, rose + Vector2(cos(a), sin(a)) * w * 0.2, lead, 2.5)
	_rect(Rect2(cx - w * 0.5 - 24.0, foot + 10.0, w + 48.0, 12.0), STONE)
	_rect(Rect2(cx - w * 0.5 - 24.0, foot + 10.0, w + 48.0, 2.0), GOLD.darkened(0.5))

func _lancet(cx: float, w: float, top: float, foot: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(cx - w * 0.5, foot)])
	var spring := top + w * 0.9
	for k in 9:
		var t := k / 8.0
		pts.append(Vector2(cx - w * 0.5 + t * w * 0.5, lerpf(spring, top, sin(t * PI * 0.5))))
	for k in range(1, 9):
		var t := k / 8.0
		pts.append(Vector2(cx + t * w * 0.5, lerpf(top, spring, 1.0 - cos(t * PI * 0.5))))
	pts.append(Vector2(cx + w * 0.5, foot))
	return pts

## Old gold on the stone between hall and wings: bands down the shaft, a capital over each door,
## a base under each floor.
func _column_trim(x: float, y0: float, y1: float) -> void:
	if y1 - y0 < 60.0:
		return
	var y := y0 + 70.0
	while y < y1 - 70.0:
		_rect(Rect2(x - 2, y, 64, 4), GOLD.darkened(0.5))
		_rect(Rect2(x + 22, y - 8, 16, 20), STONE.lightened(0.04))
		_rect(Rect2(x + 27, y - 3, 6, 10), GOLD.darkened(0.4))
		y += 150.0
	_rect(Rect2(x - 14, y1 - 26, 88, 26), STONE.lightened(0.06))
	_rect(Rect2(x - 14, y1 - 26, 88, 3), GOLD.darkened(0.4))
	_rect(Rect2(x - 8, y1 - 14, 76, 3), GOLD.darkened(0.55))
	_rect(Rect2(x - 10, y0, 80, 18), STONE.darkened(0.1))
	_rect(Rect2(x - 10, y0 + 15, 80, 3), GOLD.darkened(0.55))

func _table(base: Vector2, w: float) -> void:
	var top := base.y - 46.0
	_rect(Rect2(base.x, top, w, 8), Color(0.24, 0.17, 0.11))
	_rect(Rect2(base.x, top + 8, w, 3), Color(0.15, 0.1, 0.07))
	_rect(Rect2(base.x + 10, top + 8, 8, 38), Color(0.17, 0.12, 0.08))
	_rect(Rect2(base.x + w - 18, top + 8, 8, 38), Color(0.17, 0.12, 0.08))
	_rect(Rect2(base.x + 18, top + 28, w - 36, 4), Color(0.14, 0.1, 0.07))

func _candle(base: Vector2, h: float) -> void:
	_glow(base - Vector2(0, h + 5), 42.0, Color(1.0, 0.75, 0.4, 0.4))
	_rect(Rect2(base.x - 3, base.y - h, 6, h), Color(0.86, 0.8, 0.68))
	_rect(Rect2(base.x - 5, base.y - 3, 10, 3), GOLD.darkened(0.5))
	if _owns(base):
		Flames.light(self, base - Vector2(0, h))

func _book_pile(rng: RandomNumberGenerator, base: Vector2, n: int) -> void:
	var y := base.y
	for k in n:
		var w := rng.randf_range(34, 52)
		var h := rng.randf_range(7, 11)
		var x := base.x + rng.randf_range(-7, 7) - w * 0.5
		var c := Color(rng.randf_range(0.18, 0.4), rng.randf_range(0.1, 0.2), rng.randf_range(0.07, 0.14))
		_rect(Rect2(x, y - h, w, h), c)
		_rect(Rect2(x + 2, y - h + 2, w - 4, 2), Color(0.82, 0.78, 0.68, 0.7))
		_rect(Rect2(x + w * 0.3, y - h, 3, h), GOLD.darkened(0.5))
		y -= h

func _page(p: Vector2, tilt: float) -> void:
	var d := Vector2(cos(tilt), sin(tilt) * 0.3)
	_poly(PackedVector2Array([p, p + d * 16.0, p + d * 16.0 + Vector2(-2, -3), p + Vector2(-2, -3)]), Color(0.86, 0.83, 0.76, 0.75))

func _banner(top: Vector2, h: float) -> void:
	var w := 70.0
	_line(top + Vector2(-w * 0.5 - 8, 0), top + Vector2(w * 0.5 + 8, 0), Color(0.24, 0.18, 0.1), 5.0)
	var pts := PackedVector2Array([top + Vector2(-w * 0.5, 0), top + Vector2(w * 0.5, 0), top + Vector2(w * 0.5, h)])
	for k in 5:
		var t := 1.0 - (k + 0.5) / 5.0
		pts.append(top + Vector2(-w * 0.5 + w * t, h - (22.0 if k % 2 == 0 else 4.0)))
	pts.append(top + Vector2(-w * 0.5, h - 10))
	_poly(pts, Color(0.26, 0.07, 0.06))
	_rect(Rect2(top.x - w * 0.5 + 6, top.y + 4, 4, h - 30), GOLD.darkened(0.45))
	_rect(Rect2(top.x + w * 0.5 - 10, top.y + 4, 4, h - 30), GOLD.darkened(0.45))
	# the library's ring, sewn in gold
	_arcd(top + Vector2(0, h * 0.4), 16.0, 0.0, TAU, 24, GOLD.darkened(0.3), 3.0)
	_circle(top + Vector2(0, h * 0.4), 4.0, GOLD.darkened(0.3))

func _web(corner: Vector2, dir: int, r: float) -> void:
	var col := Color(0.8, 0.78, 0.74, 0.18)
	for k in 5:
		var a := k / 4.0 * PI * 0.5
		_line(corner, corner + Vector2(cos(a) * dir, sin(a)) * r, col, 1.0)
	for ring in [0.35, 0.6, 0.85]:
		var pts := PackedVector2Array()
		for k in 5:
			var a := k / 4.0 * PI * 0.5
			pts.append(corner + Vector2(cos(a) * dir, sin(a)) * r * ring)
		_pline(pts, col, 1.0)

func _open_book(p: Vector2) -> void:
	_poly(PackedVector2Array([p + Vector2(-26, 0), p + Vector2(0, -3), p + Vector2(0, -10), p + Vector2(-24, -8)]), Color(0.85, 0.81, 0.72))
	_poly(PackedVector2Array([p + Vector2(26, 0), p + Vector2(0, -3), p + Vector2(0, -10), p + Vector2(24, -8)]), Color(0.8, 0.76, 0.67))
	for k in 3:
		_line(p + Vector2(-20, -6 + k * 2.0), p + Vector2(-5, -7 + k * 2.0), Color(0.3, 0.25, 0.2, 0.6), 1.0)
		_line(p + Vector2(5, -7 + k * 2.0), p + Vector2(20, -6 + k * 2.0), Color(0.3, 0.25, 0.2, 0.6), 1.0)

# --- painting in tiles -------------------------------------------------------------------------

const CHUNK := Vector2(700, 600)
const PAINTED := Rect2(-400, TOP_Y - 400, WIDTH + 800, BOTTOM_Y - TOP_Y + 800)
var _canvas: CanvasItem = self
var _clip := PAINTED

class Chunk extends Node2D:
	var room: Node2D
	var area: Rect2
	func _draw() -> void:
		room.paint_into(self, area)

func _make_chunks() -> void:
	var nx := ceili(PAINTED.size.x / CHUNK.x)
	var ny := ceili(PAINTED.size.y / CHUNK.y)
	for j in ny:
		for i in nx:
			var c := Chunk.new()
			c.room = self
			c.area = Rect2(PAINTED.position + Vector2(i * CHUNK.x, j * CHUNK.y), CHUNK)
			c.name = "Tile%d_%d" % [i, j]
			c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED     # the surface grain is laid by world position
			add_child(c)

func paint_into(c: CanvasItem, area: Rect2) -> void:
	_canvas = c
	_clip = area
	_paint()
	_canvas = self
	_clip = PAINTED

## A shape that crosses tiles belongs to the one tile holding its centre, so it is drawn once.
func _owns(p: Vector2) -> bool:
	return _clip.has_point(p.clamp(PAINTED.position, PAINTED.end - Vector2.ONE))

## walk_edge, painted into tiles.
func _edge(r: Rect2) -> void:
	_rect(Rect2(r.position, Vector2(r.size.x, 3)), EDGE)
	_rect(Rect2(r.position + Vector2(0, 3), Vector2(r.size.x, 4)), EDGE.darkened(0.55))

func _rect(r: Rect2, col: Color) -> void:
	var k := r.abs().intersection(_clip)   # rects are cut to the tile, so big ones cost nothing extra
	if k.has_area():
		_canvas.draw_rect(k, col)
		# solid surfaces (walls, slabs, shelf backs) get their grain: stone, or wood for warm fills
		if col.a > 0.95 and r.size.x * r.size.y > 2400.0 and minf(r.size.x, r.size.y) > 10.0:
			Textures.paint(_canvas, k, Textures.for_colour(col), 0.6)

func _line(a: Vector2, b: Vector2, col: Color, w := -1.0) -> void:
	if _owns((a + b) * 0.5):
		_canvas.draw_line(a, b, col, w)

func _circle(p: Vector2, r: float, col: Color) -> void:
	if _owns(p):
		_canvas.draw_circle(p, r, col)

func _glow(p: Vector2, r: float, col: Color) -> void:
	if _owns(p):
		SoftGlow.paint(_canvas, p, r, col)

func _arcd(p: Vector2, r: float, a0: float, a1: float, n: int, col: Color, w := -1.0) -> void:
	if _owns(p):
		_canvas.draw_arc(p, r, a0, a1, n, col, w)

func _centre(pts: PackedVector2Array) -> Vector2:
	var lo := pts[0]
	var hi := pts[0]
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	return (lo + hi) * 0.5

func _poly(pts: PackedVector2Array, col: Color) -> void:
	if _owns(_centre(pts)):
		_canvas.draw_colored_polygon(pts, col)

func _pline(pts: PackedVector2Array, col: Color, w := -1.0) -> void:
	if _owns(_centre(pts)):
		_canvas.draw_polyline(pts, col, w)
