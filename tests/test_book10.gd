extends SceneTree
## Book 10, the glass kingdom: each hall walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<hall> walks one, ONLY=rules none.

const B := &"wing4_book1"
const HALLS := 7
## l r: to the next cell. L R: over one. u: up by the step. d: down through the board. j: a hop. *: use. w: read.
const WAYS := ["rRRRRR*lLLLLuRrRrRrulLlLlL**rRRRdw", "rRRRRR*LuLLLLu*rrRRRR*luLLLlLu*rRrRrRr**lLLw", "r*RRRRRu*llLLLL*RRRRRulLlLLluRRRRr*lLLwlllL*RRRRRu**lLLlLurRRRr*LLLw", "RRRRR*lLLLLu*rRRRrwdr*lLLLLu*RRRRrur*LLlLlL*RRRRR**LLLLL*Rw", "r*rRRRRur*llLLLL*rRRRRur**LLlLLlu*RrRrRr*lLLLL*rrwLd*rRRRRur*llLw", "RR*RuRRru*LLLlLl*rRRuL*RrRRuL*dwRu*LLLLLd*rR*RuL*RRRru*lwlLLlLld*rRRuL*RRRruL*LLw", "rR*rRRR*lLLLLu**rRrRrRr**lulLLLL*d*RrRRR*lwLLLLu**RRRrRulL*lLLl*rwld**rRrRrRulL**RRw"]
const TURNS := [3, 6, 8, 9, 10, 13, 17]            # how many turns of a crank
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
	W = load("res://worlds/books/glass_kingdom/glass_kingdom.tscn").instantiate()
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
			await frames(45)

func follow(f: Node2D, way: String) -> int:
	var turns := 0
	for m in way:
		var before: Array = f.stop.duplicate()
		await move(f, m)
		turns += 1 if f.stop != before else 0
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", f.cell, " ", before, " -> ", f.stop, " ", f.read.keys())
	return turns

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book10_%s.json" % only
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
		var turns := await follow(f, way.left(-1))
		check(not f.is_solved() and not f._gate.disabled, "hall %d: with one record left the way is shut" % k)
		await move(f, way[-1])
		check(f.is_solved(), "hall %d: every record read, and it opens" % k)
		check(turns == TURNS[k], "hall %d: it took %d turns, as reckoned" % [k, turns])
		await frames(40)
		for i in 3:
			if at(f).y < -20.0:
				await down()
		await walk(f.global_position.x + 1470.0)
		await talk()
		check(at(f).x > 1440.0, "hall %d: and he goes on" % k)
		await enter()
		f = hall_of(k)
		check(f.is_solved() and f._gate.disabled and f._bars.values().all(func(b): return b.disabled) and f._shapes.values().all(func(b): return not b.disabled), "hall %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 10: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _rules() -> void:
	var f := hall_of(1)
	await put(f.global_position + f.foot(Vector2i(0, 0)) + Vector2(0, -2))
	await walk(f.global_position.x + 1470.0)
	check(at(f).x < f.gate_x, "no way past the hall along the ground")
	var all := 0
	var right := 0
	for k in HALLS:
		f = hall_of(k)
		var both := {}                        # each pane tried with its light and without, as the lamps can stand
		for i in 64:
			for q in f.lamps.size():
				f.stop[q] = (i >> (2 * q)) % f.lamps[q][2].size()
			f.shine()
			for c in f._shapes:
				if f.boards[c.y][c.x] == "#" or c.x % 3 != k % 3:
					continue
				var there: bool = f.bears(c)
				if both.has([c, there]):
					continue
				both[[c, there]] = true
				await put(f.global_position + f.foot(c) + Vector2(0, -4))
				await frames(24)
				all += 1
				right += 1 if (f.cell == c) == there else 0
		for c in f._bars:
			await frames(2)
			all += 1
			right += 1 if f._bars[c].disabled != f.bars(c) else 0
		f.stop.fill(0)
		f.shine()
	check(all > 25 and all == right, "glass bears him in its light and lets him fall without it (%d of %d)" % [right, all])
	f = hall_of(4)
	f.lamps = [[1, 12, [0]], [2, 12, [0]]]        # red and green over everything: yellow light
	f.stop.assign([0, 0])
	f.boards = ["############", "a...........", "c...a.......", ]
	f._shapes.clear()
	f._bars.clear()
	f.shine()
	check(f.light[Vector2i(0, 2)] == 3 and f.light[Vector2i(0, 1)] == 3 and f.light[Vector2i(0, 0)] == 1, "red and green meet as yellow, and red glass lets only red through")
	check(f.light[Vector2i(4, 1)] == 1 and f.light[Vector2i(5, 0)] == 3, "beneath a pane only its own colour is left, beside it all of them")
	f.boards = ["############", "o...o.......", "o...a......."]
	f.shine()
	check(not f.bears(Vector2i(0, 2)) and f.light[Vector2i(0, 1)] == 3 and not f.bears(Vector2i(4, 1)), "dark glass fades in any light, and the light goes on through it")
	f.lamps = [[1, 4, [0]], [2, 12, [0]]]
	f.boards = ["############", "o...o.......", "a...a......."]
	f.shine()
	check(not f.bears(Vector2i(0, 1)) and not f.bears(Vector2i(4, 1)), "one colour is enough to fade it")
	f.lamps = [[2, 4, [0]], [2, 4, [0]]]
	f.shine()
	check(f.bears(Vector2i(4, 1)), "and with no light at all it is there")
	await enter()

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and not W.get_node("AsideOut").is_open(), "the door before the sixth hall leads to the rose, and its far door is shut")
	await _turn_to(a)
	check(a.is_solved(), "the discs turned as asked, it is settled")
	await frames(10)
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not hall_of(5).is_solved(), "and its door comes out past the sixth hall")
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [2, 6]:
		var f := hall_of(k)
		f.solve()
		f.settle()
		f.shine()
		check(f.boards[2][f.page_column] != ".", "hall %d: there is glass under its hidden page" % k)
		await put(f.global_position + f.foot(Vector2i(f.page_column, 2)) + Vector2(0, -2))
		await press("jump", 24)
		await frames(40)
	check(d.is_open(), "both pages found over the highest boards, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the crown's shadow")
	await _turn_to(r)
	check(r.is_solved(), "turned until its shadow is the one shown, it is settled")
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

## the fewest pulls that turn the discs as asked, tried out and then made by hand
func _turn_to(a: Node2D) -> void:
	var n: int = a.sectors
	var best := [99]
	for x in n:
		for y in n:
			for z in n:
				var fits := range(3).all(func(k): return posmod(x * a.levers[0][k] + y * a.levers[1][k] + z * a.levers[2][k], n) == a.asked[k])
				if fits and x + y + z < best[0]:
					best = [x + y + z, x, y, z]
	print("  ", best)
	for i in 3:
		await walk(a.global_position.x + a._spots[i].position.x)
		for k in best[i + 1]:
			await press("interact")
			await frames(24)

func _ending() -> void:
	var p: Node2D = W.get_node("QueensPalace")
	await put(p.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	check(W.talking(), "the records are read")
	await talk()
	check(PM.book(B).completed and not W.talking() and not p.enabled, "and that ends the book")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")
