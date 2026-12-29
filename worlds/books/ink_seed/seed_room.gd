class_name SeedRoom
extends SideRoom
## A room of the garden of ink. A seed planted in one of its beds gives the whole room the law of an earlier book, and the
## laws work on the ledges one after another, in the order they were planted. Buds open only in the moon's light, with no ledge
## anywhere over them, and shut again whenever a seed goes in or out (tools/find_seeds.cpp).

const CELL := 100.0
const ROW := 90.0
const LEFT := 200.0
const EYE := -215.0
const COLS := 12
const ROWS := 5
const INK := Color(0.05, 0.06, 0.13)
const GOLD_INK := Color(0.96, 0.75, 0.34)
const LAWS := ["بذرة المرايا", "بذرة البحر المقلوب", "بذرة الظل", "بذرة الرسالة", "بذرة الآلات", "بذرة الحديقة", "بذرة الأمس", "بذرة المدينة النائمة"]
const TELL := ["يمين الغرفة يصير يسارها.", "أعلى الرفوف يصير أسفلها.", "لكل رف ظل إلى يمينه يُمشى عليه.", "نصف الغرفة الأيمن ينطوي فوق الأيسر.",
	"كل الرفوف تدور ثلاث خطوات إلى اليمين، وما يخرج يعود من اليسار.", "ينبت فوق كل رف رف آخر.", "تعود الرفوف كما كانت قبل القانون الأخير، وتبقى الحالية معها.", "تغوص كل الرفوف طابقاً، والأسفل يغيب."]

@export var topics: PackedStringArray = []
@export_multiline var map := ""
@export var gives := 2                             ## how many of the laws' seeds he has from here on
@export var page_key := ""
@export var page_column := 0
var first := 0                                      ## the ledges, a bit for each cell
var now := 0
var beds: Array[Vector2i] = []
var buds: Array[Vector2i] = []
var base: Array[int] = []                           ## laws already on the room
var planted: Array[Vector2i] = []                   ## bed, law, in their order
var open: Array[bool] = []
var gate_x := 0.0
var _was := 0
var _floors := {}
var _rungs: Array[CollisionShape2D] = []
var _spots: Array[Interactable] = []
var _again: Interactable
var _gate: CollisionShape2D
var _new := 1.0
var _here := 0.0
var _bloom: Array[float] = []
var shut_art := "bud"
var open_art := "bud_open"

func _build() -> void:
	gaze = 128.0
	_read(map)
	gate_x = LEFT + COLS * CELL + 70.0
	length = maxf(length, gate_x + 60.0)
	for i in topics.size():
		guide(topics[i], 32.0 + 50.0 * i)
	for r in range(1, ROWS):
		for c in COLS:
			_floors[Vector2i(c, r)] = box(_body(), Rect2(LEFT + c * CELL, -ROW * r, CELL, 12), true)
	_again = spot(Vector2(LEFT + COLS * CELL + 26, 0), "ابدأ من جديد", again, 22.0)
	_places()
	var wall_ := _body()
	box(wall_, Rect2(LEFT - 14, -800, 14, 800 - 130))
	_gate = box(wall_, Rect2(gate_x, -800, 20, 800))
	for k in (range(1, 8) if page_key != "" else []):
		_rungs.append(box(_body(), Rect2(foot(Vector2i(page_column, 0)).x - 30, -60.0 * k, 60, 8), true))
	if is_solved():
		for p in String(ProgressManager.book(world.book_id).events.get("seeds_" + key, "")).split(",", false):
			planted.append(Vector2i(int(p.get_slice("-", 0)), int(p.get_slice("-", 1))))
		_page()
	_law()
	if is_solved():
		open.fill(true)

func _read(text: String) -> void:
	first = 0
	beds.clear()
	buds.clear()
	base.clear()
	var row := ROWS - 1
	for l: String in text.strip_edges().split("\n"):
		var w := l.split(" ", false)
		match w[0]:
			"row":
				for c in COLS:
					if w[1][c] == "#":
						first |= bit(Vector2i(c, row))
				row -= 1
			"bed": beds.append(Vector2i(int(w[2]), int(w[1])))
			"bud": buds.append(Vector2i(int(w[2]), int(w[1])))
			"base": base.assign(Array(w[1].split("")).map(func(k): return int(k)))
	open.resize(buds.size())
	open.fill(false)
	_bloom.resize(buds.size())
	_bloom.fill(0.0)

func _places() -> void:
	for s in _spots:
		s.queue_free()
	_spots.clear()
	for i in beds.size():
		_spots.append(spot(foot(beds[i]), "ازرع", func(): use(i), 38.0))

func _body() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

static func bit(c: Vector2i) -> int:
	return 1 << (c.y * COLS + c.x)

func foot(c: Vector2i) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * CELL, -ROW * c.y)

## what a law makes of the ledges `m`, that were `before` ahead of the last one
static func under(law: int, m: int, before: int) -> int:
	var out := 0
	for r in range(1, ROWS):
		for c in COLS:
			var at_ := Vector2i(c, r)
			if m & bit(at_) == 0:
				continue
			match law:
				0: out |= bit(Vector2i(COLS - 1 - c, r))
				1: out |= bit(Vector2i(c, ROWS - r))
				2: out |= bit(at_) | (bit(at_ + Vector2i(1, 0)) if c + 1 < COLS else 0)
				3: out |= bit(Vector2i(mini(c, COLS - 1 - c), r))
				4: out |= bit(Vector2i((c + 3) % COLS, r))
				5: out |= bit(at_) | (bit(at_ + Vector2i(0, 1)) if r + 1 < ROWS else 0)
				6: out |= bit(at_)
				7: out |= bit(at_ - Vector2i(0, 1)) if r > 1 else 0
	return out | before if law == 6 else out

func held() -> Array[int]:
	var out: Array[int] = []
	for k in int(world.call("seeds")):
		if not k in base and not planted.any(func(p): return p.y == k):
			out.append(k)
	return out

func again() -> void:
	if is_solved():
		return
	Sound.play(&"shuffle", global_position + _again.position)
	planted.clear()
	_law()

func use(i: int) -> void:
	if is_solved():
		return
	for k in planted.size():
		if planted[k].x == i:
			planted.remove_at(k)
			Sound.play(&"pickup", _spots[i].global_position)
			_law()
			return
	world.call("choose", self, i)

func plant(i: int, law: int) -> void:
	if is_solved() or not law in held() or planted.any(func(p): return p.x == i):
		return
	planted.append(Vector2i(i, law))
	Sound.play(&"reveal", _spots[i].global_position, 0.1, -6.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(_spots[i].global_position + Vector2(0, -20), 14, GOLD_INK, 40.0)
	_law()

## the ledges as the laws leave them
func _law() -> void:
	_was = now
	var before := first
	now = first
	for k in base + planted.map(func(p): return p.y):
		var next := under(k, now, before)
		before = now
		now = next
	_new = 0.0
	open.fill(false)
	_stand()

func is_ledge(c: Vector2i) -> bool:
	return c in beds or (c in buds) or now & bit(c) != 0

func lit(c: Vector2i) -> bool:
	return range(c.y + 1, ROWS).all(func(r): return not is_ledge(Vector2i(c.x, r)))

func _stand() -> void:
	for c: Vector2i in _floors:
		_floors[c].set_deferred("disabled", not is_ledge(c))
	for r in _rungs:
		r.set_deferred("disabled", not is_solved())
	_gate.set_deferred("disabled", is_solved())
	for i in _spots.size():
		_spots[i].enabled = not is_solved()
		_spots[i].prompt = "اقلع البذرة" if planted.any(func(p): return p.x == i) else "ازرع"
	_again.enabled = not is_solved()

func _opened() -> void:
	ProgressManager.set_event(world.book_id, "seeds_" + key, ",".join(planted.map(func(p): return "%d-%d" % [p.x, p.y])))
	solve()
	_stand()
	_page()
	world.call("opened", self)

func _page() -> void:
	if page_key == "" or ProgressManager.has(world.book_id, "items", page_key):
		return
	var p := Pickup.new()
	p.key = page_key
	p.position = foot(Vector2i(page_column, 5)) + Vector2(0, -58)
	add_child(p)

func _tick(delta: float) -> void:
	_new = minf(1.0, _new + delta * 2.5)
	for i in buds.size():
		_bloom[i] = move_toward(_bloom[i], 1.0 if open[i] else 0.0, delta * 3.0)
	if not _inside:
		if _here > 0.0 and not planted.is_empty():
			again()                       # his seeds come with him
		_here = 0.0
		return
	if at().x > LEFT - 90.0:
		world.call("give", gives)
	if world.wanderer.is_on_floor() and not is_solved() and _new >= 1.0:
		for i in buds.size():
			if not open[i] and at().distance_to(foot(buds[i])) < 34.0 and lit(buds[i]):
				open[i] = true
				Sound.play(&"bell_c", global_position + foot(buds[i]), 0.1)
				if open.all(func(o): return o):
					_opened()
					break
	_here += delta
	if _here > 0.6:
		var cam := world.wanderer.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)

# --- how it looks ------------------------------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(LEFT, -640, COLS * CELL, 640), Color(0.05, 0.07, 0.17, 0.72))
	_behind()
	for i in buds.size():                         # the moon's light, as far down as it comes
		var x := foot(buds[i]).x
		var y := -640.0
		for r in range(ROWS - 1, buds[i].y, -1):
			if is_ledge(Vector2i(buds[i].x, r)):
				y = -ROW * r
				break
		var clear := lit(buds[i])
		var to := foot(buds[i]).y if clear else y
		var col := Color(0.75, 0.86, 1.0, 0.2 if clear else 0.09)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 22, -640), Vector2(x + 22, -640), Vector2(x + 34, to), Vector2(x - 34, to)]), col)
	var a := smoothstep(0.0, 1.0, _new)
	for r in range(1, ROWS):
		for c in COLS:
			var at_ := Vector2i(c, r)
			if at_ in beds or at_ in buds:
				_ledge(foot(at_), Color.WHITE, "own")
			elif now & bit(at_):
				_ledge(foot(at_), Color(1, 1, 1, 1.0 if _was & bit(at_) else a), "ledge")
			elif _was & bit(at_) and a < 1.0:
				_ledge(foot(at_), Color(1, 1, 1, 1.0 - a), "ledge")
	for k in _rungs.size():
		if joined > 0.0:
			draw_texture_rect(Painted.of(InkSeed.ART, "ledge"), Rect2(foot(Vector2i(page_column, 0)).x - 30, -60.0 * (k + 1) - 2, 60, 10), false, Color(1, 1, 1, joined))
	for i in beds.size():
		_bed(i)
	for i in buds.size():
		var p := foot(buds[i])
		if _bloom[i] > 0.0:
			SoftGlow.paint(self, p + Vector2(0, -34), 90.0, Color(GOLD_INK, 0.6 * _bloom[i]))
		var dim := Color.WHITE if lit(buds[i]) else Color(0.5, 0.54, 0.72)
		Painted.stand(self, Painted.of(InkSeed.ART, open_art if _bloom[i] > 0.5 else shut_art), p + Vector2(0, 2), 50.0 + 12.0 * _bloom[i], dim)
	_frame()
	if _inside and not is_solved():
		_order()

## what stands behind the ledges
func _behind() -> void:
	pass

func _frame() -> void:
	Painted.slab(self, Rect2(LEFT - 14, -800, 14, 800 - 130), Color(0.2, 0.22, 0.36))
	var up := 800.0 * smoothstep(0.0, 1.0, joined)
	Painted.slab(self, Rect2(gate_x, -800, 20, 800 - up), Color(0.2, 0.22, 0.36))
	var q := _again.position
	SoftGlow.paint(self, q + Vector2(0, -44), 50.0, Color(GOLD_INK, 0.7 if _again.highlighted else 0.12))
	Painted.slab(self, Rect2(q.x - 4, -46, 8, 46), Color(0.42, 0.36, 0.3))
	draw_arc(q + Vector2(0, -56), 9.0, 0.6, TAU, 16, GOLD_INK, 3.5, true)

func _ledge(p: Vector2, tint: Color, name_: String) -> void:
	draw_texture_rect(Painted.of(InkSeed.ART, name_), Rect2(p + Vector2(-50, -3), Vector2(100, 18)), false, tint)

func _bed(i: int) -> void:
	var p := foot(beds[i])
	if _spots[i].highlighted:
		SoftGlow.paint(self, p + Vector2(0, -24), 84.0, Color(GOLD_INK, 0.7))
	Painted.stand(self, Painted.of(InkSeed.ART, "bed"), p + Vector2(0, 3), 34.0)
	for s in planted:
		if s.x == i:
			Painted.mid(self, Painted.of(InkSeed.ART, "seed%d" % s.y), p + Vector2(0, -54 + 3.0 * sin(_t * 2.0 + i)), 46.0)

## the laws on the room, in their order, always in view
func _order() -> void:
	var n := base.size() + beds.size()
	var cam := world.wanderer.get_node("Camera") as Camera2D
	var mid := clampf(to_local(cam.get_screen_center_position()).x, LEFT + 200.0, LEFT + COLS * CELL - 200.0)
	for k in n:
		var p := Vector2(mid + (k - (n - 1) * 0.5) * 66.0, -528.0)
		var fixed := k < base.size()
		draw_circle(p, 27.0, Color(INK, 0.9))
		draw_arc(p, 27.0, 0, TAU, 32, Color(0.85, 0.3, 0.26) if fixed else GOLD_INK, 3.0, true)
		var law: int = base[k] if fixed else (planted[k - base.size()].y if k - base.size() < planted.size() else -1)
		if law >= 0:
			Painted.mid(self, Painted.of(InkSeed.ART, "seed%d" % law), p, 40.0)
		if k + 1 < n:
			draw_line(p + Vector2(28, 0), p + Vector2(38, 0), GOLD_INK, 3.0, true)
