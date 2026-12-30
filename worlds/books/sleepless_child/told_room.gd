class_name ToldRoom
extends SideRoom
## A room of the child who does not sleep: a tale told in pictures. A picture covers a part of the room, and there only its
## own boards are, and its own gaps; where two overlap, the one told later is the one that is. At a picture's toy it is
## told again, and so comes last. The child is met in several places, and each meeting but the last adds a picture to the
## tale's end. The last opens the way (tools/find_told_room.cpp).

const CELL := 100.0
const ROW := 90.0
const LEFT := 140.0
const THICK := 12.0
const EYE := -215.0
const COLS := 12
const ROWS := 6
const INK := Sleepers.INK
const TOYS := ["ball", "boat", "kite", "drum", "star", "bell"]
const TINTS := [Color(0.93, 0.45, 0.4), Color(0.4, 0.68, 0.9), Color(0.55, 0.8, 0.45), Color(0.95, 0.72, 0.35), Color(0.75, 0.58, 0.92), Color(0.45, 0.82, 0.78)]

@export var topic := ""
@export_multiline var map := ""
@export var page_key := ""              ## a hidden page over the top row, and the column it is in
@export var page_column := 0
var base := {}                          ## the room's own boards, by cell (column, row)
var pics: Array = []                    ## each {"at": Rect2i of cells, its lowest row first, "toy": cell, "boards": {cell: true}}
var child: Array[Vector2i] = []         ## where the child is met, one after another
var first := 1                          ## how many pictures the tale begins with
var tale: Array[int] = []               ## the pictures, in the order they were told
var met := 0
var gate_x := 0.0
var _floors := {}                       ## by cell
var _rungs: Array[CollisionShape2D] = []
var _toys: Array[Interactable] = []
var _kid: Interactable
var _gate: CollisionShape2D
var _new := 1.0                         ## how far the picture told last has unfolded
var _kid_seen := Vector2.ZERO
var _here := 0.0

func _build() -> void:
	gaze = 128.0
	var row := ROWS - 1
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		match w[0]:
			"row":
				for c in COLS:
					if w[1][c] == "#":
						base[Vector2i(c, row)] = true
				row -= 1
			"first": first = int(w[1])
			"pic":
				var r := Rect2i(int(w[1]), int(w[2]), int(w[3]), int(w[4]))
				var b := {}
				var lines := w[7].split("/")
				for y in r.size.y:
					for x in r.size.x:
						if lines[y][x] == "#":
							b[Vector2i(r.position.x + x, r.end.y - 1 - y)] = true
				pics.append({"at": r, "toy": Vector2i(int(w[6]), int(w[5])), "boards": b})
			"child": child.append(Vector2i(int(w[2]), int(w[1])))
	gate_x = LEFT + COLS * CELL
	length = maxf(length, gate_x + 60.0)
	if topic != "":
		guide(topic, 40.0)
	if topic == "told":
		guide("told_child", 100.0)
	var used := base.duplicate()
	for p: Dictionary in pics:
		used.merge(p.boards)
	for c: Vector2i in used:              # each by itself, so he can be dropped through one alone
		_floors[c] = box(_body(), Rect2(LEFT + c.x * CELL, foot(c).y, CELL, THICK), true)
	for i in pics.size():
		_toys.append(spot(foot(pics[i].toy), "احكِها من جديد", func(): tell(i), 36.0))
	_kid = spot(Vector2.ZERO, "اسمعه", listen, 36.0)
	box(_body(), Rect2(LEFT - 20, -800, 20, 800 - 130))
	_gate = box(_body(), Rect2(gate_x, -800, 20, 800))
	if page_key != "" and not ProgressManager.has(world.book_id, "items", page_key):
		var p := Pickup.new()
		p.key = page_key
		p.position = foot(Vector2i(page_column, 5)) + Vector2(0, -58)
		add_child(p)
		for k in range(1, 8):            # stars to climb by once the room is still, so it can always be reached
			_rungs.append(box(_body(), Rect2(p.position.x - 30, -60.0 * k, 60, 8), true))
	met = child.size() if is_solved() else 0
	tale.assign(range(pics.size() if is_solved() else first))
	_kid_seen = foot(child[mini(met, child.size() - 1)])
	_stand()

func _body() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

## the middle of a cell, on what stands there
func foot(c: Vector2i) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * CELL, -ROW * c.y)

## is there a board, as the tale now goes
func board(c: Vector2i) -> bool:
	for k in range(tale.size() - 1, -1, -1):
		if pics[tale[k]].at.has_point(c):
			return pics[tale[k]].boards.has(c)
	return base.has(c)

func _stand() -> void:
	for c: Vector2i in _floors:
		_floors[c].set_deferred("disabled", not board(c))
	for r in _rungs:
		r.set_deferred("disabled", not is_solved())
	_gate.set_deferred("disabled", is_solved())
	for i in _toys.size():
		_toys[i].enabled = i in tale and tale[-1] != i and not is_solved()
	_kid.enabled = not is_solved()
	_kid.position = foot(child[mini(met, child.size() - 1)])

func tell(i: int) -> void:
	if is_solved() or i not in tale or tale[-1] == i:
		return
	tale.erase(i)
	tale.append(i)
	_new = 0.0
	Sound.play(&"page", world.wanderer.global_position, 0.12)
	_stand()

## he owns to what he is afraid to lose, and the tale grows by it
func listen() -> void:
	if is_solved():
		return
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(_kid.global_position + Vector2(0, -30), 18, Color(1.0, 0.9, 0.6), 50.0)
	met += 1
	if tale.size() < pics.size():
		tale.append(tale.size())
		_new = 0.0
	if met == child.size():
		solve()
		world.call("opened", self)
	else:
		Sound.play(&"lantern", _kid.global_position)
	_stand()

func _tick(delta: float) -> void:
	_new = minf(1.0, _new + delta * 3.2)
	_kid_seen = _kid_seen.lerp(_kid.position, 1.0 - exp(-delta * 5.0))
	if not _inside:
		_here = 0.0
		return
	_here += delta
	if _here > 0.6:                      # the view holds still, the whole room in it
		var cam := world.wanderer.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)

func _draw() -> void:
	draw_rect(Rect2(LEFT, -570, COLS * CELL, 570), Color(0.09, 0.08, 0.17, 0.72))
	for c: Vector2i in base:
		draw_texture_rect(Painted.of(SleeplessChild.ART, "deck"), Rect2(foot(c) - Vector2(CELL * 0.5, 2), Vector2(CELL, 16)), false, Color(0.86, 0.78, 0.7))
	for k in tale.size():
		_picture(tale[k], smoothstep(0.0, 1.0, _new) if k == tale.size() - 1 else 1.0)
	for i in tale:
		_toy(i)
	for k in _rungs.size():
		if joined > 0.0:
			Painted.mid(self, Painted.of(SleeplessChild.ART, "star"), Vector2(foot(Vector2i(page_column, 0)).x, -60.0 * (k + 1) + 4), 22.0, Color(1, 1, 1, joined))
	_strip()
	SoftGlow.paint(self, _kid_seen + Vector2(0, -30), 96.0, Color(1.0, 0.86, 0.55, 0.75 if _kid.highlighted else 0.5))
	Painted.stand(self, Painted.of(SleeplessChild.ART, "child_asleep" if is_solved() else "child"), _kid_seen + Vector2(0, 1.0 + (0.0 if is_solved() else 2.0 * sin(_t * 2.4) - 2.0)), 54.0)
	Painted.slab(self, Rect2(LEFT - 20, -800, 20, 800 - 130), Color(0.6, 0.45, 0.5))
	var up := 800.0 * (1.0 - joined)
	Painted.slab(self, Rect2(gate_x, -up, 20, up), Color(0.6, 0.45, 0.5))

func _picture(i: int, a: float) -> void:
	var r: Rect2i = pics[i].at
	var tint: Color = TINTS[i]
	var q := Rect2(LEFT + r.position.x * CELL, -ROW * r.end.y + THICK + 3.0, r.size.x * CELL, r.size.y * ROW)
	q = q.grow_individual(0, (1.0 - a) * 14.0, 0, 0)
	var paper := tint.lerp(Color(0.1, 0.09, 0.17), 0.76)
	draw_rect(Rect2(q.position + Vector2(5, 5), q.size), Color(0, 0, 0, 0.25 * a))
	draw_rect(q, Color(paper, a))
	Painted.mid(self, Painted.of(SleeplessChild.ART, TOYS[i]), q.get_center(), minf(q.size.y * 0.72, 190.0), Color(tint, 0.13 * a))
	draw_rect(q.grow(-3.0), Color(tint, 0.95 * a), false, 3.0)
	for p: Vector2 in [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]:
		draw_circle(p + (q.get_center() - p).sign() * 11.0, 4.0, Color(tint.lightened(0.4), a))
	for c: Vector2i in pics[i].boards:
		draw_texture_rect(Painted.of(SleeplessChild.ART, "deck"), Rect2(foot(c) - Vector2(CELL * 0.5, 2), Vector2(CELL, 16)), false, Color(tint.lightened(0.35), a))

func _toy(i: int) -> void:
	var p := foot(pics[i].toy)
	var last: bool = tale[-1] == i
	if pics[i].toy.y > 0 and not board(pics[i].toy):     # it hangs by a thread while nothing is under it
		draw_line(p + Vector2(0, -50), p + Vector2(0, -88), Color(Sleepers.PALE, 0.7), 2.0, true)
	SoftGlow.paint(self, p + Vector2(0, -28), 62.0, Color(TINTS[i].lightened(0.3), 0.7 if _toys[i].highlighted else (0.1 if last else 0.32)))
	Painted.stand(self, Painted.of(SleeplessChild.ART, TOYS[i]), p + Vector2(0, 2), 50.0, Color(0.55, 0.55, 0.6) if last else Color.WHITE)

## the tale as it goes, first to last: each picture small, with the whole of its boards, though others cover it below
func _strip() -> void:
	var u := Vector2(9.0, 7.0)
	var wide := COLS * u.x + 40.0
	var o := Vector2(LEFT + COLS * CELL * 0.5 - tale.size() * wide * 0.5, -558.0)
	draw_rect(Rect2(o - Vector2(8, 4), Vector2(tale.size() * wide + 10, 46)), Color(0.06, 0.05, 0.11, 0.86))
	for k in tale.size():
		var i := tale[k]
		var q := o + Vector2(k * wide + 26.0, 1.0)
		Painted.mid(self, Painted.of(SleeplessChild.ART, TOYS[i]), q + Vector2(-14, 18), 24.0)
		draw_rect(Rect2(q, Vector2(COLS, ROWS - 1) * u), Color(1, 1, 1, 0.07))
		var r: Rect2i = pics[i].at
		draw_rect(Rect2(q + Vector2(r.position.x, ROWS - r.end.y) * u, Vector2(r.size) * u), Color(TINTS[i], 0.42))
		for c: Vector2i in pics[i].boards:
			var a := q + Vector2(c.x, ROWS - c.y) * u
			draw_line(a, a + Vector2(u.x, 0), Color.WHITE, 2.0)
