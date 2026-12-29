class_name ThreadRoom
extends SideRoom
## A room gone white, with traces of other worlds in it. Touch one, then another of the same world, and a thread is drawn
## between them, straight, with planks to walk on. Threads may not cross. The whiteness comes on with what he does, not with
## time: a first touch lets it on by a column, a tie holds it, and a world made whole drives it back (tools/find_threads.cpp).

const CELL := 100.0
const ROW := 90.0
const LEFT := 200.0
const EYE := -215.0
const COLS := 12
const ROWS := 5
const BACK := 2
const INK := Color(0.13, 0.12, 0.17)
const TINTS := [Color(0.86, 0.6, 0.16), Color(0.5, 0.33, 0.72), Color(0.24, 0.47, 0.78), Color(0.14, 0.62, 0.62), Color(0.36, 0.62, 0.24)]
const HOMES := [["stopped_clocks", "house_tall", "house_wide"], ["living_shadow", "house_spire", "house_eyes"], ["last_letter", "house0", "house2"], ["glass_kingdom", "house0", "house1"], ["last_garden", "house0", "house2"]]

@export var topics: PackedStringArray = []
@export_multiline var map := ""
@export var from_worlds: PackedInt32Array = []     ## which wing's world each of the room's stands for
@export var page_key := ""
@export var page_column := 0
var boards := {}
var traces: Array[Vector2i] = []
var of_world: Array[int] = []
var look: Array[int] = []                           ## which of its world's four things a trace is
var threads: Array[Vector2i] = []                   ## pairs of traces, the lower first
var chosen := -1
var white := 0                                      ## columns gone, from the left
var gate_x := 0.0
var _front := 0.0
var _spots: Array[Interactable] = []
var _floors: Array[Dictionary] = []                 ## each: shape, column
var _planks: Array[StaticBody2D] = []
var _rungs: Array[CollisionShape2D] = []
var _whole: Array[float] = []
var _new := 1.0
var _wrong := 0.0
var _wrong_at := Vector2i.ZERO
var _gate: CollisionShape2D
var _again: Interactable
var _here := 0.0

func _build() -> void:
	gaze = 128.0
	var row := ROWS - 1
	var count := {}
	for l: String in map.strip_edges().split("\n"):
		var w := l.split(" ", false)
		if w[0] == "row":
			for c in COLS:
				if w[1][c] == "#":
					boards[Vector2i(c, row)] = true
			row -= 1
		elif w[0] == "trace":
			traces.append(Vector2i(int(w[3]), int(w[2])))
			of_world.append(int(w[1]))
			look.append(count.get(of_world[-1], 0))
			count[of_world[-1]] = look[-1] + 1
	_whole.resize(count.size())
	_whole.fill(0.0)
	gate_x = LEFT + COLS * CELL + 70.0
	length = maxf(length, gate_x + 60.0)
	for i in topics.size():
		guide(topics[i], 40.0 + 58.0 * i)
	var ledges := boards.duplicate()
	for t in traces:
		if t.y > 0:
			ledges[t] = true
	for c: Vector2i in ledges:
		_floors.append({"shape": box(_body(), Rect2(foot(c).x - CELL * 0.5, foot(c).y, CELL, 12), true), "column": c.x})
	for i in traces.size():
		_spots.append(spot(foot(traces[i]), "المس الأثر", func(): touch(i), 38.0))
	_again = spot(Vector2(LEFT + COLS * CELL + 26, 0), "ابدأ من جديد", again, 22.0)
	var wall_ := _body()
	box(wall_, Rect2(LEFT - 14, -800, 14, 800 - 130))
	_gate = box(wall_, Rect2(gate_x, -800, 20, 800))
	for k in (range(1, 8) if page_key != "" else []):
		_rungs.append(box(_body(), Rect2(foot(Vector2i(page_column, 0)).x - 30, -60.0 * k, 60, 8), true))
	if is_solved():
		_recall()
		_page()
	_stand()

func _body() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

func foot(c: Vector2i) -> Vector2:
	return Vector2(LEFT + (c.x + 0.5) * CELL, -ROW * c.y)

func again() -> void:
	if is_solved():
		return
	threads.clear()
	chosen = -1
	white = 0
	_planks_anew()
	_stand()

func touch(i: int) -> void:
	if is_solved():
		return
	Sound.play(&"tap", _spots[i].global_position, 0.1)
	if chosen == i:
		chosen = -1
	elif chosen >= 0 and _pair(chosen, i) in threads:
		threads.erase(_pair(chosen, i))
		chosen = -1
		_planks_anew()
	elif chosen >= 0 and can_tie(chosen, i):
		threads.append(_pair(chosen, i))
		chosen = -1
		_new = 0.0
		Sound.play(&"reveal", _spots[i].global_position, 0.1, -8.0)
		if whole(of_world[i]):
			white = maxi(0, white - BACK)
		_planks_anew()
		if range(_whole.size()).all(whole):
			_finish()
	else:
		if chosen >= 0:
			_wrong = 1.0
			_wrong_at = Vector2i(chosen, i)
		chosen = i
		white += 1
	_stand()

func _finish() -> void:
	white = 0
	ProgressManager.set_event(world.book_id, "threads_" + key, ",".join(threads.map(func(t): return "%d-%d" % [t.x, t.y])))
	solve()
	_page()
	world.call("opened", self)

func _recall() -> void:
	for p in String(ProgressManager.book(world.book_id).events.get("threads_" + key, "")).split(",", false):
		threads.append(Vector2i(int(p.get_slice("-", 0)), int(p.get_slice("-", 1))))
	_planks_anew()

func _pair(a: int, b: int) -> Vector2i:
	return Vector2i(mini(a, b), maxi(a, b))

func _group(i: int) -> Array[int]:
	var g: Array[int] = [i]
	var k := 0
	while k < g.size():
		for t in threads:
			for n in ([t.y] if t.x == g[k] else ([t.x] if t.y == g[k] else [])):
				if not n in g:
					g.append(n)
		k += 1
	return g

func whole(w: int) -> bool:
	return _group(of_world.find(w)).size() == of_world.count(w)

## of one world, not joined yet, and with nothing in the way
func can_tie(a: int, b: int) -> bool:
	if of_world[a] != of_world[b] or b in _group(a):
		return false
	for k in traces.size():
		if k != a and k != b and _side(traces[a], traces[b], traces[k]) == 0 and Rect2i(traces[a], Vector2i.ZERO).expand(traces[b]).grow_individual(0, 0, 1, 1).has_point(traces[k]):
			return false
	for t in threads:
		if a in [t.x, t.y] or b in [t.x, t.y]:
			continue
		var c := traces[t.x]
		var d := traces[t.y]
		if _side(traces[a], traces[b], c) * _side(traces[a], traces[b], d) < 0 and _side(c, d, traces[a]) * _side(c, d, traces[b]) < 0:
			return false
	return true

func _side(a: Vector2i, b: Vector2i, c: Vector2i) -> int:
	return signi((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x))

## where a thread's planks hang: under it at every column it passes
func planks(t: Vector2i) -> Array[Vector2]:
	var a := traces[t.x]
	var b := traces[t.y]
	var out: Array[Vector2] = []
	for c in range(mini(a.x, b.x) + 1, maxi(a.x, b.x)):
		out.append(foot(a).lerp(foot(b), float(c - a.x) / (b.x - a.x)))
	return out

func _planks_anew() -> void:
	for p in _planks:
		p.queue_free()
	_planks.clear()
	_floors = _floors.filter(func(f): return not f.has("plank"))
	for t in threads:
		for p in planks(t):
			var b := _body()
			_planks.append(b)
			_floors.append({"shape": box(b, Rect2(p.x - CELL * 0.5, p.y, CELL, 12), true), "column": floori((p.x - LEFT) / CELL), "plank": true})

func _stand() -> void:
	for f in _floors:
		f.shape.set_deferred("disabled", f.column < white)
	for r in _rungs:
		r.set_deferred("disabled", not is_solved())
	_gate.set_deferred("disabled", is_solved())
	for i in _spots.size():
		_spots[i].enabled = not is_solved() and traces[i].x >= white
		_spots[i].prompt = "المس الأثر" if chosen < 0 else ("اترك الخيط" if chosen == i else ("فك الخيط" if _pair(chosen, i) in threads else "اربط الخيط"))
	_again.enabled = not is_solved()

func _page() -> void:
	if page_key == "" or ProgressManager.has(world.book_id, "items", page_key):
		return
	var p := Pickup.new()
	p.key = page_key
	p.position = foot(Vector2i(page_column, 5)) + Vector2(0, -58)
	add_child(p)

func _tick(delta: float) -> void:
	_new = minf(1.0, _new + delta * 3.0)
	_wrong = maxf(0.0, _wrong - delta * 1.4)
	_front = move_toward(_front, white * CELL, delta * 260.0)
	for w in _whole.size():
		_whole[w] = move_toward(_whole[w], 1.0 if whole(w) else 0.0, delta * 1.2)
	if not _inside:
		if _here > 0.0:
			again()
		_here = 0.0
		return
	if white > 0 and at().x < LEFT + _front - 6.0:      # it has him: the room is white again, and he stands before it
		again()
		_front = 0.0
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if fx:
			fx.flash(world.wanderer.global_position, 420.0, Color.WHITE, 0.9)
		world.wanderer.global_position = global_position + Vector2(LEFT - 50.0, -2)
		world.wanderer.velocity = Vector2.ZERO
		world.wanderer.reset_physics_interpolation()
	_here += delta
	if _here > 0.6:
		var cam := world.wanderer.get_node("Camera") as Camera2D
		cam.offset.y += (global_position.y + EYE - cam.get_screen_center_position().y) * minf(1.0, delta * 9.0)

func _draw() -> void:
	draw_rect(Rect2(LEFT, -640, COLS * CELL, 640), Color(0.93, 0.95, 0.98, 0.93))
	for w in _whole.size():                       # a world made whole gives its colours back
		if _whole[w] <= 0.0:
			continue
		var home: Array = HOMES[from_worlds[w]]
		for k in 2:
			var x := LEFT + 120.0 + fmod((w * 2 + k * 5) * 197.0, COLS * CELL - 240.0)
			Painted.stand(self, Painted.of("res://worlds/books/" + home[0] + "/art/%s.png", home[1 + k]), Vector2(x, 2), 300.0 + 90.0 * k, Color(1, 1, 1, 0.34 * _whole[w]), k == 1)
	for c: Vector2i in boards:
		_shelf(foot(c), "cloud", Color.WHITE)
	for t in traces:
		if t.y > 0 and not boards.has(t):
			_shelf(foot(t), "cloud", Color.WHITE)
	for t in threads:
		var fresh := _new if t == threads[-1] else 1.0
		var a := foot(traces[t.x]) + Vector2(0, -4)
		var b := foot(traces[t.y]) + Vector2(0, -4)
		var col: Color = TINTS[from_worlds[of_world[t.x]]]
		for p in planks(t):
			_shelf(p, "plank", Color(col.lightened(0.3), fresh))
		draw_line(a, a.lerp(b, fresh), INK, 7.0, true)
		draw_line(a, a.lerp(b, fresh), col, 4.0, true)
	if _wrong > 0.0:
		draw_dashed_line(foot(traces[_wrong_at.x]), foot(traces[_wrong_at.y]), Color(0.85, 0.2, 0.18, _wrong), 4.0, 14.0)
	for k in _rungs.size():
		if joined > 0.0:
			draw_texture_rect(Painted.of(WhitePage.ART, "cloud"), Rect2(foot(Vector2i(page_column, 0)).x - 30, -60.0 * (k + 1) - 2, 60, 10), false, Color(1, 1, 1, joined))
	for i in traces.size():
		_trace(i)
	if chosen >= 0 and _inside:                   # the thread in his hand
		draw_line(foot(traces[chosen]) + Vector2(0, -26), at() + Vector2(0, -24), Color(TINTS[from_worlds[of_world[chosen]]], 0.8), 3.0, true)
	_whiteness()
	Painted.slab(self, Rect2(LEFT - 14, -800, 14, 800 - 130), Color(0.72, 0.76, 0.84))
	var up := 800.0 * smoothstep(0.0, 1.0, joined)
	Painted.slab(self, Rect2(gate_x, -800, 20, 800 - up), Color(0.72, 0.76, 0.84))
	var q := _again.position
	SoftGlow.paint(self, q + Vector2(0, -44), 50.0, Color(0.95, 0.72, 0.25, 0.7 if _again.highlighted else 0.1))
	Painted.slab(self, Rect2(q.x - 4, -46, 8, 46), Color(0.6, 0.58, 0.6))
	draw_arc(q + Vector2(0, -56), 9.0, 0.6, TAU, 16, INK, 3.5, true)

func _shelf(p: Vector2, name_: String, tint: Color) -> void:
	draw_texture_rect(Painted.of(WhitePage.ART, name_), Rect2(p + Vector2(-50, -2), Vector2(100, 16)), false, tint)

func _trace(i: int) -> void:
	var p := foot(traces[i])
	var w := of_world[i]
	var held := threads.any(func(t): return i in [t.x, t.y])
	var glow := 0.75 if _spots[i].highlighted or chosen == i else 0.0
	if glow > 0.0:
		SoftGlow.paint(self, p + Vector2(0, -28), 76.0, Color(TINTS[from_worlds[w]] if held or chosen == i else Color(0.95, 0.72, 0.25), glow))
	Painted.stand(self, Painted.of(WhitePage.ART, "t%d%d%s" % [from_worlds[w], look[i], "" if held or is_solved() else "g"]), p + Vector2(0, 1), 58.0)

func _whiteness() -> void:
	if _front <= 0.0:
		return
	var x := LEFT + _front
	draw_rect(Rect2(LEFT, -640, _front, 640), Color(1, 1, 1, 0.97))
	for k in 17:                                  # a shadow before it, or white on white would not show
		draw_circle(Vector2(x - 5.0 + 7.0 * sin(_t * 1.3 + k * 1.9), -640.0 + k * 40.0), 28.0, Color(0.42, 0.5, 0.7, 0.55))
	for k in 17:                                  # its edge eats its way on in torn scallops
		var y := -640.0 + k * 40.0
		draw_circle(Vector2(x - 12.0 + 7.0 * sin(_t * 1.3 + k * 1.9), y), 25.0, Color(1, 1, 1, 0.97))
	for k in 16:
		draw_circle(Vector2(x + 16.0 + 6.0 * sin(_t * 1.7 + k * 2.3), -620.0 + k * 40.0), 3.0 + 1.5 * sin(k * 3.1), Color(0.62, 0.68, 0.8, 0.7))
