extends SceneTree
## Book 5, the great lighthouse: every floor walked with the real controls, by the answer tools/find_light.cpp
## gives for its map, and the ways round that must not work. ONLY=<floor> plays one floor, ONLY=rules none.

const B := &"wing2_book2"
const N := 30
## the finder's shortest answers: a flame taken (-), set (+), a dish turned (d), a drawing read (c), the statue caught on its stone (*)
const WAYS := [
	"-0 +2 -1 +3 -2 +4 -3 +6",
	"-0 +7 -1 +3 -7 +5 -3 +6 -5 +4 -6 +8",
	"-0 +3 -2 +5 -3 +6 -5 +7 -1 +0 -6 +3 -0 +8",
	"-0 +2 -1 +3 -2 +6 -3 +4 -4 +5 -5 +7",
	"d0 d0 -1 +2 d0 d0 -2 +4 -0 d0 +2 -4 +1 -2 +5",
	"-0 +0* -1 +5 -0 +2 -5 +3 -2 +4 -3 +0* -4 +6",
	"-0 +3 -1 +6 -2 +5 -6 +4 -3 +7 c1 c3 -4 +6 -5 +3 -6 +4 c0 c2 -3 +8",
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
	for i in N * f.levels:
		solid.append(ground_at(f, i % N, i / N))
	var blocked := func(c: int, l: int) -> bool:
		var p := f.global_position + Vector2((c + 0.5) * 70.0, -210.0 * l - 40.0)
		return _hit(p + Vector2(-34, 0), p + Vector2(34, 0))
	var under := func(c: int, l: int) -> int:            # what he comes down on, from storey l
		for d in range(l - 1, -1, -1):
			if solid[d * N + c]:
				return d * N + c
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
		var foot := f.global_position + Vector2((c + 0.5) * 70.0, -210.0 * l)
		if l < f.levels - 1 and _hit(foot + Vector2(0, -150), foot + Vector2(0, -120)) and not blocked.call(c, l):
			next.append(i + N)
		for s in [-1, 1]:
			for k in range(1, 5):
				var c2: int = c + s * k
				if c2 < 0 or c2 >= N:
					break
				if l > 0 and not solid[c2 + l * N] and range(1, k).all(func(j): return not solid[c + s * j + l * N]):
					next.append(under.call(c2, l))
				if blocked.call(c2, l):
					break
				if k <= 3:
					next.append(l * N + c2)
				if solid[l * N + c2]:
					break
		if l > 0:
			next.append(under.call(c, l))
		for j in next:
			if j >= 0 and solid[j] and not prev.has(j):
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
		if j == here + N:                           # up the steps
			await walk(mid(f, here))
			for k in 3:
				Input.action_press("jump")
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

func holder(f: Node2D, i: int) -> int:
	return cell_of(f, f.holders[i].position)

func act(f: Node2D, what: String) -> bool:
	var i := int(what.substr(1))
	if what[0] == "d":
		var d: Node2D = f.dishes[i]
		var was: int = d.turns
		if not await go(f, cell_of(f, d.position)):
			return false
		await press("interact")
		return d.turns != was
	if what[0] == "c":
		if not await go(f, cell_of(f, f.clues[i].position)):
			return false
		await press("interact")
		return f.clues[i].read
	if not await go(f, holder(f, i)):
		return false
	if what.ends_with("*"):                      # wait for the statue to come over its stone
		for k in 2400:
			if absf(f.statue.position.x - f.statue.plate) < 8.0:
				break
			await physics_frame
	await press("interact")
	return f.holders[i].lit == (what[0] == "+") and (not what.ends_with("*") or f.statue.holds())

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
	PM.save_path = "user://test_book5_%s.json" % OS.get_environment("ONLY")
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
		var acts: PackedStringArray = WAYS[k].split(" ")
		for m in acts:
			if not await act(f, m):
				ok = false
				print("  stopped at ", m, " in cell ", cell(f), " lit ", saw(f), " hand ", f.hand)
				for l in [1, 0]:
					print("  ", "".join(range(N).map(func(c): return "#" if ground_at(f, c, l) else ".")))
				break
			if m != acts[-1] and f.is_solved():
				ok = false
		check(ok and f.is_solved(), "floor %d opens by its answer, on foot (%d s)" % [k, (Engine.get_physics_frames() - t0) / 60])
		check(f.stones.all(func(s): return s.shape.disabled == s.wall), "floor %d: once open, every stone stays and every wall is gone" % k)
		await talk()
		await walk(f.global_position.x + (-80.0 if f.mirrored else 2180.0))
		check(absf(f.at().x - 1050.0) > 1100.0, "floor %d: he walks out through the door" % k)
		if k < WAYS.size() - 1:
			var x := 0.0 if f.mirrored else 2450.0
			await walk(x + 175.0)
			await climb(x)
			await talk()
			check(W.place() == k + 1 and w.is_on_floor(), "floor %d: the stair takes him to the next" % k)
		await enter()
		f = floor_of(k)
		check(f.is_solved() and f.stones.all(func(s): return s.shape.disabled == s.wall), "floor %d: still open after a new start" % k)
		check(f.holders.all(func(h): return not h.enabled), "floor %d: and its holders ask for nothing" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "6"]:
		await _ending(floor_of(6))
	print("book 5: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

## the lighthouse is lit: the scrap before the great lamp ends the book
func _ending(f: Node2D) -> void:
	check(not PM.book(B).completed, "the book is not over before its scrap is read")
	w.global_position = f.global_position + Vector2(2204, -632)
	w.velocity = Vector2.ZERO
	await frames(30)
	await talk()
	await press("interact")
	await frames(6)
	check(W.talking(), "the scrap can be read")
	await talk()
	check(PM.book(B).completed and not W.talking(), "read, it ends the book, and he can go on")
	await walk(f.global_position.x + 2402.0)
	var i: Node = W.get_node("Interactor")
	await frames(3)
	check(i.current == W.get_node("LastExit"), "the way back to the library is beside the lamp")

func put(at: Vector2) -> void:
	w.global_position = at
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(24)
	await talk()

## a jump to the middle of a stone, steering for it
func hop(x: float) -> void:
	var s := signf(x - w.global_position.x)
	Input.action_press("jump")
	Input.action_press("move_right" if s > 0 else "move_left")
	for i in 90:
		await physics_frame
		if (x - w.global_position.x) * s < 12.0:
			let_go()
		if i > 8 and w.is_on_floor():
			break
	let_go()
	await frames(8)

## the rooms off the way
func _side() -> void:
	PM.reset()
	await enter()
	# the mirrors, in place of the statue's floor
	await put(Vector2(2755, -2902))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and w.is_on_floor(), "the door by the statue's floor leads to the mirrors")
	check(not W.get_node("AsideOut").is_open(), "whose far door is shut")
	# every board he can come to still has a way out
	var seen := {"": 0}
	var q := [{}]
	var back := {}
	var homes := []
	while not q.is_empty():
		var t: Dictionary = q.pop_front()
		a.turned = t.duplicate()
		var id := _name(t)
		if a.run().home:
			homes.append(id)
			continue
		for c: int in a.reached():
			a.turned = t.duplicate()
			a._flip(c)
			var n := _name(a.turned)
			back.get_or_add(n, []).append(id)
			if not seen.has(n):
				seen[n] = seen[id] + 1
				q.append(a.turned.duplicate())
	var good := {}
	for h in homes:
		good[h] = true
	var stack := homes.duplicate()
	while not stack.is_empty():
		for b in back.get(stack.pop_back(), []):
			if not good.has(b):
				good[b] = true
				stack.append(b)
	check(good.size() == seen.size(), "from each of its %d boards the beam can still be brought home" % seen.size())
	check(homes.map(func(h): return seen[h]).min() == a.ANSWER.size(), "in %d turns at the fewest" % a.ANSWER.size())
	a.turned = {}
	a.chosen = a.reached()[0]
	for c: int in a.ANSWER:
		await walk(a.global_position.x + a.SPOTS[1])
		for k in 12:
			if a.chosen == c:
				break
			await press("interact")
		await walk(a.global_position.x + a.SPOTS[2])
		await press("interact")
	check(a.is_solved(), "turned with the buttons, the beam comes to the lighthouse")
	await walk(4210)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - 45) < 40 and w.global_position.y < -2890 and not W.solved(5), "and its door comes out behind the statue's gate, whose floor still waits")
	# the hidden pages, and the room they open
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [["WallPage", 2], ["TowerPage", 6]]:
		var f := floor_of(k[1])
		PM.mark(B, "puzzles", W.PLACES[k[1]][1])
		f.settle()
		await frames(4)
		var p: Vector2 = W.get_node(k[0]).global_position
		await put(f.global_position + (Vector2(1575, -212) if k[1] == 2 else Vector2(735, -632)))
		check(await go(f, cell_of(f, p - f.global_position + Vector2(0, 40))), "%s can be walked to" % k[0])
		await frames(10)
	check(d.is_open(), "both found, it opens")
	await put(Vector2(290, -2902))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the secret room")
	var o := r.global_position
	await put(o + Vector2(300, -2))
	await hop(o.x + 435.0)
	await frames(60)
	check(w.global_position.x < o.x + 330.0, "with a lamp burning the stones hold nobody")
	await walk(o.x + r.LAMPS[1])
	await press("interact")
	check(r.lit == 1, "one lamp puts out the other")
	await press("interact")
	check(r.lit == -1, "and can be put out itself")
	await walk(o.x + 318.0, 3.0)
	for s: Array in r.STONES:
		var m: Vector2 = o + r.stone(s).get_center()
		await hop(m.x)
		if absf(w.global_position.x - m.x) > 45.0 or absf(w.global_position.y - (o.y - s[1] * 70.0)) > 6.0:
			print("  fell short of ", s, " at ", w.global_position - o)
			break
	await hop(o.x + 1290.0)
	await walk(o.x + 1330.0)
	check(r.is_solved(), "in the dark, by heart, he comes across")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("Aside").run().home and W.get_node("SecretRoom").is_solved(), "both rooms stay settled after a new start")
	PM.reset()
	await enter()

func _name(t: Dictionary) -> String:
	var k := t.keys()
	k.sort()
	return str(k) if not k.is_empty() else ""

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
	# ice and rope
	var g4 := floor_of(3)
	var ice: Array = g4.stones.filter(func(s): return s.kind == "i")
	var loads: Array = g4.stones.filter(func(s): return s.kind == "r")
	check(ice.all(func(s): return g4.there(s)) and not loads.any(func(s): return g4.there(s)), "the ice is whole and the load hangs until he comes")
	var from: Node2D = g4.holders.filter(func(h): return h.lit)[0]
	for h: Node2D in g4.holders:
		var near: Array = ice.filter(func(s): return s.heart.distance_to(h.position - Vector2(0, 70)) <= 170.0)
		if near.is_empty():
			continue
		g4.swap(from)
		g4.swap(h)
		check(near.all(func(s): return not g4.there(s)), "a flame beside ice melts it")
		g4.swap(h)
		check(near.all(func(s): return not g4.there(s)), "and it does not come back when the flame is taken")
		g4.swap(from)
		break
	if not g4.rope.lit:
		g4.swap(from)
		g4.swap(g4.rope)
	g4.swap(g4.rope)
	check(loads.all(func(s): return g4.there(s)), "the load comes down when its rope is burnt, and stays")
	# the copper dish
	var g5 := floor_of(4)
	var dish: Node2D = g5.dishes[0]
	var far: Vector2 = dish.head() + Vector2(490, 0)
	check(g5.caught(dish) and not g5.lights(far), "a dish by a burning holder is lit, and throws nothing where it does not face")
	g5.turn(dish)
	check(g5.lights(dish.head() + Vector2(0, -210)), "one turn sends its light to the other level")
	g5.turn(dish)
	check(g5.lights(far), "the next sends it to the other side")
	for h: Node2D in g5.holders:
		h.lit = false
	g5.settle()
	check(not g5.caught(dish) and not g5.lights(far), "and with no light on it, it throws none")
	# the statue
	var g6 := floor_of(5)
	var st: Node2D = g6.statue
	var gates: Array = g6.stones.filter(func(s): return s.kind == "g")
	for h: Node2D in g6.holders:
		h.lit = false
	g6.settle()
	await frames(5)
	var x0 := st.position.x
	await frames(60)
	check(st.position.x != x0 and gates.all(func(s): return g6.there(s)), "in the dark it walks, and the gates stay shut")
	for k in 2400:
		if absf(st.position.x - st.plate) > 100.0:
			break
		await physics_frame
	g6.holders[0].lit = true
	g6.settle()
	await frames(5)
	check(st.still and not st.holds() and gates.all(func(s): return g6.there(s)), "lit off its stone it stops, and opens nothing")
	g6.holders[0].lit = false
	g6.settle()
	for k in 2400:
		if absf(st.position.x - st.plate) < 8.0:
			break
		await physics_frame
	g6.holders[0].lit = true
	g6.settle()
	await frames(5)
	check(st.holds() and not gates.any(func(s): return g6.there(s)), "lit on its stone it opens the gates")
	g6.holders[0].lit = false
	g6.settle()
	await frames(60)
	check(gates.all(func(s): return g6.there(s)), "and they shut when the light goes")
	# the last lighthouse
	var g7 := floor_of(6)
	var fire: Array = g7.holders.filter(func(h): return h.lit)
	for h: Node2D in g7.holders:
		h.lit = false
	g7.settle()
	await frames(2)
	check(g7.clues.size() == 4 and not g7.clues.any(func(c): return c.enabled), "no drawing can be read in the dark")
	g7.holders[-1].lit = true
	g7.holders[-2].lit = true
	g7.read(g7.clues[0])
	check(not g7.is_solved(), "both lanterns burning do not light it while a drawing is unread")
	for c: Node2D in g7.clues.slice(0, 3):
		c.use(w)
	check(not g7.is_solved(), "nor with three of the four")
	g7.holders[-1].lit = false
	g7.clues[3].use(w)
	check(not g7.is_solved(), "nor with all four and one lantern")
	await enter()
	g7 = floor_of(6)
	check(g7.clues.all(func(c): return c.read) and g7.holders.filter(func(h): return h.lit).size() == fire.size(), "what was read stays read after a new start, and the flames are back where they began")
	PM.reset()
	await enter()
