extends SceneTree
## Book 6, the halls of black glass: each played with the real controls by the answer tools/find_mirror_hall.cpp
## gives for its map, and what must not work. ONLY=<hall> plays one hall, ONLY=rules none.

const B := &"wing2_book3"
const N := 30
## the finder's shortest answers: a mirror taken (-), set (+) looking left, right or up, a shard taken in a cell (c)
const WAYS := [
	"-0 +4< c24x0 -4 +4> c4x0",
	"-0 +4< c27x1 -4 +5< c11x1 -5 +5> c3x1",
	"-1 +3< -0 +1< -3 c10x0 +3< -1 +0> -3 +2< -0 +4> -2 +5> c19x0",
	"-0 +3> -1 +5> -3 +4< -5 +0> c13x1 -0 +5> -4 +4> -5 +0> c2x1",
	"-2 +1~ -3 +2< -1 +5> -2 +3> -5 +4< c26x2 -4 +4> c12x2",
	"-0 +0> -1 +5< -0 +1> -5 +0> -1 +1< -0 +4> -1 +1> c2x0 -4 +4< c21x0",
	"-2 +5< -1 +6> -5 +4< -6 +2< -4 +5> -2 +2> c5x2 c4x1 -5 +5< -2 +0~ c23x1 c12x0",
]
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
	W = load("res://worlds/books/black_mirrors/black_mirrors.tscn").instantiate()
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

func hall_of(k: int) -> Node2D:
	return W.get_node("Hall%d" % k)

# --- how he gets from one cell to another, worked out from what really stands there now ---------------

func path(f: Node2D, from: int, to: int) -> Array:
	var v := func(i: int) -> Vector2i: return Vector2i(i % N, i / N)
	var solid := func(c: int, l: int) -> bool: return f.seen.floor.has(Vector2i(c, l)) and not f.seen.wall.has(Vector2i(c, l))
	var under := func(c: int, l: int) -> int:            # what he comes down on, from storey l
		for d in range(l - 1, -1, -1):
			if f.seen.floor.has(Vector2i(c, d)):
				return d * N + c if solid.call(c, d) else -1
		return -1
	var prev := {from: -1}
	var q := [from]
	while not q.is_empty():
		var i: int = q.pop_front()
		if i == to:
			break
		var l := i / N
		var c := i % N
		var next := []
		if l < f.levels - 1 and f.seen.step.has(v.call(i)) and not f.seen.wall.has(Vector2i(c, l + 1)):
			next.append(i + N)
			for s in [-1, 1]:                        # or off the steps, onto the floor beside them
				if c + s >= 0 and c + s < N and not f.seen.wall.has(Vector2i(c + s, l + 1)) and not solid.call(c, l + 1):
					next.append(i + N + s)
		for s in [-1, 1]:
			for k in range(1, 4):
				var c2: int = c + s * k
				if c2 < 0 or c2 >= N or f.seen.wall.has(Vector2i(c2, l)):
					break
				if l > 0 and k == 1 and not f.seen.floor.has(Vector2i(c2, l)):
					next.append(under.call(c2, l))
				if solid.call(c2, l):
					next.append(l * N + c2)
					break
		if l > 0 and not f.seen.wall.has(Vector2i(c, l - 1)):
			next.append(under.call(c, l))
		for j in next:
			if j >= 0 and solid.call(j % N, j / N) and not prev.has(j):
				prev[j] = i
				q.append(j)
	if not prev.has(to):
		return []
	var out := [to]
	while prev[out[0]] != -1:
		out.push_front(prev[out[0]])
	return out

func cell(f: Node2D) -> int:
	return cell_of(f, f.at())

func cell_of(f: Node2D, p: Vector2) -> int:
	return clampi(int(p.x / 70.0), 0, N - 1) + N * clampi(int((60.0 - p.y) / 210.0), 0, f.levels - 1)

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
		if OS.has_environment("SAY"):
			print("  ", here, " > ", j, " of ", p, " at ", f.at())
		if j / N > here / N:                        # up the steps
			await walk(mid(f, here))
			for k in 3:
				Input.action_press("jump")
				if k == 2 and j != here + N:
					await frames(12)
					Input.action_press("move_right" if j > here + N else "move_left")
					for i in 60:
						await physics_frame
						if absf(mid(f, j) - w.global_position.x) < 16.0:
							break
					let_go()
				await frames(24)
				Input.action_release("jump")
				await frames(24)
		elif j < here and j % N == here % N:                         # down through the boards
			await walk(mid(f, here))
			for k in 4:
				if f.at().y > -210.0 * (j / N) - 20.0:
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

func act(f: Node2D, what: String) -> bool:
	if what[0] == "c":
		var c := Vector2i(int(what.substr(1).get_slice("x", 0)), int(what.get_slice("x", 1)))
		var had: int = f.got.size()
		if not await go(f, c.x + N * c.y):
			return false
		await press("interact")
		return f.got.size() == had + 1
	var s: Node2D = f.stands[int(what.substr(1))]
	if not await go(f, s.cell.x + N * s.cell.y):
		return false
	if what[0] == "-":
		await press("interact")
		return not f.in_hand().is_empty() and f.on_stand(s.index).is_empty()
	if not s.flat:                                # it looks at him: he turns before he sets it down
		await press("move_right" if what.ends_with("<") else "move_left", 2)
		await walk(s.global_position.x, 14.0)
		var way := 1 if what.ends_with("<") else -1
		if w.facing != way:
			await press("move_right" if way > 0 else "move_left", 1)
	await press("interact")
	return f.on_stand(s.index).get("way", -1) == "<>~".find(what[-1])

func _run() -> void:
	PM = root.get_node("ProgressManager")
	PM.save_path = "user://test_book6_%s.json" % OS.get_environment("ONLY")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	await enter()
	var only := OS.get_environment("ONLY")
	if only in ["", "rules"]:
		await _rules()
	for k in WAYS.size():
		if only != "" and only != str(k):
			continue
		var f := hall_of(k)
		await put(Vector2(f.global_position.x - 120.0, 598))
		var t0 := Engine.get_physics_frames()
		var ok := true
		var acts: PackedStringArray = WAYS[k].split(" ")
		for m in acts:
			if not await act(f, m):
				ok = false
				print("  stopped at ", m, " in cell ", cell(f), " at ", f.at(), " facing ", w.facing, " mirrors ", f.mirrors)
				for l in range(f.levels - 1, -1, -1):
					print("  ", "".join(range(N).map(func(c): return "|" if f.seen.wall.has(Vector2i(c, l)) else "+" if f.seen.step.has(Vector2i(c, l)) else "#" if f.seen.floor.has(Vector2i(c, l)) else ".")))
				break
			if m != acts[-1] and f.is_solved():
				ok = false
		check(ok and f.is_solved(), "hall %d opens by its answer, on foot (%d s)" % [k, (Engine.get_physics_frames() - t0) / 60])
		await frames(4)
		check(f.seen.wall.is_empty() and range(N).all(func(c): return f.seen.floor.has(Vector2i(c, 0))) and await go(f, N - 1), "hall %d: once open, he can walk to its end" % k)
		await walk(f.global_position.x + 2230.0)
		await talk()
		check(absf(f.at().x - 2230.0) < 30.0, "hall %d: and out through the gate" % k)
		await enter()
		f = hall_of(k)
		check(f.is_solved() and f.stands.all(func(s): return not s.enabled), "hall %d: still open after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "6"]:
		await _ending()
	print("book 6: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func put(at: Vector2) -> void:
	w.global_position = at
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(24)
	await talk()

## the rooms off the way
func _side() -> void:
	PM.reset()
	await enter()
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and w.is_on_floor(), "the door by the hall of the empty mirror leads to the picture")
	# the fewest turns, counted: and every turn can be taken back, so nobody is stuck
	var seen := {str(a.START): 0}
	var q := [a.START]
	var best := -1
	while best < 0:
		var t: Array = q.pop_front()
		for k in 6:
			var n: Array = a.turned(t, k)
			if not seen.has(str(n)):
				seen[str(n)] = seen[str(t)] + 1
				q.append(n)
				if a.whole(n):
					best = seen[str(n)]
	check(best == a.ANSWER.size(), "whole again in %d turns at the fewest" % best)
	for k: int in a.ANSWER:
		await walk(a.global_position.x + a.SPOTS[k])
		await press("interact")
	check(a.is_solved(), "turned with the posts, the picture is whole")
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and W.place() == 5 and not W.solved(5), "and its door comes out behind the empty mirror's gate, whose hall still waits")
	# the hidden pages, and the room they open
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [["FacePage", 4], ["PicturePage", 6]]:
		var f := hall_of(k[1])
		var p: Vector2 = W.get_node(k[0]).global_position
		PM.mark(B, "puzzles", W.PLACES[k[1]][1])
		f.settle()
		await put(f.global_position + Vector2(105, -2))
		check(await go(f, cell_of(f, p - f.global_position + Vector2(0, 40))), "%s can be walked to once its hall is settled" % k[0])
		await frames(10)
	check(d.is_open(), "both found, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the secret room")
	await walk(r.global_position.x + r.x_of(-2))
	await press("interact")
	check(r.other == r.START[1], "the reflection begins where it should")
	for x: int in r.ANSWER:
		await walk(r.global_position.x + r.x_of(x), 3.0)
		if OS.has_environment("SAY"):
			print("  he ", snappedf(r.his(), 0.01), " it ", snappedf(r.other, 0.01))
		if absf(r.his() - x) > 0.4:
			print("  stopped short of ", x, " at ", r.his(), " its ", r.other)
			break
	check(r.is_solved(), "turning back eight times, both stand on their stones")
	check(await walk(r.global_position.x + 1400.0), "and the way to the page is open")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both rooms stay settled after a new start")

func _ending() -> void:
	PM.reset()
	await enter()
	var g: Node2D = W.get_node("GreatMirror")
	await put(g.global_position + Vector2(0, -2))
	check(not g.enabled, "no shards, no picture")
	PM.mark(B, "puzzles", "ending")
	await frames(4)
	check(g.enabled and not PM.book(B).completed, "with the last hall settled the picture can be put together")
	await press("interact")
	await frames(230)
	check(W.talking(), "it turns, and there is a name behind it")
	await talk()
	check(PM.book(B).completed and not W.talking() and not g.enabled, "and that ends the book")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")

func _rules() -> void:
	# the hall's rule here and the finder's are one: each answer, step by step, only ever asks for what is there
	for k in WAYS.size():
		var f := hall_of(k)
		var all: Array = f.start.map(func(m): return m.duplicate())
		var got := []
		var ok := true
		for a: String in WAYS[k].split(" "):
			var i := int(a.substr(1).get_slice("x", 0))
			if a[0] == "-":
				for m in all:
					if m.stand == i:
						m.stand = -1
			elif a[0] == "+":
				for m in all:
					if m.stand < 0:
						m.stand = i
						m.way = "<>~".find(a[-1])
			else:
				var o: Dictionary = f.show_as(all)
				var at := Vector2i(i, int(a.get_slice("x", 1)))
				var hit := range(f.shards.size()).filter(func(s): return not s in got and at in o.shards[s])
				ok = ok and not hit.is_empty() and o.floor.has(at)
				got.append_array(hit.slice(0, 1))
		check(ok and got.size() == f.shards.size(), "hall %d: its answer finds every shard where the mirrors put it" % k)
	var f := hall_of(0)
	var s: Node2D = f.stands[0]
	await put(s.global_position + Vector2(0, -2))
	await press("interact")
	check(not f.in_hand().is_empty() and f.seen.floor == f.real.floor, "a mirror in his hand shows nothing: the hall is only what it is")
	await walk(f.global_position.x - 220.0)
	check(f.in_hand().is_empty() and not f.on_stand(0).is_empty(), "carried out of its hall, it is back on its stand")
	await put(s.global_position + Vector2(0, -2))
	await press("interact")
	var gap := -1
	for c in range(2, N - 2):
		if gap < 0 and not f.seen.floor.has(Vector2i(c, 0)) and not f.seen.floor.has(Vector2i(c + 1, 0)):
			gap = c
	await put(f.global_position + Vector2(gap * 70.0 + 70.0, -2))
	await frames(40)
	check(absf(w.global_position.x - s.global_position.x) < 20.0 and not f.in_hand().is_empty(), "a fall takes him back to the last stand, the mirror still with him")
	var full: Dictionary = f.on_stand(1)
	check(full.is_empty(), "nothing on the second stand yet")
	await press("move_left", 2)
	await put(s.global_position + Vector2(0, -2))
	await press("interact")
	check(f.on_stand(0).way == 1, "set down by one who faces left, it looks right")
	await press("interact")
	await press("move_right", 2)
	await walk(s.global_position.x, 14.0)
	if w.facing < 0:
		await press("move_right", 1)
	await press("interact")
	check(f.on_stand(0).way == 0, "and by one who faces right, left")
	# the blank mirror
	var e := hall_of(5)
	var b: Array = e.start.filter(func(m): return m.kind == "b")
	var at: Vector2i = e.stands[b[0].stand].cell
	var o: Dictionary = e.show_as(b)
	check(o.cover.keys().all(func(p): return not o.wall.has(p) and not o.step.has(p) and (not o.floor.has(p) or o.wall.has(p - Vector2i(0, 1)))) and not o.cover.has(at), "behind the empty mirror nothing is left")
	# what is half done is not kept, what is done is
	await enter()
	check(hall_of(0).mirrors == hall_of(0).start and hall_of(0).got.is_empty(), "a hall left half done begins again after a new start")
	PM.reset()
	await enter()
