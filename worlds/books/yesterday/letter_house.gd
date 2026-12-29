class_name LetterHouse
extends Node2D
## The house of the letter. On the desk lies a letter already written, though its writer has not yet sat
## down to it: it is drawn, a little picture for each thing done, in the order it was done. One
## of them is still wet and shows nothing. Over the hearth four marks in the dust show where four things
## stood yesterday; set them back in the letter's order and the back door opens. But the letter tells of six,
## and six lie about the room: two leaked in from another letter. Each thing that fell from this mantel left
## its trail in the dust; those two lie on clean boards, for they were never here.

signal read_letter
signal solved

const KEY := "letter"
const ORDER := ["jug", "cup", "candle", "vase"]        # left to right on the mantel, as the letter tells it
const LETTER := ["jug", "bell", "cup", "candle", "book", "vase"]   # with the two that leaked in
const WET := 3
const SLOTS := [600.0, 680.0, 760.0, 840.0]
const SHELF := -150.0
const DESK := Vector2(130, 0)
const DOOR_X := 960.0
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const WOOD := Color(0.3, 0.2, 0.14)
const PAPER := Color(0.9, 0.85, 0.74)

const LAY := {"book": 235.0, "cup": 305.0, "vase": 375.0, "bell": 445.0, "jug": 515.0, "candle": 905.0}   # where each lies today
var at_floor := LAY.duplicate()
var slot := [null, null, null, null]      # what stands on each mark
var carried := ""
var lift := 0.0                           # the back door, 1 open
var _letter_read := false
var _things := {}                         # kind -> Interactable on the floor
var _slots: Array[Interactable] = []
var _desk: Interactable
var _door: CollisionShape2D
var _t := 0.0
@onready var world: Yesterday = get_parent()

func _ready() -> void:
	_desk = _spot(DESK, "اقرا الرسالة")
	_desk.used.connect(_on_desk)
	for k in LETTER:
		var it := _spot(Vector2(at_floor[k], 0), "شيل")
		it.used.connect(_pick.bind(k))
		_things[k] = it
	for i in SLOTS.size():
		var it := _spot(Vector2(SLOTS[i], 0), "حط هنا")
		it.reach = 34.0
		it.used.connect(_on_slot.bind(i))
		_slots.append(it)
	var body := StaticBody2D.new()
	add_child(body)
	_door = CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(30, 200)
	_door.shape = s
	_door.position = Vector2(DOOR_X + 15, -100)
	body.add_child(_door)
	if is_solved():
		for i in ORDER.size():
			slot[i] = ORDER[i]
			at_floor.erase(ORDER[i])
		lift = 1.0
		_door.disabled = true
		_letter_read = true
	_refresh()

func _spot(p: Vector2, words: String) -> Interactable:
	var it := Interactable.new()
	it.prompt = words
	it.reach = 40.0
	it.position = p
	add_child(it)
	return it

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func _on_desk(_by: Node) -> void:
	Sound.play(&"page", global_position + DESK, 0.05)
	if not _letter_read:
		_letter_read = true
		read_letter.emit()

func _pick(_by: Node, k: String) -> void:
	if carried != "":
		at_floor[carried] = at_floor[k]      # put down what he held where this lay
	carried = k
	at_floor.erase(k)
	Sound.play(&"pickup", global_position + Vector2(_things[k].position.x, -20), 0.08, -8.0)
	_refresh()

func _on_slot(_by: Node, i: int) -> void:
	var had = slot[i]
	slot[i] = carried if carried != "" else null
	carried = had if had != null else ""
	Sound.play(&"tap", global_position + Vector2(SLOTS[i], SHELF), 0.08, -2.0)
	_check()
	_refresh()

func _check() -> void:
	if is_solved():
		return
	for i in ORDER.size():
		if slot[i] != ORDER[i]:
			if not slot.has(null):
				Sound.play(&"skid", global_position + Vector2(720, SHELF), 0.05, -10.0)   # all set, but not so
			return
	ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
	Sound.play(&"reveal", global_position + Vector2(720, SHELF))
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(global_position + Vector2(720, SHELF - 30), 24, DUSK, 120.0)
	solved.emit()

func _refresh() -> void:
	for k in LETTER:
		var it: Interactable = _things[k]
		it.enabled = at_floor.has(k) and not is_solved()
		if at_floor.has(k):
			it.position.x = at_floor[k]
	for i in SLOTS.size():
		var it := _slots[i]
		it.enabled = not is_solved() and (carried != "" or slot[i] != null)
		it.prompt = "بدّل" if carried != "" and slot[i] != null else ("حط هنا" if carried != "" else "شيل")
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	if is_solved():
		lift = move_toward(lift, 1.0, delta * 1.2)
		if lift > 0.5:
			_door.disabled = true
	if OnScreen.near(self, 900.0, Vector2(500, -200)):
		queue_redraw()

func _draw() -> void:
	# the room: a back wall of boards, a window with the low sun, the hearth and its mantel
	Strata.wall(self, Rect2(0, -360, 990, 360), Color(0.16, 0.11, 0.09), Strata.Kind.EARTH)
	for x in range(30, 990, 64):
		draw_line(Vector2(x, -360), Vector2(x, 0), Color(0.12, 0.08, 0.07), 2.0)
	Painted.beam(self, Rect2(0, -360, 990, 16), WOOD.darkened(0.3))
	var win := Rect2(300, -300, 130, 150)
	Painted.slab(self, win, Color(0.98, 0.66, 0.42, 0.55))
	SoftGlow.paint(self, win.get_center(), 160.0, Color(DUSK, 0.25))
	draw_rect(win, WOOD, false, 6.0)
	draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y), WOOD, 4.0)
	draw_line(Vector2(win.position.x, win.get_center().y), Vector2(win.end.x, win.get_center().y), WOOD, 4.0)
	# the sun's shaft lies long across the floor, as it does at the end of a day
	Painted.cut(self, PackedVector2Array([win.position + Vector2(0, 150), win.end, Vector2(win.end.x + 260, 0), Vector2(win.position.x + 120, 0)]), Color(DUSK, 0.07))
	# hearth
	Painted.slab(self, Rect2(560, -130, 320, 130), Color(0.13, 0.1, 0.09))
	Painted.slab(self, Rect2(620, -100, 200, 100), Color(0.04, 0.03, 0.03))
	for k in 5:
		draw_circle(Vector2(650 + k * 34, -8), 6.0 + (k % 2) * 3.0, Color(0.2, 0.17, 0.15))
	Painted.beam(self, Rect2(540, SHELF, 360, 14), WOOD.lightened(0.08))
	Painted.beam(self, Rect2(540, SHELF + 14, 360, 4), WOOD.darkened(0.4))
	# the four marks in the dust of the mantel, and what stands on them
	for i in SLOTS.size():
		var c := Vector2(SLOTS[i], SHELF)
		draw_arc(c + Vector2(0, -2), 14.0, PI, TAU, 10, Color(TRACE, 0.35), 1.5)
		draw_line(c + Vector2(-14, -1), c + Vector2(14, -1), Color(TRACE, 0.35), 1.5)
		if slot[i] != null:
			item(self, slot[i], c, 1.0)
		if _slots[i].highlighted:
			SoftGlow.paint(self, c + Vector2(0, -20), 46.0, Color(DUSK, 0.25))
	# desk and the letter
	Painted.beam(self, Rect2(DESK.x - 70, -64, 140, 10), WOOD.lightened(0.1))
	for sx in [-62.0, 56.0]:
		Painted.beam(self, Rect2(DESK.x + sx, -54, 6, 54), WOOD)
	Painted.slab(self, Rect2(DESK.x + 76, -90, 8, 90), WOOD.darkened(0.2))   # the chair, pushed back
	Painted.beam(self, Rect2(DESK.x + 60, -40, 30, 6), WOOD.darkened(0.2))
	Painted.cut(self, PackedVector2Array([Vector2(DESK.x - 30, -64), Vector2(DESK.x + 26, -64), Vector2(DESK.x + 22, -72), Vector2(DESK.x - 26, -72)]), PAPER)
	Painted.slab(self, Rect2(DESK.x + 34, -76, 10, 12), Color(0.1, 0.1, 0.14))      # the ink pot, still full
	draw_line(Vector2(DESK.x + 39, -76), Vector2(DESK.x + 52, -104), Color(0.88, 0.86, 0.8), 2.0)
	if _desk.highlighted:
		SoftGlow.paint(self, DESK + Vector2(0, -70), 50.0, Color(DUSK, 0.25))
	if _letter_read and absf(world.wanderer.global_position.x - (global_position.x + DESK.x)) < 300.0:
		_letter(DESK + Vector2(100, -250))
	# what fell from the mantel left its trail in the dust; what leaked in from elsewhere left none
	for k in ORDER:
		var x: float = LAY[k]
		var way := signf(720.0 - x)
		draw_arc(Vector2(x, -1), 17.0, PI, TAU, 12, Color(TRACE, 0.55), 1.6)
		for j in 3:
			draw_line(Vector2(x + way * (20 + j * 7), -2), Vector2(x + way * (24 + j * 7), -2), Color(TRACE, 0.6 - j * 0.15), 2.5)
	# the things on the floor, and the one he carries
	for k in at_floor:
		item(self, k, Vector2(at_floor[k], 0), 1.0)
		if _things[k].highlighted:
			SoftGlow.paint(self, Vector2(at_floor[k], -20), 40.0, Color(DUSK, 0.25))
	if carried != "":
		item(self, carried, world.wanderer.global_position - global_position + Vector2(0, -104), 1.0)
	# back door: lifts up into the wall once the mantel is as it was
	var h := 200.0 * (1.0 - lift)
	Painted.slab(self, Rect2(DOOR_X - 6, -206, 42, 6), Color(0.2, 0.2, 0.22))
	if h > 1.0:
		Painted.beam(self, Rect2(DOOR_X, -200, 30, h), WOOD)
		for k in 2:
			draw_line(Vector2(DOOR_X + 10 + k * 10, -200), Vector2(DOOR_X + 10 + k * 10, -200 + h), WOOD.darkened(0.35), 1.5)

## the letter, held up large enough to read: six pictures, one still wet
func _letter(c: Vector2) -> void:
	var r := Rect2(c - Vector2(215, 70), Vector2(430, 140))
	Painted.slab(self, r.grow(4), Color(0, 0, 0, 0.35))
	Painted.slab(self, r, PAPER)
	draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), PAPER.darkened(0.12), 2.0)      # its fold
	draw_rect(r.grow(-6), Color(0.45, 0.32, 0.2, 0.25), false, 1.0)
	for i in LETTER.size():
		var p := r.position + Vector2(36 + i * 71, 92)
		if i == WET:
			# still wet: only a dark sheen where the picture will be
			draw_circle(p + Vector2(0, -26), 20.0, Color(0.1, 0.1, 0.16, 0.55 + 0.1 * sin(_t * 2.0)))
			draw_circle(p + Vector2(6, -34), 4.0, Color(1, 1, 1, 0.25))
		else:
			item(self, LETTER[i], p, 1.0, Color(0.18, 0.14, 0.12))
		if i < LETTER.size() - 1:
			draw_line(p + Vector2(26, -26), p + Vector2(44, -26), Color(0.3, 0.25, 0.22), 1.5)
			draw_line(p + Vector2(44, -26), p + Vector2(38, -31), Color(0.3, 0.25, 0.22), 1.5)
			draw_line(p + Vector2(44, -26), p + Vector2(38, -21), Color(0.3, 0.25, 0.22), 1.5)

## a jug, a cup, a candle, a vase, a bell or a book standing at p (its foot); ink draws it in one colour
static func item(on: CanvasItem, k: String, p: Vector2, a: float, ink := Color(0, 0, 0, 0)) -> void:
	var inked := ink.a > 0.0
	var clay := ink if inked else Color(0.62, 0.36, 0.24, a)
	match k:
		"jug":
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 0), p + Vector2(12, 0), p + Vector2(15, -22), p + Vector2(8, -40), p + Vector2(-8, -40), p + Vector2(-15, -22)]), clay)
			on.draw_arc(p + Vector2(16, -24), 9.0, -PI * 0.5, PI * 0.5, 8, clay, 3.0)
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -40), p + Vector2(-16, -44), p + Vector2(-6, -44)]), clay)
		"cup":
			var c := ink if inked else Color(0.82, 0.8, 0.74, a)
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 0), p + Vector2(8, 0), p + Vector2(11, -18), p + Vector2(-11, -18)]), c)
			on.draw_arc(p + Vector2(11, -10), 5.0, -PI * 0.5, PI * 0.5, 6, c, 2.0)
		"candle":
			var c := ink if inked else Color(0.92, 0.88, 0.78, a)
			on.draw_rect(Rect2(p + Vector2(-5, -30), Vector2(10, 26)), c)
			on.draw_rect(Rect2(p + Vector2(-12, -4), Vector2(24, 4)), ink if inked else Color(0.3, 0.28, 0.3, a))
			on.draw_line(p + Vector2(0, -30), p + Vector2(0, -36), ink if inked else Color(0.1, 0.1, 0.1, a), 1.5)
		"bell":
			var c := ink if inked else Color(0.78, 0.6, 0.32, a)
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(-14, -4), p + Vector2(14, -4), p + Vector2(8, -16), p + Vector2(6, -28), p + Vector2(-6, -28), p + Vector2(-8, -16)]), c)
			on.draw_circle(p + Vector2(0, -2), 3.0, c)
			on.draw_arc(p + Vector2(0, -31), 4.0, 0, TAU, 10, c, 2.0)
		"book":
			var c := ink if inked else Color(0.5, 0.24, 0.22, a)
			on.draw_rect(Rect2(p + Vector2(-17, -12), Vector2(34, 12)), c)
			on.draw_rect(Rect2(p + Vector2(-15, -9), Vector2(32, 6)), Color(0.88, 0.83, 0.72, a))
			on.draw_rect(Rect2(p + Vector2(-17, -12), Vector2(5, 12)), c.darkened(0.2))
		"vase":
			var c := ink if inked else Color(0.34, 0.44, 0.56, a)
			on.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 0), p + Vector2(7, 0), p + Vector2(13, -18), p + Vector2(5, -36), p + Vector2(8, -44), p + Vector2(-8, -44), p + Vector2(-5, -36), p + Vector2(-13, -18)]), c)
			on.draw_line(p + Vector2(0, -44), p + Vector2(-6, -60), ink if inked else Color(0.4, 0.55, 0.3, a), 2.0)
			on.draw_line(p + Vector2(0, -44), p + Vector2(7, -58), ink if inked else Color(0.4, 0.55, 0.3, a), 2.0)
			on.draw_circle(p + Vector2(-6, -62), 4.0, ink if inked else Color(0.85, 0.5, 0.4, a))
