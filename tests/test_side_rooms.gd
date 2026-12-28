extends SceneTree
## The rooms off the way in the first three books: beside one hard puzzle in each, another that opens the same
## way, and behind the hidden pages the hardest. Each is played with the real controls, and what is said of
## how many answers it has is counted here (the rails: tests/rails_solver.py).

var passed := 0
var failed := 0
var PM: Node
var W: Node
var w: CharacterBody2D
var B := &""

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

## walks until past x, or gives up; true if he got there
func walk(x: float, limit := 600) -> bool:
	var act := "move_right" if x > w.global_position.x else "move_left"
	var dir := signf(x - w.global_position.x)
	Input.action_press(act)
	for i in limit:
		await physics_frame
		if (x - w.global_position.x) * dir <= 0.0:
			break
	Input.action_release(act)
	await frames(12)
	return absf(x - w.global_position.x) < 40.0

## one jump toward x, ending when he lands again
func hop(x: float) -> void:
	var dir := signf(x - w.global_position.x)
	var act := "move_right" if dir > 0.0 else "move_left"
	Input.action_press(act)
	Input.action_press("jump")
	var up := false
	for i in 90:
		await physics_frame
		if (x - w.global_position.x) * dir <= 6.0:
			Input.action_release(act)
		if not w.is_on_floor():
			up = true
		elif up:
			break
	Input.action_release(act)
	Input.action_release("jump")
	await frames(2)

func enter(id: StringName, scene: String) -> void:
	if W:
		W.queue_free()
		await frames(3)
	B = id
	root.get_node("WorldManager").current_book = null      # as if come in from the library
	PM.set_event(B, "arrived", true)
	W = load("res://worlds/books/%s/%s.tscn" % [scene, scene]).instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(20)

## the narrator's own lines, wherever he was put down past their places
func talk_through() -> void:
	var box: Node = W.get_node("UI/DialogueBox")
	for i in 300:
		if box.is_open():
			box.advance()
		await frames(1)

func has(k: String) -> bool:
	return PM.has(B, "puzzles", k)

func put(p: Vector2) -> void:
	w.global_position = p
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(20)

func use(x: float) -> void:
	await walk(x)
	await press("interact")
	await frames(16)

## up to a door, and through it
func through(n: String) -> void:
	await use(W.get_node(n).global_position.x)

func until(cond: Callable, limit := 900) -> bool:
	for i in limit:
		if cond.call():
			return true
		await physics_frame
	return false

func slash_at(x: float) -> void:
	await walk(x - 60.0)
	await walk(x - 34.0)
	await press("attack")
	await frames(30)

## in by the door beside the hard puzzle, which stays unsolved; and once the other is solved, out behind it
func _aside(hard: String, near: Vector2) -> Node:
	await put(near)
	check(not W.get_node("AsideIn").is_open() and not W.get_node("AsideOut").is_open(), "%s: the far door is shut at first" % B)
	await through("AsideDoor")
	var a: Node = W.get_node("Aside")
	check(a.inside() and absf(w.global_position.y - 600.0) < 4.0, "in by the side door %s" % w.global_position)
	check(W.get_node("UI/HUD").title.text == a.title, "the room is named")
	check(not has(hard), "the hard one is still unsolved")
	return a

func _out(a: Node, hard: String) -> void:
	check(a.is_solved(), "%s is solved" % a.key)
	await through("AsideOut")
	var far: Vector2 = W.get_node("AsideIn").global_position
	check(w.global_position.distance_to(far) < 30.0 and not has(hard), "out behind it, and %s still waits %s" % [hard, w.global_position])
	check(w.get_node("Camera").limit_right == int(W.width), "the view is the book's again")

## the sealed door by the way in: shut for each page missing
func _sealed(near: Vector2) -> Node:
	var d: Node = W.get_node("SealedDoor")
	await put(near)
	for i in d.items.size():
		check(not d.is_open(), "sealed with %d of %d pages" % [i, d.items.size()])
		PM.mark(B, "items", d.items[i])
	await frames(4)
	await through("SealedDoor")
	var r: Node = W.get_node("SecretRoom")
	check(r.inside(), "all its pages found, the sealed door lets him in")
	return r

func _first() -> void:
	await enter(&"wing1_book1", "stopped_clocks")
	var a: Node = await _aside("moon_mirrors", Vector2(12790, 598))
	var o: float = a.global_position.x
	# straight across does not do it
	await walk(o + 1120.0)
	await frames(40)
	check(not a.is_solved(), "walking straight across leaves the hands apart: %s" % [a.hands])
	await walk(o + 150.0)
	# the brass hand on its own strip, onward on foot and back through the air
	for i in 40:
		if a.right(0):
			break
		var left: float = fposmod(1.0 - a.hands[0], 1.0) * 900.0
		if w.global_position.x > o + 480.0:
			await hop(w.global_position.x - 170.0)
		else:
			await walk(minf(w.global_position.x + left, o + 545.0))
	check(a.right(0), "the brass hand at midnight: %s" % [a.hands])
	var was: float = a.hands[0]
	await until(func(): return root.get_node("AbilityManager").stop_rest <= 0.0)
	await press("time_stop")
	await walk(o + 900.0)
	check(absf(a.hands[0] - was) < 0.01, "with time held the middle strip counts nothing")
	await until(func(): return root.get_node("AbilityManager").time_runs())
	for i in 40:
		if a.is_solved() or a.right(1):
			break
		if w.global_position.x > o + 1010.0:
			await walk(w.global_position.x - minf(a.hands[1] * 900.0, w.global_position.x - o - 840.0))
		else:
			await hop(w.global_position.x + 120.0)
	await frames(40)
	await _out(a, "moon_mirrors")

	var r: Node = await _sealed(Vector2(260, 598))
	# every state from the start, by blows
	var seen := {str(r.START): true}
	var ring: Array = [r.START]
	var blows := 0
	while blows < 40 and not ring.any(func(s): return s == [3, 3, 3, 3, 3]):
		var next: Array = []
		for s in ring:
			for h in r.HIT:
				var t: Array = s.duplicate()
				t[h] += 1
				while r.due(t) >= 0:
					r.stroke(t, r.due(t))
				if not seen.has(str(t)):
					seen[str(t)] = true
					next.append(t)
		ring = next
		blows += 1
	check(blows == 11, "eleven blows at the fewest: %d" % blows)
	var first := -1
	for n in blows + 1:
		var t: Array = r.START.duplicate()
		t[0] += n
		t[3] += blows - n
		while r.due(t) >= 0:
			r.stroke(t, r.due(t))
		if t == [3, 3, 3, 3, 3]:
			first = n
	o = r.global_position.x
	await slash_at(o + r.X0)
	check(r.state == [2, 2, 2, 2, 2], "a slash moves the first hand a quarter %s" % [r.state])
	await slash_at(o + r.X0 + r.STEP)
	check(r.state == [2, 2, 2, 2, 2], "the barred one is out of reach")
	await use(o + 205.0)
	check(r.state == r.START, "the chain sets them back")
	for k in [[0, first], [3, blows - first]]:
		for i in k[1]:
			await slash_at(o + r.X0 + r.STEP * k[0])
			await until(func(): return r.due(r.state) < 0)
	await frames(10)
	check(r.is_solved(), "%d and %d: all five at midnight %s" % [first, blows - first, r.state])
	await through("SealedBack")
	check(w.global_position.x < 400.0, "back at the city gate")

func _second() -> void:
	await enter(&"wing1_book2", "yesterday")
	await put(Vector2(1000, 598))
	await talk_through()
	var a: Node = await _aside("cracks", Vector2(6600, 598))
	var ways := 0
	for back in range(-1, 5):
		for m in 32:
			a.back = back
			a.side = range(5).map(func(i): return 1 + (m >> i & 1))
			ways += int(a.level())
	a.back = -1
	a.side = [0, 0, 0, 0, 0]
	check(ways == 2, "one way of 192 and its mirror level the beam: %d" % ways)
	var o: float = a.global_position.x
	for i in 5:
		for n in (1 if i in [0, 2] else 2):
			await use(o + a.X0 + i * a.STEP)
	await frames(80)
	check(not a.is_solved() and a.lean() != 0, "as they are today it leans by %d" % a.lean())
	await slash_at(o + a.X0)
	check(a.back == 0, "the jug as it was yesterday")
	await slash_at(o + a.X0 + 2 * a.STEP)
	check(a.back == 2, "the sack yesterday, and the jug home to today")
	await frames(80)
	await _out(a, "cracks")

	var r: Node = await _sealed(Vector2(380, 598))
	o = r.global_position.x
	var o_y: float = r.global_position.y
	var X := func(c: int) -> float: return o + r.X0 + c * r.COL
	var still := func(i: int) -> bool: return absf(r._bodies[i].position.x - r.cell(0, r.BOARDS[i][2]).x) < 1.0
	await walk(X.call(5))
	await hop(X.call(5))
	var plan := [1, 3, 5, 7, 6, 4, 6, -1, 2, 5, 7, 6]
	for k in plan.size():
		var i: int = plan[k]
		if i < 0:                      # down onto the board lying under this one's day
			await walk(X.call(0))
			await frames(20)
			Input.action_press("move_down")
			await press("jump")
			Input.action_release("move_down")
			await frames(40)
			continue
		if i == 4 and r.under() != 4 and w.global_position.y < o_y - 300.0:
			await walk(X.call(0))          # off the edge, for a jump would land on the ledge above
			await frames(20)
		elif r.under() != i:
			await hop(o + r._bodies[i].position.x)
		check(r.under() == i, "on board %d (%d) %s held %d" % [i, r.under(), w.global_position - r.global_position, r.held])
		await press("interact")
		await until(func(): return still.call(i), 300)
		await walk(o + r._bodies[i].position.x)
		await frames(40)
	check(r.lit == [true, true, true], "three marks passed in one climb")
	await hop(X.call(0))
	await frames(10)
	check(r.is_solved(), "up on the highest ledge %s" % (w.global_position - r.global_position))
	await put(Vector2(o + 1000.0, 598))
	await through("SealedBack")
	check(w.global_position.x < 500.0, "back in the street")

	# its two hidden pages can be come by: the cellar's, under the letter house
	PM.book(B).items.clear()
	await enter(&"wing1_book2", "yesterday")
	await put(Vector2(2410, 598))
	Input.action_press("move_down")
	await frames(20)
	await press("jump")
	Input.action_release("move_down")
	await frames(60)
	await walk(2640)
	await frames(10)
	check(PM.has(B, "items", "yesterday_cellar_page"), "the cellar's page is within reach %s" % w.global_position)

func _climb(h: Array) -> Array:
	var seen: Array = []
	for i in h.size():
		if h[i] == 1:
			seen.append(i)
	var k := 0
	while k < seen.size():
		var i: int = seen[k]
		k += 1
		for j in h.size():
			var far: int = absi(i - j)
			if h[j] > 0 and not j in seen and ((far == 1 and h[j] - h[i] <= 1) or (far == 2 and h[j] <= h[i])):
				seen.append(j)
	return seen

func _third() -> void:
	PM.set_event(&"wing1_book3", "city", true)
	await enter(&"wing1_book3", "tomorrow")
	var a: Node = await _aside("clock", Vector2(6225, 598))
	var ways := 0
	for n in 3125:
		var p := [n % 5 + 1, n / 5 % 5 + 1, n / 25 % 5 + 1, n / 125 % 5 + 1, n / 625 + 1]
		if range(1, 6).all(func(v): return v in p) and a.night(p) == a.WANT:
			ways += 1
	check(ways == 2, "two orders of 120 come out right by tomorrow: %d" % ways)
	var o: float = a.global_position.x
	await use(o + 230.0)
	check(W.ahead and not a.is_solved(), "set as the shapes are, tomorrow is another order: %s" % [a.night(a.row)])
	await use(o + 230.0)
	# 4 2 1 3 5 -> 4 5 2 1 3
	for i in [4, 1, 2, 3, 4]:
		await use(o + a.X0 + i * a.STEP)
	check(a.row == [4, 5, 2, 1, 3] and a.hand == 0, "set today %s" % [a.row])
	await use(o + 230.0)
	await _out(a, "clock")

	var r: Node = await _sealed(Vector2(260, 598))
	if W.ahead:
		await use(r.global_position.x + 195.0)
	var good: Array = []
	for n in 16384:
		var b: Array = []
		for i in 7:
			b.append(n >> (2 * i) & 3)
		var h1: Array = r.night(b, b.map(func(k): return mini(k, 1)))
		var h2: Array = r.night(b, h1)
		var h3: Array = r.night(b, h2)
		if h2[2] == 3 and h3[6] >= 4 and 2 in _climb(h2) and 6 in _climb(h3):
			good.append(b)
	check(good.size() == 2 and [2, 2, 1, 3, 2, 2, 1] in good, "two plantings of 16384 serve both days: %s" % [good])
	o = r.global_position.x
	for i in 7:
		for n in [2, 2, 1, 3, 2, 2, 1][i]:
			await use(o + r.X0 + i * r.STEP)
	check(r.beds == [2, 2, 1, 3, 2, 2, 1], "planted %s" % [r.beds])
	await use(o + 195.0)
	await use(o + 290.0)
	check(r.day == 2, "two days on")
	for i in 3:
		if i == 0:
			await walk(o + r.X0 - 50.0)
		await hop(o + r.X0 + i * r.STEP)
	await press("interact")
	await frames(10)
	check(r.drawn, "from the reed's crown the chain draws the bolt %s" % (w.global_position - r.global_position))
	await walk(o + 330.0)
	await frames(50)
	await use(o + 290.0)
	check(r.day == 3 and r.drawn, "the third day, and the bolt still drawn")
	await walk(o + r.X0 + 3 * r.STEP - 60.0)
	for i in [3, 4, 5, 6]:
		await hop(o + r.X0 + i * r.STEP)
	await hop(o + 1200.0)
	await walk(o + 1300.0)
	check(r.is_solved(), "past the drawn bolt on the ledge %s" % (w.global_position - r.global_position))
	check(not has("clock"), "and nothing up here settles the dawn clock")
	await put(Vector2(o + 150.0, 598))
	await through("SealedBack")
	check(w.global_position.x < 260.0, "back at the gate of tomorrow")

func _run() -> void:
	PM = root.get_node("ProgressManager")
	PM.save_path = "user://test_side_rooms.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	PM.abilities.append("time_stop")
	await _first()
	await _second()
	await _third()
	# nothing else was settled by being in them (book 3's three are those he was put down past)
	for b in [[&"wing1_book1", ["counting_walk", "five_clocks"]], [&"wing1_book2", ["door", "yesterday_scales", "dust_rails"]], [&"wing1_book3", ["fork", "danger", "square", "tilted_shelf", "tomorrow_garden"]]]:
		check(PM.book(b[0]).puzzles == b[1], "%s: only its own rooms were settled %s" % [b[0], PM.book(b[0]).puzzles])
	# coming back later: what was solved stays so, and the ways stay open
	PM.load_game()
	for b in [[&"wing1_book1", "stopped_clocks"], [&"wing1_book2", "yesterday"], [&"wing1_book3", "tomorrow"]]:
		await enter(b[0], b[1])
		check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved() and W.get_node("AsideIn").is_open(), "%s keeps both rooms" % b[1])
	print("RESULT passed=%d failed=%d" % [passed, failed])
	quit(1 if failed > 0 else 0)
