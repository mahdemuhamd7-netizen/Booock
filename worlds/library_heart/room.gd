class_name LibraryHeart
extends Node2D
## The library heart: floor, two climbable bookshelves on each side and the stone index in the middle.
## Everything is drawn in code as placeholder art.

const HALL_X0 := 3000.0            # the central hall (stage 1 room) starts here
const HALL_W := 2400.0
const WIDTH := HALL_X0 * 2.0 + HALL_W   # three wings each side of the hall
const FLOOR_Y := 620.0
const INDEX_X := HALL_X0 + 1200.0
const TEST_SHELF_X := INDEX_X + 230.0   # the three test books stand here
## Shelf tops the Wanderer can stand on: [left, right, top]. Each is drawn as a full bookshelf to the floor.
const SHELVES := [
	[HALL_X0 + 300.0, HALL_X0 + 520.0, 525.0], [HALL_X0 + 560.0, HALL_X0 + 760.0, 430.0],
	[HALL_X0 + 1640.0, HALL_X0 + 1840.0, 430.0], [HALL_X0 + 1880.0, HALL_X0 + 2100.0, 525.0],
]
## left edge of each wing: wings 1-3 run outward to the left of the hall, 4-6 to the right
const WING_X := [2100.0, 1200.0, 300.0, 5400.0, 6300.0, 7200.0]

const STONE := Color(0.19, 0.165, 0.14)
const STONE_DARK := Color(0.11, 0.095, 0.08)
const WOOD := Color(0.13, 0.095, 0.07)
const GOLD := Color(0.95, 0.72, 0.42)

var _t := 0.0
var _spines: Array = []   # per shelf: list of [rect, colour, faded]
var _names: Array = []    # carved lines on the index: [y, x0, x1, clarity]

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_add_box(Rect2(-200, FLOOR_Y, WIDTH + 400, 600))
	_add_box(Rect2(-60, -400, 60, 1600))
	_add_box(Rect2(WIDTH, -400, 60, 1600))
	for s in SHELVES:
		_add_box(Rect2(s[0], s[2], s[1] - s[0], 14), true)
		_spines.append(_make_spines(rng, s))
	for i in 6:
		var w := WingSection.new()
		w.position = Vector2(WING_X[i], 0)
		w.setup(BookManager.wing(i + 1))
		w.name = "Wing%d" % (i + 1)
		add_child(w)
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
	# names carved on the index: some clear, some faint, some almost erased (PDF ch.1)
	for row in 13:
		var y := 300.0 + row * 19.0
		var x0 := INDEX_X - 100.0 + rng.randf_range(0, 18)
		var x1 := INDEX_X + 100.0 - rng.randf_range(0, 50)
		_names.append([y, x0, x1, [1.0, 0.55, 0.15][rng.randi() % 3]])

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

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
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
				var pulse := 0.75 + 0.25 * sin(_t * 1.3 + r.position.x)
				draw_rect(r, Color(0.86, 0.84, 0.8, 0.85 * pulse))
			else:
				draw_rect(r, sp[1])
				draw_line(r.position + Vector2(1, 5), r.position + Vector2(r.size.x - 1, 5), GOLD.darkened(0.55), 1.0)
	# the stone index on its plinth
	var glow := 0.85 + 0.15 * sin(_t * 0.9)
	draw_rect(Rect2(INDEX_X - 170, FLOOR_Y - 40, 340, 40), STONE)
	draw_rect(Rect2(INDEX_X - 150, FLOOR_Y - 52, 300, 14), STONE.lightened(0.05))
	var slab := PackedVector2Array([
		Vector2(INDEX_X - 130, FLOOR_Y - 52), Vector2(INDEX_X - 122, 270), Vector2(INDEX_X - 60, 236),
		Vector2(INDEX_X + 60, 236), Vector2(INDEX_X + 122, 270), Vector2(INDEX_X + 130, FLOOR_Y - 52),
	])
	draw_colored_polygon(slab, STONE)
	draw_polyline(slab, Color(0, 0, 0, 0.6), 3.0)
	for n in _names:
		var c := GOLD * Color(1, 1, 1, n[3] * glow)
		var x: float = n[1]
		while x < n[2]:
			var w := 8.0 + fmod(x * 13.7, 14.0)
			draw_line(Vector2(x, n[0]), Vector2(minf(x + w, n[2]), n[0]), c, 2.0)
			x += w + 5.0
