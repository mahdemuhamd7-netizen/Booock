class_name NamesHall
extends SideRoom
## A hall of the field of names. Each niche keeps an owner, the thing that is theirs and their voice; their names
## stand on the shelf at the start. The record on the wall says in pictures how things stood; from it every name
## goes back to its owner, one way only (tools/find_records.py). Nothing says which name is wrong.

const SIGNS := [                 ## the names: signs of no language, each its own shape and ink
	[[Vector2(0, -0.9), Vector2(0, 0.9)], [Vector2(-0.7, 0), Vector2(-0.5, -0.5), Vector2(0, -0.7), Vector2(0.5, -0.5), Vector2(0.7, 0), Vector2(0.5, 0.5), Vector2(0, 0.7), Vector2(-0.5, 0.5), Vector2(-0.7, 0)]],
	[[Vector2(-0.8, 0.8), Vector2(0, -0.8), Vector2(0.8, 0.8)], [Vector2(-0.8, 0.25), Vector2(0.8, 0.25)]],
	[[Vector2(0.7, -0.6), Vector2(0.1, -0.85), Vector2(-0.6, -0.5), Vector2(-0.3, 0), Vector2(0.4, 0.1), Vector2(0.65, 0.55), Vector2(0, 0.85), Vector2(-0.7, 0.6)]],
	[[Vector2(0, -0.85), Vector2(0, 0.85)], [Vector2(-0.75, -0.3), Vector2(0.75, -0.3), Vector2(0.75, 0.35)]],
	[[Vector2(0.1, 0.1), Vector2(0.1, -0.3), Vector2(-0.4, -0.3), Vector2(-0.4, 0.5), Vector2(0.6, 0.5), Vector2(0.6, -0.8), Vector2(-0.8, -0.8)]],
	[[Vector2(-0.75, -0.8), Vector2(-0.75, 0.2), Vector2(0.75, 0.2), Vector2(0.75, -0.8)], [Vector2(0, -0.8), Vector2(0, 0.85)]],
	[[Vector2(0, -0.85), Vector2(0.6, -0.2), Vector2(0, 0.4), Vector2(-0.6, -0.2), Vector2(0, -0.85)], [Vector2(-0.6, 0.8), Vector2(0.6, 0.8)]],
	[[Vector2(-0.8, -0.8), Vector2(-0.25, -0.4), Vector2(-0.25, 0.4), Vector2(-0.8, 0.8)], [Vector2(0.8, -0.8), Vector2(0.25, -0.4), Vector2(0.25, 0.4), Vector2(0.8, 0.8)]]]
const INKS := [Color(0.62, 0.16, 0.14), Color(0.12, 0.32, 0.5), Color(0.16, 0.4, 0.22), Color(0.5, 0.18, 0.46),
	Color(0.66, 0.34, 0.06), Color(0.1, 0.4, 0.42), Color(0.2, 0.2, 0.24), Color(0.4, 0.26, 0.12)]
const WAVES := [[1, 2, 3, 4, 5], [5, 4, 3, 2, 1], [1, 3, 5, 3, 1], [5, 3, 1, 3, 5], [1, 5, 1, 5, 1], [3, 3, 3, 3, 3], [5, 1, 1, 1, 5], [1, 1, 5, 1, 1]]
const NOTES := [0, 2, 4, 5, 7, 9, 11, 12]
const VOICE := Color(0.98, 0.72, 0.5)
const CHALK := Color(0.95, 0.91, 0.85)
const SHELF := 74.0              ## the first name's place, and from each to the next
const GAP := 62.0
const WIDE := 168.0              ## from niche to niche
const ROW := 172.0               ## and from one row up to the next
const CELL := Vector2(136, 80)   ## a line of the record

@export var topic := ""
@export_multiline var map := ""
@export var whitens := false     ## each name set in a niche wipes a line of the record
@export var ledge := false       ## a last narrow board above the rows, out of the way
@export var himself := -1        ## a name nobody has: he stands in for it
var cols := 0
var rows := 0
var count := 0
var answer: Array[int] = []      ## by niche: the name that belongs there, -1 for a niche nobody keeps
var things: Array[int] = []
var wiped: Array[bool] = []
var voices: Array[int] = []
var records: Array = []          ## [first, relation, second] by line, by record
var slots: Array[Interactable] = []      ## the niches first, then the shelf
var at_slot: Array[int] = []
var hand := -1
var first := 0.0                 ## where the first niche is
var gate_x := 0.0
var _near := -1
var _wrong := 0.0
var _stood := 0.0
var _white: Array[float] = []
var _gate: CollisionShape2D
var _bell := AudioStreamPlayer2D.new()

func _build() -> void:
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		var rest := w.slice(1)
		match w[0]:
			"grid":
				cols = int(rest[0])
				rows = int(rest[1])
				count = int(rest[2])
			"names":
				for x in rest:
					answer.append(-1 if x == "." else int(x))
			"things":
				for x in rest:
					things.append(int(x))
					wiped.append(x.ends_with("?"))
			"voices":
				for x in rest:
					voices.append(int(x))
			"record":
				records.append(Array(rest).map(func(x): return [x.substr(0, 2), x[2], x.substr(3)]))
	first = SHELF + GAP * (count + 1) + 90.0
	length = maxf(length, first + cols * WIDE + 130.0)
	gate_x = length - (176.0 if pages > 0 else 46.0)
	gaze = 160.0 if rows > 1 else 90.0
	if topic != "":
		guide(topic, 14.0)
	for i in cols * rows + count:
		var niche := i < cols * rows
		var pos := niche_at(i) if niche else Vector2(SHELF + (i - cols * rows) * GAP, 0)
		at_slot.append(-1 if niche else i - cols * rows)
		slots.append(spot(pos, "", func(): touch(i), 34.0))
		slots[i].reach_up = 60.0
	if himself >= 0:                      # his own is no tablet
		at_slot[cols * rows + himself] = -1
	for r in range(1, rows):
		var left := first - WIDE * 0.5
		box(_board(), Rect2(left, -ROW * r, WIDE * cols, 12), true)
		for x: float in [left - 44.0, left + WIDE * cols - 26.0]:
			box(_board(), Rect2(x, -ROW * r + 86.0, 70, 12), true)
	for r in records:
		for l in r:
			_white.append(0.0)
	if ledge:
		box(_board(), ledge_at(), true)
	_gate = box(_board(), Rect2(gate_x, -700, 22, 700))
	_bell.stream = load("res://audio/sfx/bell_c.wav")
	_bell.bus = &"SFX"
	_bell.volume_db = -8.0
	add_child(_bell)
	if is_solved():
		settle()

func _board() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

func ledge_at() -> Rect2:
	return Rect2(first - WIDE * 0.5 - 150.0, -ROW * (rows - 1) - 88.0, 76, 10)

func niche_at(i: int) -> Vector2:
	return Vector2(first + (i % cols) * WIDE, -ROW * (i / cols))

## every name with its owner
func settle() -> void:
	at_slot.fill(-1)
	hand = -1
	for i in answer.size():
		at_slot[i] = answer[i] if answer[i] != himself else -1
	_gate.set_deferred("disabled", true)

## takes the name that stands there, or sets the one in his hand and takes what stood there
func touch(i: int) -> void:
	var was := at_slot[i]
	at_slot[i] = hand
	hand = was
	Sound.play(&"pickup" if at_slot[i] < 0 else &"tap", slots[i].global_position, 0.05)
	if hand < 0 and set_names() == names_out():
		if is_right():
			if himself < 0:
				_done()
		elif himself < 0:
			_wrong = 1.0
			Sound.play(&"shuffle", global_position + Vector2(first, -80), 0.05, 2.0)

func names_out() -> int:
	return count - (1 if himself >= 0 else 0)

func set_names() -> int:
	return range(cols * rows).filter(func(i): return at_slot[i] >= 0).size()

func is_right() -> bool:
	return range(cols * rows).all(func(i): return at_slot[i] == (answer[i] if answer[i] != himself else -1))

func _done() -> void:
	settle()
	solve()
	world.call("opened", self)

## the niche he stands at, or -1
func niche_here() -> int:
	for i in cols * rows:
		if absf(at().x - niche_at(i).x) < 44.0 and absf(at().y - niche_at(i).y) < 30.0:
			return i
	return -1

func _tick(delta: float) -> void:
	_wrong = move_toward(_wrong, 0.0, delta * 1.6)
	var open := not is_solved()
	for i in slots.size():
		slots[i].enabled = open and (hand >= 0 or at_slot[i] >= 0)
		slots[i].prompt = "ضع الاسم" if hand >= 0 else "خذ الاسم"
	if not _inside:
		if hand >= 0:                     # a name does not leave its hall
			at_slot[range(cols * rows, slots.size()).filter(func(i): return at_slot[i] < 0)[0]] = hand
			hand = -1
		_near = -1
		return
	var n := niche_here()
	if n != _near:
		_near = n
		_stood = 0.0
		if n >= 0 and not voices.is_empty():
			_bell.position = niche_at(n)
			_bell.pitch_scale = pow(2.0, NOTES[voices[n]] / 12.0)
			_bell.play()
	if himself >= 0 and open and hand < 0 and n >= 0 and answer[n] == himself and set_names() == names_out() and is_right():
		_stood += delta
		if _stood > 0.7:
			_done()
	var k := set_names() if whitens and open else 0
	for i in _white.size():
		_white[i] = move_toward(_white[i], 1.0 if i < k else 0.0, delta * 1.5)

## does a line of the record hold for these names, by niche; things and voices are where they are
func holds(line: Array, names: Array) -> bool:
	var a := _where(line[0], names)
	var b := _where(line[2], names)
	var same := a / cols == b / cols
	match line[1]:
		"=": return a == b
		"!": return a != b
		">": return same and a % cols + 1 == b % cols
		"~": return same and absi(a - b) == 1
		".": return a % cols < b % cols
	return a == b + cols

func _where(e: String, names: Array) -> int:
	return {"n": names, "t": things, "v": voices}[e[0]].find(int(e[1]))

func _draw() -> void:
	if pages > 0:
		super()
	else:
		_paint()

func _paint() -> void:
	var on := is_solved()
	for r in range(1, rows):
		var left := first - WIDE * 0.5
		Painted.slab(self, Rect2(left, -ROW * r, WIDE * cols, 14), Color(0.42, 0.3, 0.29))
		Painted.edge(self, Vector2(left, -ROW * r), WIDE * cols)
		for x: float in [left - 44.0, left + WIDE * cols - 26.0]:
			Painted.slab(self, Rect2(x, -ROW * r + 86.0, 70, 12), Color(0.42, 0.3, 0.29))
			Painted.edge(self, Vector2(x, -ROW * r + 86.0), 70)
	if ledge:
		Painted.slab(self, ledge_at(), Color(0.3, 0.2, 0.21))
	_records()
	var veiled := not on and answer.any(func(n): return n < 0 or n == himself)      # one is empty: which, is not to be seen
	for i in cols * rows:
		var p := niche_at(i)
		Painted.stand(self, Painted.of(LostNames.ART, "niche"), p + Vector2(0, 2), 142.0)
		var kept := answer[i] >= 0 and answer[i] != himself
		if veiled:
			for k in 7:                   # rubbed over with white, the way the things are
				var y := -22.0 - k * 13.0
				var half := 26.0 - absf(k - 2.5) * 2.5
				draw_line(p + Vector2(-half, y + 4), p + Vector2(half - (k % 3) * 5.0, y - 4), Color(CHALK, 0.42), 7.0, true)
		elif kept:
			var up := Vector2(0, sin(_t * 1.3 + i * 1.7) * 3.0)
			if on:
				SoftGlow.paint(self, p + Vector2(0, -64), 90.0, Color(GOLD, 0.3))
			Painted.stand(self, Painted.of(LostNames.ART, "awake" if on else "asleep"), p + up + Vector2(0, -12), 104.0)
		var c := p + Vector2(-50, -24)
		if wiped[i] and not on:           # rubbed away: a smear of white where it was
			for k in 4:
				draw_line(c + Vector2(-15 + k * 3, -9 + k * 7), c + Vector2(12 + k * 2, -13 + k * 7), Color(CHALK, 0.6), 5.0)
		elif kept or himself >= 0 or not on:
			Painted.mid(self, Painted.of(LostNames.ART, "thing%d" % things[i]), c, 44.0)
		if not voices.is_empty() and (_near == i or on):
			_wave(p + Vector2(0, -152), voices[i], 1.0 + 0.15 * sin(_t * 9.0))
		var s := p + Vector2(50, 0)
		draw_rect(Rect2(s.x - 20, s.y - 7, 40, 7), Color(0.24, 0.16, 0.17))
		if at_slot[i] >= 0:
			_tablet(at_slot[i], s + Vector2(sin(_t * 40.0) * 4.0 * _wrong, -7), 50.0)
		elif slots[i].highlighted:
			draw_rect(Rect2(s.x - 19, s.y - 52, 38, 45), Color(GOLD, 0.35 + 0.2 * sin(_t * 5.0)), false, 2.0)
	var from := SHELF - 34.0
	Painted.slab(self, Rect2(from, -8, GAP * count + 6, 8), Color(0.3, 0.2, 0.2))
	for i in range(cols * rows, slots.size()):
		if at_slot[i] >= 0:
			_tablet(at_slot[i], slots[i].position + Vector2(0, -8), 50.0)
		elif not on and i - cols * rows != himself:
			draw_rect(Rect2(slots[i].position + Vector2(-19, -53), Vector2(38, 45)), Color(CHALK, 0.14), false, 1.5)
	if hand >= 0:
		_tablet(hand, at() + Vector2(0, -74), 44.0)
	for k in 3:                          # the gate
		var h := 700.0 * (1.0 - joined)
		Painted.slab(self, Rect2(gate_x + k * 8, -h, 5, h), Color(0.5, 0.36, 0.34))
	if pages > 0:
		sheet(Vector2(length - 80.0, -110))

## a record: lines of pictures on a pale board
func _records() -> void:
	var middle := first + (cols - 1) * WIDE * 0.5
	var across := 3 if records.size() > 1 else (5 if records[0].size() > 8 else 4)      # two rows at most: more would not fit above him
	var wide := across * CELL.x
	var i := 0
	for r in records.size():
		var lines: Array = records[r]
		var high := ceilf(lines.size() / float(across)) * CELL.y
		var corner := Vector2(middle - wide * 0.5 + (r - (records.size() - 1) * 0.5) * (wide + 26.0), -ROW * (rows - 1) - 182.0 - high)
		SoftGlow.paint(self, corner + Vector2(wide, high) * 0.5, wide * 0.8, Color(0.96, 0.72, 0.55, 0.16))
		Painted.slab(self, Rect2(corner, Vector2(wide, high)).grow(9), Color(0.36, 0.25, 0.25))
		draw_rect(Rect2(corner, Vector2(wide, high)), Color(0.87, 0.79, 0.69))
		for k in lines.size():
			var c := corner + (Vector2(k % across, k / across) + Vector2(0.5, 0.5)) * CELL
			draw_rect(Rect2(c - CELL * 0.5, CELL).grow(-3), Color(0.93, 0.87, 0.78))
			_line(lines[k], c)
			if _white[i] > 0.0:
				draw_rect(Rect2(c - CELL * 0.5, CELL).grow(-3), Color(CHALK, smoothstep(0.0, 1.0, _white[i])))
			i += 1

func _frame(r: Rect2) -> void:
	draw_rect(r, Color(0.42, 0.29, 0.29, 0.22))
	draw_rect(r, Color(0.3, 0.19, 0.2), false, 2.5)

func _line(l: Array, c: Vector2) -> void:
	var ink := Color(0.3, 0.19, 0.2)
	match l[1]:
		"=", "!":
			_frame(Rect2(c - Vector2(46, 26), Vector2(92, 52)))
			_sign(l[0], c + Vector2(-21, 0), 38.0)
			_sign(l[2], c + Vector2(21, 0), 38.0)
			if l[1] == "!":
				draw_line(c + Vector2(-50, 30), c + Vector2(50, -30), Color(0.94, 0.88, 0.8), 9.0, true)
				draw_line(c + Vector2(-50, 30), c + Vector2(50, -30), Color(0.76, 0.14, 0.12), 5.0, true)
		"^":
			for k in 2:
				_frame(Rect2(c + Vector2(-24, -37 + k * 37), Vector2(48, 37)))
				_sign(l[k * 2], c + Vector2(0, -18.5 + k * 37), 32.0)
		_:
			var off := 40.0 if l[1] == "." else 23.0
			var up := -7.0 if l[1] == "~" else 0.0
			for k in 2:
				var m := c + Vector2(-off if k == 0 else off, up)
				_frame(Rect2(m - Vector2(23, 25), Vector2(46, 50)))
				_sign(l[k * 2], m, 38.0)
			if l[1] == ".":
				for k in 3:
					draw_circle(c + Vector2(-9 + k * 9, 0), 2.8, ink)
			elif l[1] == "~":
				var y := c.y + 28.0
				draw_line(Vector2(c.x - 24, y), Vector2(c.x + 24, y), ink, 2.5, true)
				for s: float in [-1.0, 1.0]:
					draw_polyline(PackedVector2Array([Vector2(c.x + s * 17, y - 6), Vector2(c.x + s * 25, y), Vector2(c.x + s * 17, y + 6)]), ink, 2.5, true)

func _sign(e: String, c: Vector2, size: float) -> void:
	var n := int(e[1])
	match e[0]:
		"n":
			_tablet(n, c + Vector2(0, size * 0.5), size)
		"t":
			Painted.mid(self, Painted.of(LostNames.ART, "thing%d" % n), c, size)
		"v":
			_wave(c, n, size / 38.0)

## a name, standing on `foot`
func _tablet(n: int, foot: Vector2, tall: float) -> void:
	if n == himself:                      # the one that stands for him: his own cloak
		var f: Texture2D = load("res://characters/wanderer/wanderer_frames.tres").get_frame_texture(&"idle", 0)
		Painted.stand(self, f, foot + Vector2(0, tall * 0.78), tall * 2.6)
		return
	Painted.stand(self, Painted.of(LostNames.ART, "tablet"), foot, tall)
	var c := foot + Vector2(-tall * 0.03, -tall * 0.47)
	for stroke: Array in SIGNS[n]:
		draw_polyline(PackedVector2Array(stroke.map(func(p): return c + p * tall * 0.25)), INKS[n], maxf(tall * 0.075, 2.4), true)

func _wave(c: Vector2, n: int, k: float) -> void:
	for i in 5:
		var h: float = (4.0 + WAVES[n][i] * 5.6) * k
		var r := Rect2(c.x + (i - 2) * 7.4 * k - 2.6 * k, c.y - h * 0.5, 5.2 * k, h)
		draw_rect(r.grow(1.6), Color(0.2, 0.1, 0.1))
		draw_rect(r, VOICE)
