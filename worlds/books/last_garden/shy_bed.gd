class_name ShyBed
extends SideRoom
## A bed of the last garden. It changes when he turns his eyes from it: whenever he has gone FAR cells or more one way
## and goes back, each plant now behind him takes a step. A growing one goes up, and from its top back to the soil; a fleeing
## one goes down, and from the soil up to its top. A gold one grows too, but only when he turns to face it. What is before him, and the plant in his own column, stays. The way
## opens once every bud is opened (tools/find_shy_garden.cpp).

const CELL := 100.0
const ROW := 90.0
const LEFT := 140.0
const THICK := 12.0
const EYE := -192.0
const SURE := 12.0                      ## how far past a cell's edge he must be to be in the next
const OUT := -9
const FAR := 3                          ## how many cells one way before a turn is heeded
const GILT := 2
const INK := Sleepers.INK

@export var topic := ""
@export_multiline var map := ""
@export var page_key := ""              ## a hidden page over the top row, and the column it is in
@export var page_column := 0
var cols := 12
var boards := {}                        ## by cell (column, row)
var plants: Array = []                  ## each [column, row of its soil, how high it gets, 1 up, -1 down or GILT]
var tall: Array[int] = []               ## how high each is now
var buds: Array[Vector2i] = []
var open := {}
var cell := OUT                         ## the column he is in
var look := 1                           ## the way he goes
var gone := 0                           ## and how many cells he has gone so
var gate_x := 0.0
var _crowns: Array[CollisionShape2D] = []
var _rungs: Array[CollisionShape2D] = []
var _spots: Array[Interactable] = []
var _gate: CollisionShape2D
var _seen: Array[float] = []            ## how high each is drawn
var _stir: Array[float] = []            ## how lately each changed
var _veil := 0.0
var _here := 0.0

func _build() -> void:
	gaze = 128.0
	var row := 5
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		match w[0]:
			"row":
				for c in cols:
					if w[1][c] == "#":
						boards[Vector2i(c, row)] = true
				row -= 1
			"plant":
				plants.append([int(w[2]), int(w[1]), int(w[3]), int(w[4])])
				tall.append(int(w[5]))
			"bud": buds.append(Vector2i(int(w[2]), int(w[1])))
	gate_x = LEFT + cols * CELL
	length = maxf(length, gate_x + 60.0)
	if topic != "":
		guide(topic, 40.0)
	if topic == "shy":
		guide("shy_step", 100.0)
	for c: Vector2i in boards:
		_floor(c.x, foot(c).y)
	for i in plants.size():
		_crowns.append(_floor(plants[i][0], 0.0))
		_seen.append(float(tall[i]))
		_stir.append(0.0)
	for i in buds.size():
		_spots.append(spot(foot(buds[i]), "افتح الزهرة", func(): bloom(i), 36.0))
	box(_body(), Rect2(LEFT - 20, -800, 20, 800 - 130))
	_gate = box(_body(), Rect2(gate_x, -800, 20, 800))
	if page_key != "" and not ProgressManager.has(world.book_id, "items", page_key):
		var p := Pickup.new()
		p.key = page_key
		p.position = foot(Vector2i(page_column, 5)) + Vector2(0, -58)
		add_child(p)
		for k in range(1, 8):            # shoots to climb by once the bed is still, so it can always be reached
			_rungs.append(box(_body(), Rect2(p.position.x - 30, -60.0 * k, 60, 8), true))
	if is_solved():
		_all_open()
	_stand()

func _body() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

## one that he can jump up through and be dropped through, each by itself
func _floor(c: int, y: float) -> CollisionShape2D:
	return box(_body(), Rect2(LEFT + c * CELL, y, CELL, THICK), true)

## the middle of a cell, on what stands there
func foot(c: Vector2i) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * CELL, -ROW * c.y)

func crown(i: int) -> Vector2i:
	return Vector2i(plants[i][0], plants[i][1] + tall[i])

func _stand() -> void:
	for i in plants.size():
		_crowns[i].position.y = foot(crown(i)).y + THICK * 0.5
	for r in _rungs:
		r.set_deferred("disabled", not is_solved())
	_gate.set_deferred("disabled", is_solved())

func _all_open() -> void:
	for i in buds.size():
		open[i] = true

## he turned his back: what is behind him now takes a step, and what is gold and before him
func turn() -> void:
	if is_solved():
		return
	for i in plants.size():
		var gold: bool = plants[i][3] == GILT
		if (cell - plants[i][0]) * look * (-1 if gold else 1) > 0:
			tall[i] = posmod(tall[i] + (1 if gold else plants[i][3]), plants[i][2] + 1)
			_stir[i] = 1.0
	_stand()
	Sound.play(&"page", world.wanderer.global_position, 0.12)

func bloom(i: int) -> void:
	if open.has(i):
		return
	open[i] = true
	Sound.play(&"lantern", _spots[i].global_position)
	if open.size() == buds.size():
		solve()
		_stand()
		world.call("opened", self)

func _tick(delta: float) -> void:
	for i in plants.size():
		_seen[i] = lerpf(_seen[i], tall[i], 1.0 - exp(-delta * 13.0))
		_stir[i] = maxf(0.0, _stir[i] - delta * 1.6)
	for i in buds.size():
		_spots[i].enabled = not open.has(i)
	if not _inside:
		cell = OUT
		_here = 0.0
		return
	_here += delta
	var x := at().x - LEFT
	if x > 0.0 and x < cols * CELL:
		if cell == OUT:
			cell = floori(x / CELL)
			look = 1 if cell == 0 else look
			gone = 0
		while x > (cell + 1) * CELL + SURE or x < cell * CELL - SURE:
			var d := 1 if x > cell * CELL else -1
			cell += d
			var far := gone >= FAR
			gone = mini(gone + 1, FAR) if d == look else 1
			if d != look:
				look = d
				if far:
					turn()
	_veil = move_toward(_veil, float(look), delta * 7.0)
	if _here > 0.6:                      # the view holds still, the whole bed in it
		var cam := world.wanderer.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)

func _draw() -> void:
	var wide := cols * CELL
	draw_rect(Rect2(LEFT, -560, wide, 560), Color(0.07, 0.15, 0.16, 0.64))
	for k in 13:                          # the glass house's ribs, one to a cell
		draw_line(Vector2(LEFT + k * CELL, -560), Vector2(LEFT + k * CELL, 0), Color(0.8, 0.95, 0.85, 0.07), 2.0)
	if cell != OUT and not is_solved():   # what he does not see lies in shade
		var a := LEFT + (cell + 1) * CELL
		var b := LEFT + cell * CELL
		draw_rect(Rect2(a, -560, LEFT + wide - a, 560), Color(0.03, 0.04, 0.12, 0.42 * maxf(0.0, -_veil)))
		draw_rect(Rect2(LEFT, -560, b - LEFT, 560), Color(0.03, 0.04, 0.12, 0.42 * maxf(0.0, _veil)))
		var o := at() + Vector2(0, -74)       # the steps he has gone this way: with all three, a turn is heeded
		for k in FAR:
			var q := o + Vector2((k - 1) * 13 * look, 0)
			draw_circle(q, 5.0, INK)
			draw_circle(q, 3.6, Color(1.0, 0.86, 0.5) if k < gone else Color(0.5, 0.56, 0.6))
	for k in _rungs.size():
		if joined > 0.0:
			draw_texture_rect(Painted.of(LastGarden.ART, "leaf"), Rect2(foot(Vector2i(page_column, 0)) + Vector2(-32, -60.0 * (k + 1) - 5), Vector2(64, 18)), false, Color(1, 1, 1, joined))
	for c: Vector2i in boards:
		draw_texture_rect(Painted.of(LastGarden.ART, "deck"), Rect2(foot(c) - Vector2(CELL * 0.5, 2), Vector2(CELL, 16)), false)
	for i in plants.size():
		_plant(i)
	for i in buds.size():
		var p := foot(buds[i])
		SoftGlow.paint(self, p + Vector2(0, -40), 62.0, Color(1.0, 0.86, 0.62, 0.65 if _spots[i].highlighted or open.has(i) else 0.12))
		if not _held(buds[i]):            # it hangs by its own stem while nothing stands under it
			draw_line(p + Vector2(0, -44), p + Vector2(0, -44 - 40), Color(0.45, 0.72, 0.5, 0.8), 3.0, true)
		Painted.stand(self, Painted.of(LastGarden.ART, "bud_open" if open.has(i) else "bud"), p + Vector2(0, -8 + 2.0 * sin(_t * 1.6 + i)), 58.0)
	Painted.slab(self, Rect2(LEFT - 20, -800, 20, 800 - 130), Color(0.5, 0.62, 0.52))
	var up := 800.0 * (1.0 - joined)
	Painted.slab(self, Rect2(gate_x, -up, 20, up), Color(0.5, 0.62, 0.52))

func _held(c: Vector2i) -> bool:
	return boards.has(c) or range(plants.size()).any(func(i): return crown(i) == c)

func _plant(i: int) -> void:
	var up: bool = plants[i][3] > 0
	var soil := foot(Vector2i(plants[i][0], plants[i][1]))
	var h: float = _seen[i] * ROW
	var gold: bool = plants[i][3] == GILT
	var tint := Color(0.96, 0.74, 0.26) if gold else Color(0.42, 0.74, 0.45) if up else Color(0.66, 0.5, 0.86)
	for k: int in range(1, plants[i][2] + 1):        # where its crown can come to be
		var q := soil + Vector2(0, -ROW * k)
		for s: float in [-1.0, 1.0]:
			draw_line(q + Vector2(s * 48, 0), q + Vector2(s * 34, 0), Color(tint.lightened(0.3), 0.55), 2.5)
	if h > 3.0:
		var stem := PackedVector2Array()
		for k in 13:
			var u := k / 12.0
			stem.append(soil + Vector2(sin(u * h * 0.032 + i) * 9.0 * sin(u * PI) + sin(_t * 40.0) * 3.0 * _stir[i] * u, -h * u))
		draw_polyline(stem, INK, 13.0, true)
		draw_polyline(stem, tint.darkened(0.12), 8.5, true)
		for k in range(1, 12, 3):
			var s := 1.0 if k % 2 else -1.0
			var q := stem[k]
			draw_colored_polygon(PackedVector2Array([q, q + Vector2(s * 13, -11 if up else 11), q + Vector2(s * 25, -3 if up else 5), q + Vector2(s * 13, 4 if up else -2)]), tint)
	SoftGlow.paint(self, soil + Vector2(0, -h), 80.0, Color(tint.lightened(0.5), 0.6 * _stir[i]))
	draw_texture_rect(Painted.of(LastGarden.ART, "crown" if up else "crown_shy"), Rect2(soil + Vector2(-52, -h - 5), Vector2(104, 26)), false, Color(1.5, 1.05, 0.45) if gold else Color.WHITE)
	var o := soil + Vector2(0, 15)                    # its sign: how many heights it has, the one it is at, and its way
	var n: int = plants[i][2] + 1
	draw_rect(Rect2(o + Vector2(-n * 7 - 13, -1), Vector2(n * 14 + 26, 19)), Color(Sleepers.PALE, 0.95))
	draw_rect(Rect2(o + Vector2(-n * 7 - 13, -1), Vector2(n * 14 + 26, 19)), INK, false, 1.5)
	var t := o + Vector2(-n * 7 - 3, 8.5)
	var to := Vector2(0, -6 if up else 6)
	draw_colored_polygon(PackedVector2Array([t + to, t + Vector2(5, -to.y * 0.7), t + Vector2(-5, -to.y * 0.7)]), tint.darkened(0.3))
	if gold:                          # an eye on its sign: it goes when it is looked at
		draw_arc(t + Vector2(0, 0.5), 7.5, 0, TAU, 16, INK, 1.5, true)
		draw_circle(t + Vector2(0, 0.5), 3.2, INK)
	for k in n:
		var q := o + Vector2(-n * 7 + 13 + k * 14, 8.5)
		if k == tall[i]:
			draw_circle(q, 5.0, tint.darkened(0.25))
		draw_arc(q, 5.0, 0, TAU, 14, INK, 1.5, true)
