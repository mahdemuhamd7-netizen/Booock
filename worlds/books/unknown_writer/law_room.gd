class_name LawRoom
extends SideRoom
## A room whose laws are written in it, and which is as they say. The words of the laws stand on ledges. He takes one up and
## walks with it, and the room is already other than it was. The door open, he may go on (tools/find_laws.cpp).

const CELL := 100.0
const ROW := 90.0
const LEFT := 200.0
const EYE := -215.0
const COLS := 12
const ROWS := 5
const LEAP := 1.38            ## two storeys and a little
const INK := Color(0.13, 0.12, 0.17)
const SHEET := Color(0.98, 0.97, 0.93)
const DOOR := 0
const SELF := 4
const NAMES := ["الباب", "الجسر", "الدرج", "الرف", "الرحّال"]
const HOWS := ["مكتوب", "معكوس", "مرفوع", "مفتوح"]
const NOT := "غير"
const TINTS := [Color(0.62, 0.42, 0.1), Color(0.16, 0.4, 0.68), Color(0.72, 0.26, 0.2), Color(0.18, 0.5, 0.32), Color(0.45, 0.27, 0.6)]
enum { WRITTEN, TURNED, RAISED, OPEN }
enum { THING, NEGATION, HOW }

@export var topics: PackedStringArray = []
@export_multiline var map := ""
@export var blot := -1                 ## a word the whiteness has gone over: it holds, but cannot be read
@export var page_key := ""
@export var page_column := 0
var laws: Array[Dictionary] = []       ## from the top of the page down: noun (-1 if it is a word to be moved), at
var things := {}                       ## by thing: the cells of its boards, as written
var words: Array[Vector2i] = []        ## what kind, and which
var slots: Array[Dictionary] = []      ## law, kind, cell, was: the word there at first
var stands: Array[int] = []            ## the word in each place, or -1
var hand := -1
var now := {}                          ## by cell: the thing whose board is there, or -1 for a ledge
var said := {}                         ## by law: whether it holds
var high := false
var gate_x := 0.0
var _floors := {}
var _rungs: Array[CollisionShape2D] = []
var _spots: Array[Interactable] = []
var _pot: Interactable
var _gate: CollisionShape2D
var _here := 0.0
var _new := 1.0
var _font: Font

func _build() -> void:
	gaze = 128.0
	_font = load("res://resources/fonts/text_bold.tres")
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		if w[0] == "law":
			_law(int(w[1]), Vector2i(int(w[3]), int(w[2])), w[4] == "l", w[5], w[6])
		elif w[0] == "thing":
			var cells: Array[Vector2i] = []
			for p in w.slice(2):
				cells.append(Vector2i(int(p.get_slice(",", 1)), int(p.get_slice(",", 0))))
			things[int(w[1])] = cells
	gate_x = LEFT + COLS * CELL + 70.0
	length = maxf(length, gate_x + 60.0)
	for i in topics.size():
		guide(topics[i], 32.0 + 56.0 * i)
	for r in range(1, ROWS):
		for c in COLS:
			var b := StaticBody2D.new()
			add_child(b)
			_floors[Vector2i(c, r)] = box(b, Rect2(LEFT + c * CELL, -ROW * r, CELL, 12), true)
	for i in slots.size():
		_spots.append(spot(foot(slots[i].at), "خذ الكلمة", func(): use(i), 38.0))
	_pot = spot(Vector2(LEFT - 34, 0), "أعد القوانين كما كانت", again, 24.0)
	var body := StaticBody2D.new()
	add_child(body)
	box(body, Rect2(LEFT - 14, -800, 14, 800 - 130))
	_gate = box(body, Rect2(gate_x, -800, 20, 800))
	for k in (range(1, 8) if page_key != "" else []):       # steps to the page, once the door is open
		var step := StaticBody2D.new()
		add_child(step)
		_rungs.append(box(step, Rect2(foot(Vector2i(page_column, 0)).x - 30, -60.0 * k, 60, 8), true))
	again()
	if is_solved():
		_page()

func _law(noun: int, at_: Vector2i, loose: bool, negation: String, how: String) -> void:
	laws.append({"noun": -1 if loose else noun, "at": at_})
	var parts := [[HOW, "WMUO".find(how)]]
	if negation != "-":
		parts.append([NEGATION, 0 if negation == "n" else -1])
	if loose:
		parts.append([THING, noun])
	for k in parts.size():
		var id := -1
		if parts[k][1] >= 0:
			id = words.size()
			words.append(Vector2i(parts[k][0], parts[k][1]))
		slots.append({"law": laws.size() - 1, "kind": parts[k][0], "at": at_ + Vector2i(k, 0), "was": id})

func foot(c: Vector2i) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * CELL, -ROW * c.y)

func again() -> void:
	hand = -1
	stands.assign(slots.map(func(s): return s.was))
	Sound.play(&"shuffle", global_position + _pot.position)
	_read()

## takes up the word there, sets down the one he has, or changes them
func use(i: int) -> void:
	if not _fits(i):
		return
	var w := stands[i]
	stands[i] = hand
	hand = w
	Sound.play(&"page", _spots[i].global_position, 0.1)
	_new = 0.0
	_read()

func _fits(i: int) -> bool:
	return not is_solved() and (stands[i] >= 0 if hand < 0 else words[hand].x == slots[i].kind)

## the room, as its laws now say
func _read() -> void:
	var parts: Array[Dictionary] = []
	for l in laws:
		parts.append({"noun": l.noun, "no": false, "how": -1})
	now = {}
	for i in slots.size():
		var s := slots[i]
		now[s.at] = -1
		if stands[i] >= 0:
			match s.kind:
				THING: parts[s.law].noun = words[stands[i]].y
				NEGATION: parts[s.law].no = true
				HOW: parts[s.law].how = words[stands[i]].y
	high = false
	said = {}
	var told := {}
	var opened := false
	for i in parts.size():
		var p := parts[i]
		if p.noun < 0 or p.how < 0 or told.has(p.noun):
			continue
		told[p.noun] = true
		said[i] = true
		if p.noun == DOOR:
			opened = p.how == WRITTEN if p.no else p.how == OPEN
		elif p.noun == SELF:
			high = p.how == RAISED and not p.no
		else:
			for c in boards(p.noun, p.how, p.no):
				if not now.has(c):
					now[c] = p.noun
	if opened and not is_solved():
		hand = -1
		solve()
		_page()
		world.call("opened", self)
	_stand()

func boards(thing: int, how: int, no: bool) -> Array:
	var cells: Array = things[thing]
	if no:
		return [] if how == WRITTEN else cells
	match how:
		TURNED: return cells.map(func(c): return Vector2i(COLS - 1 - c.x, c.y))
		RAISED: return cells.map(func(c): return c + Vector2i(0, 1)).filter(func(c): return c.y < ROWS)
		OPEN: return []
	return cells

func _stand() -> void:
	for c: Vector2i in _floors:
		_floors[c].set_deferred("disabled", not now.has(c))
	for r in _rungs:
		r.set_deferred("disabled", not is_solved())
	_gate.set_deferred("disabled", is_solved())
	for i in slots.size():
		_spots[i].enabled = _fits(i)
		_spots[i].prompt = "خذ الكلمة" if hand < 0 else ("ضع الكلمة" if stands[i] < 0 else "بدّل الكلمة")
	_pot.enabled = not is_solved()

func _page() -> void:
	if page_key == "" or ProgressManager.has(world.book_id, "items", page_key):
		return
	var p := Pickup.new()
	p.key = page_key
	p.position = foot(Vector2i(page_column, 5)) + Vector2(0, -58)
	add_child(p)

func _tick(delta: float) -> void:
	_new = minf(1.0, _new + delta * 3.0)
	if not _inside:
		if _here > 0.0:
			world.wanderer.leap = 1.0
			if hand >= 0:                 # no word is carried out of its room
				again()
		_here = 0.0
		return
	world.wanderer.leap = LEAP if high else 1.0
	_here += delta
	if _here > 0.6:
		var cam := world.wanderer.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)

func _draw() -> void:
	var hall := Rect2(LEFT, -640, COLS * CELL, 640)
	draw_rect(hall, Color(0.965, 0.955, 0.92, 0.94))
	for k in 7:                           # ruled, like the page it is
		draw_line(Vector2(LEFT, -ROW * k - 6), Vector2(LEFT + COLS * CELL, -ROW * k - 6), Color(0.45, 0.6, 0.78, 0.22), 1.5)
	draw_line(Vector2(LEFT + 24, -640), Vector2(LEFT + 24, 0), Color(0.82, 0.4, 0.4, 0.3), 2.0)
	for t: int in things:                 # where each stands when it is only written
		for c: Vector2i in things[t]:
			if now.get(c, -2) != t:
				draw_dashed_line(foot(c) + Vector2(-46, 5), foot(c) + Vector2(46, 5), Color(TINTS[t], 0.5), 3.0, 9.0)
	for c: Vector2i in now:
		var p := foot(c)
		if c.y == 0:
			continue
		var t: int = now[c]
		draw_texture_rect(Painted.of(UnknownWriter.ART, "ledge" if t < 0 else "board"), Rect2(p + Vector2(-50, -2), Vector2(100, 16)), false, Color.WHITE if t < 0 else Color(TINTS[t].lightened(0.25), 0.4 + 0.6 * _new))
		if t > 0:
			_words(p + Vector2(-48, 27), NAMES[t], 14, 96.0, TINTS[t])
	for k in _rungs.size():
		if joined > 0.0:
			draw_texture_rect(Painted.of(UnknownWriter.ART, "ledge"), Rect2(foot(Vector2i(page_column, 0)).x - 30, -60.0 * (k + 1) - 2, 60, 10), false, Color(1, 1, 1, joined))
	for i in slots.size():
		_slot(i)
	SoftGlow.paint(self, _pot.position + Vector2(0, -26), 60.0, Color(0.2, 0.3, 0.6, 0.5 if _pot.highlighted else 0.12))
	Painted.stand(self, Painted.of(UnknownWriter.ART, "inkpot"), _pot.position + Vector2(0, 2), 54.0)
	Painted.slab(self, Rect2(LEFT - 14, -800, 14, 800 - 130), Color(0.8, 0.78, 0.74))
	_door()
	if _inside and not is_solved():
		_law_page()
		if hand >= 0:
			var bob := 2.5 * sin(_t * 4.0)
			_word(hand, at() + Vector2(0, -74 + bob), 1.0)

func _door() -> void:
	var up := 640.0 * smoothstep(0.0, 1.0, joined)
	Painted.slab(self, Rect2(gate_x, -800 - up * 0.2, 20, 800 - up), Color(0.8, 0.78, 0.74))
	if joined < 1.0:
		Painted.stand(self, Painted.of(UnknownWriter.ART, "gate"), Vector2(gate_x + 10, 2 - up * 0.3), 150.0, Color(1, 1, 1, 1.0 - joined))

func _slot(i: int) -> void:
	var s := slots[i]
	var p := foot(s.at) + Vector2(0, -34)
	if _spots[i].highlighted:
		SoftGlow.paint(self, p, 74.0, Color(0.95, 0.72, 0.25, 0.75))
	var noun: int = laws[s.law].noun
	if s.kind == HOW and noun >= 0:
		_words(p + Vector2(-48, -23), NAMES[noun], 19, 96.0, TINTS[noun])
	if stands[i] >= 0:
		_word(stands[i], p, 0.55 + 0.45 * _new)
	else:                                 # an empty place: its shape says what kind of word it takes
		var r := _shape(s.kind, p)
		for k in r.size():
			draw_dashed_line(r[k], r[(k + 1) % r.size()], Color(INK, 0.55), 2.0, 6.0)

## things have square corners, "not" is a lozenge, and how a thing is has a pointed end
func _shape(kind: int, p: Vector2) -> PackedVector2Array:
	match kind:
		THING: return PackedVector2Array([p + Vector2(-44, -16), p + Vector2(44, -16), p + Vector2(44, 16), p + Vector2(-44, 16)])
		NEGATION: return PackedVector2Array([p + Vector2(-40, 0), p + Vector2(-26, -17), p + Vector2(26, -17), p + Vector2(40, 0), p + Vector2(26, 17), p + Vector2(-26, 17)])
	return PackedVector2Array([p + Vector2(-46, 0), p + Vector2(-34, -16), p + Vector2(44, -16), p + Vector2(44, 16), p + Vector2(-34, 16)])

func _word(id: int, p: Vector2, a: float) -> void:
	var w := words[id]
	var r := _shape(w.x, p)
	draw_colored_polygon(r, Color(SHEET, a))
	r.append(r[0])
	draw_polyline(r, Color(_ink(w), a), 2.5, true)
	if id == blot:
		_stain(p)
	else:
		_words(p + Vector2(-38, 8), _text(w), 22, 76.0, Color(_ink(w), a))

func _text(w: Vector2i) -> String:
	return NAMES[w.y] if w.x == THING else (NOT if w.x == NEGATION else HOWS[w.y])

func _ink(w: Vector2i) -> Color:
	return TINTS[w.y] if w.x == THING else (Color(0.7, 0.12, 0.14) if w.x == NEGATION else INK)

func _stain(p: Vector2) -> void:
	for k in 7:
		draw_circle(p + Vector2((k - 3) * 9.0, 4.0 * sin(k * 2.1)), 9.0 + 2.0 * sin(k * 1.7), Color(0.84, 0.84, 0.86))

## the page of laws, always in view; one that does not hold is pale
func _law_page() -> void:
	var cam := world.wanderer.get_node("Camera") as Camera2D
	var mid := clampf(to_local(cam.get_screen_center_position()).x, LEFT + 180.0, LEFT + COLS * CELL - 180.0)
	var r := Rect2(mid - 165, -572, 330, 14 + 26 * laws.size())
	draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.2))
	draw_rect(r, SHEET)
	draw_rect(r, INK, false, 2.0)
	for i in laws.size():
		var y := r.position.y + 7.0 + 26.0 * i
		var a := 1.0 if said.has(i) else 0.45
		var parts := [Vector2i(THING, laws[i].noun) if laws[i].noun >= 0 else null, null, null]
		var ids := [-1, -1, -1]
		var has_not := false
		for k in slots.size():
			if slots[k].law == i:
				ids[slots[k].kind] = stands[k]
				has_not = has_not or slots[k].kind == NEGATION
				if stands[k] >= 0:
					parts[slots[k].kind] = words[stands[k]]
		for k in 3:
			if k == NEGATION and not has_not:
				continue
			var n: int = 2 - k if TranslationServer.get_locale().begins_with("ar") else k
			var x := r.position.x + 8.0 + 106.0 * n
			if parts[k] == null:
				draw_dashed_line(Vector2(x + 18, y + 20), Vector2(x + 88, y + 20), Color(INK, 0.5), 2.0, 5.0)
			elif ids[k] == blot and blot >= 0:
				_stain(Vector2(x + 53, y + 13))
			else:
				_words(Vector2(x, y + 20), _text(parts[k]), 20, 106.0, Color(_ink(parts[k]), a))

func _words(p: Vector2, s: String, fs: int, wide: float, col: Color) -> void:
	s = tr(s)
	draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_CENTER, wide, Lang.fit(_font, s, fs, wide), col, TextServer.JUSTIFICATION_NONE, Lang.direction())
