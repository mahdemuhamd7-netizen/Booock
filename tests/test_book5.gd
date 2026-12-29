extends SceneTree
## Book 5, the great lighthouse: every floor walked with the real controls, by the answer tools/find_light.cpp
## gives for its map, and the ways round that must not work. ONLY=<floor> plays one floor, ONLY=rules none.

const B := &"wing2_book2"
const N := 30
## the finder's shortest answers: which holder each flame is taken from, and where it is set
const WAYS := [[[0, 2], [1, 3], [2, 4], [3, 6]], [[0, 7], [1, 3], [7, 5], [3, 6], [5, 4], [6, 8]], [[0, 3], [2, 5], [3, 6], [5, 7], [1, 0], [6, 3], [0, 8]]]
var passed := 0
var failed := 0
var PM: Node
var W: Node
var w: CharacterBody2D

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS " if ok else "FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func press(action: String, hold := 2) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)
	await frames(2)

func let_go() -> void:
	for a in ["move_left", "move_right", "move_down", "jump"]:
		Input.action_release(a)

func enter() -> void:
	if W:
		W.queue_free()
		await frames(3)
	W = load("res://worlds/books/last_light/last_light.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(20)
	await talk()

func talk() -> void:
	var box: Node = W.get_node("UI/DialogueBox")
	for i in 60:
		if not box.is_open():
			break
		box.advance()
		await frames(4)
	await frames(24)

func floor_of(k: int) -> Node2D:
	return W.get_node("Floor%d" % k)

# --- how he gets from one cell to another, worked out from what really stands there now ---------------

## is there something to stand on at cell c of level l, by the world's own physics
func ground_at(f: Node2D, c: int, l: int) -> bool:
	var p := f.global_position + Vector2((c + 0.5) * 70.0, -210.0 * l)
	return _hit(p + Vector2(0, -6), p + Vector2(0, 8)) and not _hit(p + Vector2(-30, -40), p + Vector2(30, -40))

func _hit(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1, [w.get_rid()])
	q.hit_from_inside = true
	return not W.get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func path(f: Node2D, from: int, to: int) -> Array:
	var solid: Array[bool] = []
	for i in N * 2:
		solid.append(ground_at(f, i % N, i / N))
	var blocked := func(c: int, l: int) -> bool:
		var p := f.global_position + Vector2((c + 0.5) * 70.0, -210.0 * l - 40.0)
		return _hit(p + Vector2(-34, 0), p + Vector2(34, 0))
	var prev := {from: -1}
	var q := [from]
	while not q.is_empty():
		var i: int = q.pop_front()
		if i == to:
			break
		var l := i / N
		var c := i % N
		var next := []
		if l == 0 and c in f._steps:
			next.append(c + N)
		for s in [-1, 1]:
			for k in range(1, 5):
				var c2: int = c + s * k
				if c2 < 0 or c2 >= N:
					break
				if l == 1 and not solid[c2 + N] and range(1, k).all(func(j): return not solid[c + s * j + N]):
					next.append(c2)
				if blocked.call(c2, l):
					break
				if k <= 3:
					next.append(l * N + c2)
				if solid[l * N + c2]:
					break
		if l == 1:
			next.append(c)
		for j in next:
			if solid[j] and not prev.has(j):
				prev[j] = i
				q.append(j)
	if not prev.has(to):
		return []
	var out := [to]
	while prev[out[0]] != -1:
		out.push_front(prev[out[0]])
	return out

func cell(f: Node2D) -> int:
	var p: Vector2 = f.at()
	return clampi(int(p.x / 70.0), 0, N - 1) + (N if p.y < -150.0 else 0)

func mid(f: Node2D, i: int) -> float:
	return f.global_position.x + (i % N + 0.5) * 70.0

func walk(x: float, near := 6.0) -> bool:
	for i in 700:
		var d := x - w.global_position.x
		if absf(d) < near:
			break
		Input.action_release("move_left" if d > 0 else "move_right")
		Input.action_press("move_right" if d > 0 else "move_left", clampf(absf(d) / 60.0, 0.4, 1.0))
		await physics_frame
	let_go()
	await frames(8)
	return absf(x - w.global_position.x) < 30.0

## over a gap: from the near edge, steering for the middle of the far cell
func leap(f: Node2D, to: int) -> void:
	var x := mid(f, to)
	var s := signf(x - w.global_position.x)
	var edge := f.global_position.x + (cell(f) % N + (1 if s > 0 else 0)) * 70.0 - s * 4.0
	Input.action_press("move_right" if s > 0 else "move_left")
	for i in 60:
		if (edge - w.global_position.x) * s <= 0.0:
			break
		await physics_frame
	Input.action_press("jump")
	for i in 90:
		await physics_frame
		if (x - w.global_position.x) * s < 14.0:
			Input.action_release("move_right" if s > 0 else "move_left")
		if i > 8 and w.is_on_floor():
			break
	let_go()
	await frames(6)

func go(f: Node2D, to: int) -> bool:
	for tries in 60:
		var here := cell(f)
		if here == to:
			await walk(mid(f, to))
			return true
		var p := path(f, here, to)
		if p.is_empty():
			return false
		var j: int = p[1]
		if j == here + N:                           # up the steps
			await walk(mid(f, here))
			for k in 3:
				Input.action_press("jump")
				await frames(24)
				Input.action_release("jump")
				await frames(24)
		elif j == here - N:                         # down through the boards
			await walk(mid(f, here))
			for k in 4:
				if f.at().y > -20.0:
					break
				Input.action_press("move_down")
				await press("jump", 4)
				let_go()
				await frames(36)
		elif absi(j % N - here % N) == 1 and j / N == here / N:
			await walk(mid(f, j), 20.0)
		else:
			await leap(f, j)
	return false

func holder(f: Node2D, i: int) -> int:
	return int(f.holders[i].position.x / 70.0) + (N if f.holders[i].position.y < -100.0 else 0)

func move(f: Node2D, from: int, to: int) -> bool:
	if not await go(f, holder(f, from)) or not f.holders[from].lit:
		return false
	await press("interact")
	if not f.hand or not await go(f, holder(f, to)):
		return false
	await press("interact")
	return f.holders[to].lit

## up the side of the tower
func climb(x: float) -> void:
	for k in range(1, 11):
		var to := x + (131.0 if k % 2 else 219.0) if k < 10 else x + 175.0
		var y := w.global_position.y
		for tries in 4:
			Input.action_press("jump")
			await frames(14)
			Input.action_press("move_right" if to > w.global_position.x else "move_left")
			for i in 40:
				await physics_frame
				if absf(to - w.global_position.x) < 14.0:
					Input.action_release("move_left")
					Input.action_release("move_right")
				if i > 6 and w.is_on_floor():
					break
			let_go()
			await frames(8)
			if w.global_position.y < y - 40.0:
				break

func saw(f: Node2D) -> Array:
	return f.holders.map(func(h): return h.lit)

func _run() -> void:
	PM = root.get_node("ProgressManager")
	PM.save_path = "user://test_book5.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	await enter()
	var f := floor_of(0)
	var only := OS.get_environment("ONLY")
	if only in ["", "rules"]:
		await _rules(f)
	for k in WAYS.size():
		if only != "" and only != str(k):
			continue
		f = floor_of(k)
		w.global_position = Vector2(2750.0 if f.mirrored else 60.0, f.global_position.y - 2)
		w.velocity = Vector2.ZERO
		await frames(20)
		await talk()
		var t0 := Engine.get_physics_frames()
		var ok := true
		for m: Array in WAYS[k]:
			if not await move(f, m[0], m[1]):
				ok = false
				print("  stopped at ", m, " in cell ", cell(f), " lit ", saw(f), " hand ", f.hand)
				for l in [1, 0]:
					print("  ", "".join(range(N).map(func(c): return "#" if ground_at(f, c, l) else ".")))
				break
			if m != WAYS[k][-1] and f.is_solved():
				ok = false
		check(ok and f.is_solved(), "floor %d opens by its answer, on foot (%d s)" % [k, (Engine.get_physics_frames() - t0) / 60])
		check(f.stones.all(func(s): return s.shape.disabled == s.wall), "floor %d: once open, every stone stays and every wall is gone" % k)
		await walk(f.global_position.x + (-80.0 if f.mirrored else 2180.0))
		check(absf(f.at().x - 1050.0) > 1100.0, "floor %d: he walks out through the door" % k)
		if k < 2:
			var x := 0.0 if f.mirrored else 2450.0
			await walk(x + 175.0)
			await climb(x)
			await talk()
			check(W.place() == k + 1 and w.is_on_floor(), "floor %d: the stair takes him to the next" % k)
		await enter()
		f = floor_of(k)
		check(f.is_solved() and f.stones.all(func(s): return s.shape.disabled == s.wall), "floor %d: still open after a new start" % k)
		check(f.holders.all(func(h): return not h.enabled), "floor %d: and its holders ask for nothing" % k)
	print("book 5: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

func _rules(f: Node2D) -> void:
	var first: Node2D = f.holders[1]
	check(first.lit and ground_at(f, 8, 0), "the stones by a burning holder are there")
	check(not ground_at(f, 16, 0), "the stones no flame reaches are not")
	await go(f, holder(f, 1))
	await press("interact")
	await frames(3)
	check(f.hand and not first.lit and not ground_at(f, 8, 0), "the moment it is taken, they are gone")
	await go(f, holder(f, 0))
	var i : Node = w.get_parent().get_node("Interactor")
	await frames(3)
	check(i.current == null and f.holders[0].lit, "with one in his hand he cannot take another")
	# down the well with it
	w.global_position = f.global_position + Vector2(630, -20)
	await frames(60)
	check(cell(f) == holder(f, 1) and f.hand, "a fall takes him back to the holder he last touched, the flame still his")
	# off its floor with it
	w.global_position = Vector2(120, 598)
	await frames(6)
	check(not f.hand and first.lit, "a flame carried off its floor goes back to its holder")
	var g := floor_of(2)
	var wall: Dictionary = g.stones.filter(func(s): return s.wall)[0]
	check(wall.shape.disabled == not g.lights(wall.heart), "a wall stands only while it is lit")
	# only one of the two lanterns
	g.holders[-1].lit = true
	g.hand = true
	g.swap(g.holders[0] if not g.holders[0].lit else g.holders[4])
	check(not g.is_solved(), "one lantern of two does not open the door")
	PM.reset()
	await enter()
