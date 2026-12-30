extends SceneTree
## Book 8, the sleeping city: each street walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<street> walks one, ONLY=rules none.

const B := &"wing3_book2"
const HALLS := 7
## l r: to the next cell. L R: over one. u: up by the step. d: down through the board. j: a hop. *: use. w: look.
const WAYS := ["rRRRRR*LLLLLuRrRrRRuLlLlLL*rRRRrRw", "rRRRRR*lLLLLjrRurRRrulLlLLLjrRRRrRulLw", "RRRRR*lLLjRRRulLlLLurRrRr*lwlR*lLLjRRRulLlLlLu*lw", "rRRRRR*lLLLLuR*lRRRR*lLLLLuR*lRRRR*lLLLLuRRurRrr*LlLuLLjlw", "rRRRRRul*llLL*rRRRu*lLLLljLurRRjRrR**lLwLjrRRu*lLLLLlurw", "rRRRRRuL*lLLL*rRRRRuLLLL*luRrjlLd*rRRRRuLLLlLulwrwr*luRrjjrRrRjlLw", "R*rRRRRuLLLRLjLLuRrjllwluRrRrR*RwllLLjLLuRrjRRRdw"]
const LOUD := [2, 6, 8, 8, 9, 12, 15]            # how many noises that takes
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
	W = load("res://worlds/books/sleeping_city/sleeping_city.tscn").instantiate()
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
func put(at: Vector2) -> void:
	w.global_position = at
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(24)
	await talk()

func at(f: Node2D) -> Vector2:
	return w.global_position - f.global_position

func down() -> void:
	Input.action_press("move_down")
	await frames(3)
	await press("jump")
	Input.action_release("move_down")
	await frames(36)

## one move of a way, from the middle of a cell to the middle of the next
func move(f: Node2D, m: String) -> void:
	var x: float = f.global_position.x + f.LEFT + (floorf((w.global_position.x - f.global_position.x - f.LEFT) / f.CELL) + 0.5) * f.CELL
	match m:
		"l": await walk(x - f.CELL)
		"r": await walk(x + f.CELL)
		"L", "R":
			var s := -1.0 if m == "L" else 1.0
			var go := "move_left" if m == "L" else "move_right"
			await walk(x - s * 24.0)
			Input.action_press(go)
			while (w.global_position.x - x) * s < 34.0:
				await physics_frame
			Input.action_press("jump")
			while (x + s * f.CELL * 2.0 - w.global_position.x) * s > 14.0 and not (w.is_on_floor() and (w.global_position.x - x) * s > 60.0):
				await physics_frame
			let_go()
			await frames(26)
			await walk(x + s * f.CELL * 2.0)
		"u":
			await walk(x)
			for k in 2:
				await press("jump", 24)
				await frames(30)
		"d":
			if f.cell.y < 0:                 # he stands on the step yet
				await down()
			await down()
		"j":
			await press("jump", 4)
			await frames(40)
		"*", "w":
			await press("interact")
			await frames(30)

func follow(f: Node2D, way: String) -> int:
	var loud := 0
	for i in way.length():
		var before: Array = f.houses.lit.duplicate()
		var rung: Dictionary = f._ring.duplicate()
		await move(f, way[i])
		for c in f._ring:
			if f.things[c][0] != "hush" and (not rung.has(c) or f._ring[c] <= rung[c]):
				loud += 1
		if OS.get_environment("SAY") != "":
			print("  ", way[i], " ", f.cell, " ", before, " -> ", f.houses.lit)
	return loud

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book8_%s.json" % only
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	await enter()
	if only in ["", "rules"]:
		await _rules()
	for k in HALLS:
		if only != "" and only != str(k):
			continue
		var f := hall_of(k)
		await put(f.global_position + f.foot(Vector2i(0, 0)) + Vector2(0, -2))
		var way: String = WAYS[k]
		var loud := await follow(f, way.left(-1))
		check(not f.is_solved() and not f._gate.disabled, "street %d: with one window left the gate is shut" % k)
		await move(f, way[-1])
		check(f.is_solved(), "street %d: every window looked through, and it opens" % k)
		check(loud == LOUD[k], "street %d: it took %d noises, as reckoned" % [k, loud])
		for i in 3:
			if at(f).y < -20.0:
				await down()
		await walk(f.global_position.x + 1470.0)
		await talk()
		check(at(f).x > 1440.0, "street %d: and he goes on along the street" % k)
		await enter()
		f = hall_of(k)
		check(f.is_solved() and f._gate.disabled and f._shutters.values().all(func(s): return s.disabled) and f._dreams.values().all(func(s): return not s.disabled), "street %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 8: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _rules() -> void:
	var s = load("res://worlds/books/sleeping_city/sleepers.gd").new([3, 1, 2], {0: [1]})
	s.noise([0])
	check(s.lit == [3, 1, 0], "a house startled awake wakes the one it calls to")
	s.noise([2])
	check(s.lit == [2, 0, 2], "a noise burns one candle of each house it does not reach")
	s.noise([0])
	check(s.lit == [3, 0, 1], "a house already awake calls to nobody")
	s.hush([0])
	check(s.lit == [0, 0, 1], "the lullaby puts to sleep, and is no noise")
	var f := hall_of(1)                             # a street with creaking boards: over one, and onto one
	await put(f.global_position + f.foot(Vector2i(1, 0)) + Vector2(0, -2))
	await move(f, "R")
	check(f.cell == Vector2i(3, 0) and f.houses.lit == [0, 0, 0], "jumped over, the boards say nothing")
	await move(f, "l")
	check(f.houses.awake(1), "trodden on, they wake their house")
	var lit: Array = f.houses.lit.duplicate()
	await frames(240)
	check(f.houses.lit == lit, "standing still, nothing changes however long he waits")
	await walk(f.global_position.x - 60.0)
	await frames(6)
	check(f.houses.lit == [0, 0, 0], "left alone, the street sleeps again")
	var all := 0
	var right := 0
	for k in HALLS:                                  # a dream carries him only while its house sleeps, a shutter bars him only then
		var h := hall_of(k)
		for d in h._dreams:
			var house: int = h.boards[d.y].unicode_at(d.x) - 97
			await put(h.global_position + h.foot(d) + Vector2(0, -4))
			all += 1
			right += 1 if h.cell == d else 0
			h.noise([house], Vector2i(-9, -9))
			await frames(30)
			all += 1
			right += 1 if h.cell != d and at(h).y > h.foot(d).y + 50.0 else 0
			h.houses.rest()
			h._stand()
			h._ring.clear()
			break
		for c in h.things:
			if h.things[c][0] == "window":
				h.noise(h.things[c][1], Vector2i(-9, -9))
				await frames(3)
				all += 1
				right += 1 if not h._steps[c].enabled else 0
				h._ring.clear()
				h.houses.rest()
				h._stand()
	check(all > 15 and all == right, "dreams bear and let go, and windows of a waking house are closed (%d of %d)" % [right, all])
	f = hall_of(0)
	await put(f.global_position + f.foot(Vector2i(0, 0)) + Vector2(0, -2))
	await walk(f.global_position.x + 1470.0)
	check(at(f).x < f.gate_x, "no way past the gate along the ground")

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside(), "the door before the street of windows leads under the bell")
	var gx: float = a.global_position.x
	await walk(gx + 1040.0)
	check(at(a).x < 1050.0 and not a.is_solved(), "along the ground there is no way out of it")
	await _up_to_deck(a)
	Input.action_press("move_right")                 # headlong, without listening
	await frames(150)
	let_go()
	check(at(a).y > a.DECK + 40.0 and not a.is_solved(), "run without listening, it wakes and lets him fall")
	await frames(150)
	await _up_to_deck(a)
	for i in 3000:                                    # walks only while the bell will last a moment more
		if a.is_solved():
			break
		var x: float = at(a).x
		var safe: bool = a.sounds(a.clock) and a.sounds(a.clock + 0.22)
		var edge: bool = a.RUNS.any(func(r): return x > r.y - 26 and x < r.y + 2) and x < 1000.0
		if edge and w.is_on_floor():
			var far: bool = a.sounds(a.clock) and a.sounds(a.clock + 0.75)
			if far:
				Input.action_press("move_right")
				Input.action_press("jump")
				await frames(8)
				while not w.is_on_floor():
					await physics_frame
				Input.action_release("jump")
			else:
				Input.action_release("move_right")
		elif safe or x < 230.0:
			Input.action_press("move_right", 1.0)
		else:
			Input.action_release("move_right")
		if OS.get_environment("SAY") != "" and i % 12 == 0:
			print(at(a), " v ", w.velocity, " t ", a.clock, " bell ", a.sounds(a.clock), " asleep ", a.asleep)
		await physics_frame
	let_go()
	check(a.is_solved(), "walked while the bell sounds, it carries him over")
	await frames(10)
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not hall_of(5).is_solved(), "and its door comes out past the street of windows")
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [["CandlesPage", 2], ["LastPage", 6]]:
		var f := hall_of(k[1])
		f.solve()
		f.settle()
		f._stand()
		var pg: Node2D = W.get_node(k[0])
		check(f.boards[2][int((pg.position.x - f.position.x - f.LEFT) / f.CELL)] != ".", "%s: there is a board under it" % k[0])
		await put(Vector2(pg.global_position.x, f.global_position.y - f.ROW * 2 - 2))
		await press("jump", 24)
		await frames(40)
	check(d.is_open(), "both pages found over the highest boards, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the eight bells")
	for i in 8:
		await _ring_bell(r, i)
	await frames(130)
	check(not r.is_solved() and r.rung.is_empty(), "rung one after another as they stand, the city goes back to sleep")
	for i in [2, 6, 0, 4, 1, 7, 3, 5]:
		await _ring_bell(r, i)
	check(r.is_solved(), "rung in an order that fits, the whole city is awake at once")
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

func _ring_bell(r: Node2D, i: int) -> void:
	await walk(r.global_position.x + r.SPOTS + i * r.GAP)
	await press("interact")

func _up_to_deck(a: Node2D) -> void:
	await walk(a.global_position.x + 212.0)
	for k in 2:
		await press("jump", 24)
		await frames(30)

func _ending() -> void:
	var p: Node2D = W.get_node("CityGate")
	await put(p.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	check(W.talking(), "the proof is read")
	await talk()
	check(PM.book(B).completed and not W.talking() and not p.enabled, "and that ends the book")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")
