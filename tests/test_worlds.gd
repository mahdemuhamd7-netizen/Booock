extends SceneTree
## Every book, by the same questions: is each of its puzzles its own and kept, does what is solved open the way on, is a
## fall anywhere on the road caught, can he always leave and come back. ONLY=<1..18> asks them of one book.
## The ways are read from the collision shapes, laid out in small squares; the walking itself is in tests/test_book<n>.gd.

const CELL := 8.0
const JUMP := 250.0            ## how far over the road he may get by jumping
const CLIMB := 620.0           ## and where the way itself climbs, out of these places
const CLIMBS := ["clock_sand", "wall_beams", "fountain_drops", "clock_bells", "pendulum", "dust", "traces", "gate", "clock", "taller"]
var passed := 0
var failed := 0
var PM: Node
var WM: Node
var SM: Node
var W: Node
var w: CharacterBody2D
var id := &""

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS " if ok else "FAIL ", id, ": ", what)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _run() -> void:
	PM = root.get_node("ProgressManager")
	WM = root.get_node("WorldManager")
	SM = root.get_node("SceneManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_worlds_%s.json" % only
	PM.reset()
	var all: Array = root.get_node("BookManager").catalogue_order()
	for n in all.size():
		if only == "" or int(only) == n + 1:
			id = all[n].id
			await _puzzles(all[n])
			await _falls(all[n])
			await _doors(all[n], all)
	print("worlds: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

## the book opened anew with these puzzles behind him
func open(data: Resource, solved: Array) -> void:
	if W:
		W.queue_free()
		await process_frame
	PM.reset()
	PM.abilities.assign(["time_stop"])
	WM.current_book = null
	for k in solved:
		PM.mark(id, "puzzles", k)
	W = load(data.world_scene).instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(10)
	await quiet()

func quiet() -> void:
	for i in 300:
		var box: Node = W.get_node_or_null("UI/DialogueBox")
		if box and box.is_open():
			box.advance()
		elif not w.frozen:
			return
		await frames(3)

func road() -> Array:
	var st: Array = W.stations().map(func(s): return s[0])
	st.append(W.get_node("TowerExit" if W.has_node("TowerExit") else "LastExit").global_position)
	return st

func rooms() -> Array:
	return W.find_children("*", "", true, false).filter(func(c): return "key" in c and c.has_method("is_solved"))

func solids(boards: bool) -> Array[Rect2]:
	var all: Array[Rect2] = []
	for c: CollisionShape2D in W.find_children("*", "CollisionShape2D", true, false):
		if c.get_parent() is StaticBody2D and not c.get_parent() is AnimatableBody2D and not c.disabled and (boards or not c.one_way_collision):
			all.append(c.global_transform * c.shape.get_rect())
	return all

## the squares he could come to between two places without going higher over them than he can
func reach(k: int, walls: Array[Rect2]) -> Dictionary:
	var a: Vector2 = road()[k]
	var b: Vector2 = road()[k + 1]
	var over := CLIMB if W.stations()[k][1] in CLIMBS else JUMP
	var box := Rect2(minf(a.x, b.x) - 100.0, minf(a.y, b.y) - over, absf(a.x - b.x) + 200.0, 0)
	for r in walls:
		box.end.y = maxf(box.end.y, r.end.y + CELL)
	var solid := {}
	for r in walls:
		var q := r.grow(-1.0).intersection(box)
		if q.has_area():
			for x in range(int((q.position.x - box.position.x) / CELL), int((q.end.x - box.position.x) / CELL) + 1):
				for y in range(int((q.position.y - box.position.y) / CELL), int((q.end.y - box.position.y) / CELL) + 1):
					solid[Vector2i(x, y)] = true
	var size := Vector2i((box.size / CELL).ceil())
	var from := Vector2i((a + Vector2(0, -30) - box.position) / CELL)
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	var holes: Array[Vector2] = []
	while not todo.is_empty():
		var p: Vector2i = todo.pop_back()
		if p.y == size.y - 1:              # under everything there is
			holes.append(Vector2(p))
			continue
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var o := p + d
			if o.x >= 0 and o.y >= 0 and o.x < size.x and o.y < size.y and not solid.has(o) and not seen.has(o):
				seen[o] = true
				todo.append(o)
	for i in holes.size():                 # from the bottom up to the road he would fall from
		var p := Vector2i(holes[i])
		while seen.has(p + Vector2i.UP) and box.position.y + p.y * CELL > maxf(a.y, b.y):
			p.y -= 1
		holes[i] = box.position + (Vector2(p) + Vector2(0.5, 0.5)) * CELL
	return {"there": seen.has(Vector2i((b + Vector2(0, -30) - box.position) / CELL)), "holes": holes, "deep": box.end.y}

func shut() -> int:
	var walls := solids(false)
	return range(W.stations().size()).filter(func(k): return not reach(k, walls).there).size()

func _puzzles(data: Resource) -> void:
	await open(data, [])
	var keys: Array = W.stations().map(func(s): return s[1])
	var every := {}
	for k in keys:
		every[k] = true
	check(keys.size() >= 7 and every.size() == keys.size() and not "" in keys, "its %d places each have a puzzle of their own" % keys.size())
	check(rooms().size() >= 2 and rooms().all(func(r): return not r.is_solved()) and not PM.book(id).completed, "nothing is solved for him before he begins")
	var side: Array = rooms().map(func(r): return r.key).filter(func(k): return not k in keys)
	check(side.size() >= 2 and side.all(func(k): return k != ""), "its two rooms off the way have theirs")
	check(shut() > 0, "the way through it is shut at first (%d of %d)" % [shut(), keys.size()])
	var mixed := []
	for k in keys + side:
		await open(data, [k])
		var on: Array = rooms().filter(func(r): return r.is_solved()).map(func(r): return r.key)
		if on != ([k] if rooms().any(func(r): return r.key == k) else []) or PM.book(id).puzzles != [k]:
			mixed.append([k, on])
	check(mixed.is_empty(), "each one solved is kept, and solves no other %s" % [mixed])
	await open(data, keys)
	var walls := solids(false)
	var closed := range(keys.size()).filter(func(k): return not reach(k, walls).there).map(func(k): return keys[k])
	check(closed.is_empty(), "all solved and the game opened again, every way on is open %s" % [closed])
	check(not PM.book(id).completed, "and still it is not done before its end")

## where there is no floor under the road, he is let fall, and must find himself on it again
func _falls(data: Resource) -> void:
	await open(data, [])
	var keys: Array = W.stations().map(func(s): return s[1])
	for all in [[], keys]:
		await open(data, all)
		var st := road()
		var walls := solids(true)
		var lost := []
		var falls := 0
		for k in st.size() - 1:
			var r := reach(k, walls)
			var last := -INF
			r.holes.sort()
			for at: Vector2 in r.holes:
				if at.x - last > 200.0:             # one fall for each stretch without a floor
					last = at.x
					falls += 1
					w.global_position = st[k]
					await frames(8)
					w.global_position = at
					w.velocity = Vector2.ZERO
					w.reset_physics_interpolation()
					await frames(300)
					await quiet()
					if not w.is_on_floor() or w.frozen or w.global_position.y > r.deep:
						lost.append([k, at, w.global_position])
		check(lost.is_empty(), "%s: no fall from its road is without end (%d tried) %s" % ["solved" if all else "at first", falls, lost])

func library() -> bool:
	return SM.current_world() and SM.current_world().scene_file_path == root.get_node("LibraryManager").LIBRARY_SCENE

## in by its cover and out by the page he came through, as the game does it
func _doors(data: Resource, all: Array) -> void:
	W.queue_free()
	W = null
	await process_frame
	PM.reset()
	WM.current_book = null
	var host := Node.new()
	root.add_child(host)
	SM.set_host(host)
	await SM.goto(root.get_node("LibraryManager").LIBRARY_SCENE, false)
	await frames(10)
	if data.wing_id > 1:
		check(not await WM.enter_book(id, Vector2.ZERO, Vector2.ZERO) and library() and not PM.book(id).entered, "shut, it lets nobody in")
	PM.library.wings = ["w%d" % data.wing_id]
	var cover: Node2D = SM.current_world().find_children("*", "", true, false).filter(func(n): return "data" in n and n.data == data)[0]
	WM.enter_book(id, cover.global_position, Vector2(640, 360))
	var other: Resource = all[1 if data == all[0] else 0]
	check(not await WM.enter_book(other.id, Vector2.ZERO, Vector2.ZERO) and not await WM.return_to_library(), "while it opens, no other door does")
	for i in 600:
		if not WM.busy:
			break
		await physics_frame
	W = SM.current_world()
	check(not WM.busy and W.get("book_id") == id and host.get_child_count() == 1 and not PM.book(other.id).entered and PM.location == String(id), "he is in it, and in nothing else")
	w = W.get_node("Wanderer")
	await frames(20)
	await quiet()
	check(not w.frozen and WM.can_return(), "its first words over, he can move, and can leave")
	var first: String = W.stations()[0][1]
	PM.mark(id, "puzzles", first)
	w.global_position = W.get_node("Exit").global_position + Vector2(0, -2)
	w.velocity = Vector2.ZERO
	for i in 60:
		await frames(4)
		await quiet()
		if W.get_node("Interactor").current == W.get_node("Exit"):
			break
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	for i in 600:
		if library() and not WM.busy:
			break
		await physics_frame
	W = SM.current_world()
	check(library() and not WM.busy and host.get_child_count() == 1 and PM.location == "library", "the page he came through leads out of it")
	if library():
		w = W.get_node("Wanderer")
		await frames(4)
		check(absf(w.global_position.x - cover_at(data).x) < 30.0 and absf(w.global_position.y - cover_at(data).y) < 70.0, "to where its cover stands %s" % (w.global_position - cover_at(data)))
	PM.load_game()
	check(PM.has(id, "puzzles", first) and PM.book(id).entered and not PM.book(id).completed, "and what he did there is kept")
	host.queue_free()
	await process_frame
	W = null

func cover_at(data: Resource) -> Vector2:
	return W.find_children("*", "", true, false).filter(func(n): return "data" in n and n.data == data)[0].global_position
