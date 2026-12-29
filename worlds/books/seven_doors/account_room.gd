class_name AccountRoom
extends SideRoom
## A room told seven ways. Things stand in a row in it, and nobody knows any longer which stood where. Each door leads
## into the same room as one telling has it: other boards are there, and the things as that telling gives them, always
## bent in its own way. No one telling is right alone. In the room itself he sets the things as they must have been, and
## tries the lock (tools/find_accounts.cpp for the tellings, tools/find_seven_ways.cpp for the boards and doors).

const CELL := 100.0
const ROW := 90.0
const LEFT := 140.0
const THICK := 12.0
const EYE := -215.0
const COLS := 12
const ROWS := 6
const INK := Sleepers.INK
const NAMES := ["ما يُقال", "ما يُخفى", "ما يتذكره الشاهد", "ما يراه الغريب", "ما يُكتب", "ما يُمحى", "ما يُنسى"]
const TINTS := [Color(0.93, 0.72, 0.36), Color(0.56, 0.5, 0.78), Color(0.5, 0.72, 0.62), Color(0.86, 0.5, 0.44), Color(0.45, 0.62, 0.84), Color(0.85, 0.85, 0.88), Color(0.72, 0.6, 0.5)]
const DYES := [Color(0.86, 0.3, 0.27), Color(0.33, 0.52, 0.88), Color(0.36, 0.7, 0.4)]
const SHAPES := ["clock", "lamp", "jar", "chest"]      ## the first two are tall
const SHAPE_COUNT := 4

@export var topics: PackedStringArray = []
@export_multiline var map := ""
@export_multiline var told := ""
@export var page_key := ""
@export var page_column := 0
var truth: Array[Vector2i] = []        ## each thing: its shape and its colour
var set_: Array[Vector2i] = []         ## as he has set them
var doors: Array[int] = []             ## which telling each door leads into
var cells: Array[Vector2i] = []        ## where each door stands
var tellings := {}                     ## by telling: what it shows in each place, two signs each
var boards: Array[Dictionary] = [{}]   ## of the room, then of each door's telling
var now := 0                           ## 0 the room itself, else a door's telling
var seen: Array[int] = []
var barred := false                    ## a wrong try holds the lock until he has gone through a door again
var gate_x := 0.0
var reading := false
var _floors := {}
var _rungs: Array[CollisionShape2D] = []
var _things: Array[Interactable] = []
var _ways: Array[Interactable] = []
var _lock: Interactable
var _book: Interactable
var _gate: CollisionShape2D
var _new := 1.0
var _here := 0.0
var _shut := 0.0
var _font: Font

func _build() -> void:
	gaze = 128.0
	_font = load("res://resources/fonts/text_bold.tres")
	var row := ROWS - 1
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		if w[0] == "door":
			cells.append(Vector2i(int(w[2]), int(w[1])))
			boards.append({})
			row = ROWS - 1
		elif w[0] == "row":
			for c in COLS:
				if w[1][c] == "#":
					boards[-1][Vector2i(c, row)] = true
			row -= 1
	for l: String in told.strip_edges().split("\n"):
		var w := l.split(" ", false)
		if w[0] == "is":
			for k in range(1, w.size()):
				truth.append(_thing(w[k]))
		else:
			doors.append(int(w[1]))
			tellings[int(w[1])] = w.slice(2)
	gate_x = LEFT + COLS * CELL + 110.0
	length = maxf(length, gate_x + 60.0)
	for i in topics.size():
		guide(topics[i], 40.0 + 58.0 * i)
	var used := {}
	for b in boards:
		used.merge(b)
	for c: Vector2i in used:
		_floors[c] = box(_body(), Rect2(LEFT + c.x * CELL, foot(c).y, CELL, THICK), true)
	for i in truth.size():
		_things.append(spot(Vector2(place(i), 0), "بدّل الشيء", func(): change(i, false), 40.0))
		_things.append(spot(Vector2(place(i) + CELL, 0), "بدّل لونه", func(): change(i, true), 40.0))
	for k in cells.size():
		_ways.append(spot(foot(cells[k]), "ادخل", func(): enter(k + 1), 36.0))
		if world.call("event", "seen_%s_%d" % [key, k]):
			seen.append(k + 1)
	_book = spot(Vector2(LEFT + COLS * CELL + 10, 0), "افتح السجل", func(): _read(), 26.0)
	_lock = spot(Vector2(gate_x - 34, 0), "جرّب القفل", turn, 32.0)
	box(_body(), Rect2(LEFT - 20, -800, 20, 800 - 130))
	_gate = box(_body(), Rect2(gate_x, -800, 20, 800))
	if page_key != "" and not ProgressManager.has(world.book_id, "items", page_key):
		var p := Pickup.new()
		p.key = page_key
		p.position = foot(Vector2i(page_column, 5)) + Vector2(0, -58)
		add_child(p)
		for k in range(1, 8):            # steps to climb by once the lock is open, so it can always be reached
			_rungs.append(box(_body(), Rect2(p.position.x - 30, -60.0 * k, 60, 8), true))
	for i in truth.size():
		set_.append(truth[i] if is_solved() else Vector2i.ZERO)
	_stand()

func _thing(s: String) -> Vector2i:
	return Vector2i(int(s[0]), "abc".find(s[1]))

func _body() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

## the middle of a cell, on what stands there
func foot(c: Vector2i) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * CELL, -ROW * c.y)

func place(i: int) -> float:
	return LEFT + (COLS * 0.5 - truth.size() + 2.0 * i + 0.5) * CELL

func _stand() -> void:
	for c: Vector2i in _floors:
		_floors[c].set_deferred("disabled", not boards[now].has(c))
	for r in _rungs:
		r.set_deferred("disabled", not is_solved())
	_gate.set_deferred("disabled", is_solved())
	for s in _things:
		s.enabled = now == 0 and not is_solved()
	_lock.enabled = now == 0 and not is_solved() and not barred
	_book.enabled = now == 0
	for k in _ways.size():
		_ways[k].prompt = "ارجع للغرفة" if now == k + 1 else "ادخل"

func enter(k: int) -> void:
	now = 0 if now == k else k
	_new = 0.0
	reading = false
	if now > 0:
		barred = false
		if now not in seen:
			seen.append(now)
			ProgressManager.set_event(world.book_id, "seen_%s_%d" % [key, now - 1], true)
		world.get_node("UI/HUD").show_title(NAMES[doors[now - 1]])
	Sound.play(&"gate", world.wanderer.global_position, 0.12)
	_stand()

func change(i: int, colour: bool) -> void:
	if now > 0 or is_solved():
		return
	if colour:
		set_[i].y = (set_[i].y + 1) % DYES.size()
	else:
		set_[i].x = (set_[i].x + 1) % SHAPE_COUNT
	Sound.play(&"tap", global_position + Vector2(place(i), -40), 0.1)

func turn() -> void:
	if now > 0 or is_solved() or barred:
		return
	reading = false
	if set_ == truth:
		solve()
		world.call("opened", self)
	else:
		barred = true
		_shut = 1.0
		Sound.play(&"skid", _lock.global_position)
	_stand()

func _read() -> void:
	reading = not reading
	Sound.play(&"page", _book.global_position, 0.1)

func _tick(delta: float) -> void:
	_new = minf(1.0, _new + delta * 2.6)
	_shut = maxf(0.0, _shut - delta * 2.0)
	if not _inside:
		_here = 0.0
		reading = false
		if now > 0:                      # nobody leaves the room still inside a telling
			now = 0
			_stand()
		return
	if absf(at().x - _book.position.x) > 40.0:
		reading = false
	_here += delta
	if _here > 0.6:                      # the view holds still, the whole room in it
		var cam := world.wanderer.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)

func _draw() -> void:
	var tint: Color = Color(0.86, 0.72, 0.56) if now == 0 else TINTS[doors[now - 1]]
	var hall := Rect2(LEFT, -570, COLS * CELL, 570)
	draw_rect(hall, Color(tint.lerp(Color(0.1, 0.06, 0.07), 0.8), 0.86))
	if now > 0:
		draw_rect(hall.grow(-5), Color(tint, 0.8), false, 5.0)
	draw_rect(hall, Color(1.0, 0.94, 0.8, 0.5 * (1.0 - _new)))
	for c: Vector2i in boards[now]:
		draw_texture_rect(Painted.of(SevenDoors.ART, "deck"), Rect2(foot(c) - Vector2(CELL * 0.5, 2), Vector2(CELL, 16)), false, Color.WHITE if now == 0 else tint.lightened(0.45))
	for k in _ways.size():
		_door(k)
	for k in _rungs.size():
		if joined > 0.0:
			draw_texture_rect(Painted.of(SevenDoors.ART, "deck"), Rect2(foot(Vector2i(page_column, 0)).x - 30, -60.0 * (k + 1) - 2, 60, 10), false, Color(1, 1, 1, joined))
	for i in truth.size():
		var p := Vector2(place(i), 0)
		Painted.stand(self, Painted.of(SevenDoors.ART, "plinth"), p + Vector2(0, 3), 18.0)
		if now == 0:
			_piece(set_[i], p + Vector2(0, -14), 1.0)
			_dye(i)
			if _things[i * 2].highlighted:
				SoftGlow.paint(self, p + Vector2(0, -36), 64.0, Color(1.0, 0.86, 0.6, 0.4))
	if now > 0:
		_telling(doors[now - 1], func(i: int) -> Vector2: return Vector2(place(i), -14), 1.0)
	_shut_box()
	Painted.slab(self, Rect2(LEFT - 20, -800, 20, 800 - 130), Color(0.5, 0.33, 0.26))
	var up := 800.0 * (1.0 - joined)
	Painted.slab(self, Rect2(gate_x, -up, 20, up), Color(0.5, 0.33, 0.26))
	if reading:
		_ledger()

func _door(k: int) -> void:
	var p := foot(cells[k])
	var tint: Color = TINTS[doors[k]]
	var back := now == k + 1
	SoftGlow.paint(self, p + Vector2(0, -36), 78.0, Color(tint, 0.7 if _ways[k].highlighted else (0.5 if back else 0.22)))
	if p.y < 0.0 and not boards[now].has(cells[k]):       # it hangs by two cords while nothing is under it
		for x: float in [-18.0, 18.0]:
			draw_line(p + Vector2(x, -70), p + Vector2(x, -88), Color(0.85, 0.72, 0.5, 0.7), 2.0, true)
	Painted.stand(self, Painted.of(SevenDoors.ART, "door_open" if back else "door"), p + Vector2(0, 1), 78.0, tint.lightened(0.25))
	_sign(doors[k], p + Vector2(0, -52), 9.0, INK)
	if k + 1 in seen:
		draw_circle(p + Vector2(0, -84), 3.5, Color(1.0, 0.9, 0.6))

## each telling's own mark, so a door is known by more than its colour
func _sign(d: int, o: Vector2, r: float, col: Color) -> void:
	match d:
		0: draw_colored_polygon(PackedVector2Array([o + Vector2(-r, -r * 0.7), o + Vector2(r, -r * 0.7), o + Vector2(r, r * 0.4), o + Vector2(0, r * 0.4), o + Vector2(-r * 0.6, r), o + Vector2(-r * 0.5, r * 0.4), o + Vector2(-r, r * 0.4)]), col)
		1: draw_arc(o, r * 0.8, 0.0, PI, 12, col, 2.5, true)
		2:
			draw_arc(o, r * 0.8, 0.0, TAU, 18, col, 2.5, true)
			draw_circle(o, r * 0.35, col)
		3:
			draw_line(o + Vector2(-r, 0), o + Vector2(r, 0), col, 2.5, true)
			for s: float in [-1.0, 1.0]:
				draw_polyline(PackedVector2Array([o + Vector2(s * r * 0.4, -r * 0.6), o + Vector2(s * r, 0), o + Vector2(s * r * 0.4, r * 0.6)]), col, 2.5, true)
		4: draw_polyline(PackedVector2Array([o + Vector2(-r, r * 0.6), o + Vector2(-r * 0.4, -r * 0.6), o + Vector2(0.1 * r, r * 0.6), o + Vector2(r * 0.5, -r * 0.6), o + Vector2(r, r * 0.6)]), col, 2.5, true)
		5:
			draw_line(o + Vector2(-r, -r) * 0.8, o + Vector2(r, r) * 0.8, col, 3.0, true)
			draw_line(o + Vector2(-r, r) * 0.8, o + Vector2(r, -r) * 0.8, col, 3.0, true)
		6:
			for s in 3:
				draw_circle(o + Vector2((s - 1) * r * 0.8, 0), r * 0.24, col)

## one thing, its colour told by a mark on it as well
func _piece(t: Vector2i, p: Vector2, k: float) -> void:
	Painted.stand(self, Painted.of(SevenDoors.ART, "%s_%d" % [SHAPES[t.x], t.y]), p, (62.0 if t.x < 2 else 40.0) * k)

func _dye(i: int) -> void:
	var p := Vector2(place(i) + CELL, 0)
	if _things[i * 2 + 1].highlighted:
		SoftGlow.paint(self, p + Vector2(0, -24), 56.0, Color(DYES[set_[i].y], 0.7))
	Painted.stand(self, Painted.of(SevenDoors.ART, "dye"), p + Vector2(0, 2), 40.0)
	draw_circle(p + Vector2(0, -30), 7.0, DYES[set_[i].y])

## what a telling shows; where says the foot of each place
func _telling(d: int, where: Callable, k: float) -> void:
	var t: PackedStringArray = tellings[d]
	for i in t.size():
		var p: Vector2 = where.call(i)
		var s := t[i]
		match d:
			0, 6:
				if s != "--":
					_piece(_thing(s), p, k)
			1: Painted.stand(self, Painted.of(SevenDoors.ART, "covered" if s[0] == "?" else "nothing"), p, (52.0 if s[0] == "?" else 16.0) * k)
			2: Painted.stand(self, Painted.of(SevenDoors.ART, "shade_tall" if s[0] == "T" else "shade_short"), p, (62.0 if s[0] == "T" else 36.0) * k)
			3: Painted.stand(self, Painted.of(SevenDoors.ART, "cloth_red" if s[1] == "a" else "cloth_grey"), p, 38.0 * k)
			4:
				draw_circle(p + Vector2(0, -20) * k, 7.0 * k, Color(0.93, 0.89, 0.8))
				if s[0] == "=":
					var q: Vector2 = where.call(i + 1)
					var line := PackedVector2Array()
					for j in 13:
						line.append((p + Vector2(0, -20) * k).lerp(q + Vector2(0, -20) * k, j / 12.0) + Vector2(0, 12.0 * k * sin(PI * j / 12.0)))
					draw_polyline(line, INK, 6.0 * k, true)
					draw_polyline(line, Color(0.95, 0.8, 0.5), 3.5 * k, true)
			5:
				_piece(_thing(s), p, k)
				for x: float in [-1.0, 1.0]:
					draw_line(p + Vector2(-24 * x, -52) * k, p + Vector2(24 * x, -4) * k, Color(0.96, 0.96, 1.0, 0.85), 3.5 * k, true)

func _shut_box() -> void:
	var p := _book.position
	SoftGlow.paint(self, p + Vector2(0, -40), 56.0, Color(1.0, 0.86, 0.6, 0.6 if _book.highlighted else 0.15))
	Painted.stand(self, Painted.of(SevenDoors.ART, "ledger"), p + Vector2(0, 2), 62.0)
	var q := _lock.position + Vector2(3.0 * sin(_t * 60.0) * _shut, 0)
	SoftGlow.paint(self, q + Vector2(0, -40), 56.0, Color(1.0, 0.4, 0.3, 0.45) if barred else Color(1.0, 0.86, 0.6, 0.6 if _lock.highlighted else 0.15))
	Painted.stand(self, Painted.of(SevenDoors.ART, "lock_barred" if barred else "lock"), q + Vector2(0, 2), 66.0)

## the tellings he has been in, one under another, to be compared
func _ledger() -> void:
	var n := truth.size()
	var high := 60.0
	var wide := 220.0 + n * 92.0
	var o := Vector2(_book.position.x - 150.0 - wide * 0.5, -546.0)
	draw_rect(Rect2(o, Vector2(wide, seen.size() * high + 56.0)).grow(4), INK)
	draw_rect(Rect2(o, Vector2(wide, seen.size() * high + 56.0)), Color(0.24, 0.18, 0.18, 0.985))
	_words(o + Vector2(0, 32), "السجل" if not seen.is_empty() else "لم تدخل باباً بعد", 24, wide, Color(1.0, 0.86, 0.6))
	for r in seen.size():
		var d: int = doors[seen[r] - 1]
		var y := o.y + 50.0 + r * high
		draw_rect(Rect2(o.x + 6, y, wide - 12, high - 5), TINTS[d].lerp(Color(0.12, 0.09, 0.1), 0.7))
		_sign(d, Vector2(o.x + wide - 26, y + high * 0.5), 9.0, TINTS[d])
		_words(Vector2(o.x + wide - 212, y + high * 0.5 + 6), NAMES[d], 19, 172.0, TINTS[d].lightened(0.3))
		_telling(d, func(i: int) -> Vector2: return Vector2(o.x + 50.0 + i * 92.0, y + high - 10.0), 0.72)

func _words(p: Vector2, s: String, fs: int, wide: float, col: Color) -> void:
	s = tr(s)
	draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_CENTER, wide, Lang.fit(_font, s, fs, wide), col, TextServer.JUSTIFICATION_NONE, Lang.direction())
