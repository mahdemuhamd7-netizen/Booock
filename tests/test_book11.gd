extends SceneTree
## Book 11, the mechanical city: each workshop walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<hall> walks one, ONLY=rules none.

const B := &"wing4_book2"
const SHOPS := 7
## l r: to the next cell. L R: over one. u: up by the step. d: down through the board. j: a hop. *: use. w: read.
const WAYS := ["rRRurRrR*llLLLL**rRrRrRrw", "RRRRR**lLLLL**rRRrw", "rRR*RRR*LLL*LLuRrRRRruLL**LLLuRrRRRruLl*lRR**LLLLLuRrRRRruLLLlLwlw", "ruRrRrRR*lLuLl**LlwrrrRRR*lLLLL**luRrRRRr*d*lLuLl**RRrw", "ru*dRRR*LLLu*rRRR**Lur*L*llLu*lRRRRRwr*LLLLLu*rRRR*Lur*RRw", "rR*RRRuLlLwLl*lR*RwrRRul*R*llLLL**r*RRRuLlLLl*d**rRRRR*LLLL*rRRRur*L*lLLLw", "rRRRRuRwL*dLLLuL*R*L*rrRRRu*dLLLuL*RR*r*rR*llLLuL*R*L*RR*r*dwRr*dLLLuL*rrRRRu*llLLuL*RR*rRw"]
const PULLS := [3, 4, 8, 10, 12, 15, 19]            # how many pulls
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
	W = load("res://worlds/books/mechanical_city/mechanical_city.tscn").instantiate()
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

func shop_of(k: int) -> Node2D:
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
	if f.cell.y < 0 and m in "lrLR":     # a hop that ended on a step: the finder's moves are from the floor under it
		await down()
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
	var pulls := 0
	for m in way:
		var before: Array = f.stand + f.on
		await move(f, m)
		pulls += 1 if f.stand + f.on != before else 0
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", f.cell, " ", before, " -> ", f.stand, f.on, " ", f.read.keys())
	return pulls

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book11_%s.json" % only
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	await enter()
	if only in ["", "rules"]:
		await _rules()
	for k in SHOPS:
		if only != "" and only != str(k):
			continue
		var f := shop_of(k)
		await put(f.global_position + f.foot(Vector2i(0, 0)) + Vector2(0, -2))
		var way: String = WAYS[k]
		var pulls := await follow(f, way.left(-1))
		check(not f.is_solved() and not f._gate.disabled, "workshop %d: with one note left the way is shut" % k)
		await move(f, way[-1])
		check(f.is_solved(), "workshop %d: every note read, and it opens" % k)
		check(pulls == PULLS[k], "workshop %d: it took %d pulls, as reckoned" % [k, pulls])
		await frames(40)
		for i in 3:
			if at(f).y < -20.0:
				await down()
		await walk(f.global_position.x + 1470.0)
		await talk()
		check(at(f).x > 1440.0, "workshop %d: and he goes on" % k)
		await enter()
		f = shop_of(k)
		check(f.is_solved() and f._gate.disabled and f._bars.values().all(func(b): return b.all(func(q): return q.disabled)), "workshop %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 11: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _rules() -> void:
	var f := shop_of(1)
	await put(f.global_position + f.foot(Vector2i(0, 0)) + Vector2(0, -2))
	await walk(f.global_position.x + 1470.0)
	check(at(f).x < f.gate_x, "no way past the workshop along the ground")
	var carried := 0
	var right := 0
	var jammed := 0
	for k in SHOPS:
		f = shop_of(k)
		for m in f.kind.size():
			f.on.fill(false)                        # one machine at a time, up to its end and past it
			f.on[m] = true
			f.stand[m] = 0
			if f._lifts.has(m):
				f._lifts[m].position.y = 0.0
				f._y[m] = 0.0
				await put(f.global_position + f.foot(Vector2i(f.col[m], 0)) + Vector2(0, -2))
			f._bar_them()
			for i in 3:
				f.pull(f.way[m])
				await frames(80 if f.ring[m] and i == 2 else 50)
				var row: int = (i + 1) % 3 if f.ring[m] else mini(i + 1, 2)
				right += 1 if f.stand[m] == row else 0
				jammed += 1 if f._stuck.has(m) else 0
				if f._lifts.has(m):
					carried += 1 if f.cell == Vector2i(f.col[m], row) and not w.frozen else 0
				else:
					right += 0 if f._bars[m][row].disabled else 1
	check(right > 40 and jammed == right_machines(), "each goes up a row at a time, and at its end the bar jams; a ring has no end")
	check(carried == lifts() * 3, "and a lift carries him (%d)" % carried)
	f = shop_of(3)
	f.on.fill(true)
	f.stand.assign([1, 1, 2])
	f.pull(f.way[2])
	check(Array(f.stand) == [1, 1, 2], "one at its end holds back all the others")
	f.clutch(2)
	f.pull(f.way[2])
	check(f.stand[0] != 1 and f.stand[1] != 1 and f.stand[2] == 2, "taken off the bar it stays, and the others go")
	await enter()

func right_machines() -> int:
	return range(SHOPS).reduce(func(a, k): return a + shop_of(k).ring.count(false), 0)

func lifts() -> int:
	return range(SHOPS).reduce(func(a, k): return a + shop_of(k)._lifts.size(), 0)

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and not W.get_node("AsideOut").is_open(), "the door before the sixth workshop leads to the drum, and its far door is shut")
	await _order(a)
	check(a.is_solved(), "the plates in order, it is settled")
	await frames(10)
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not shop_of(5).is_solved(), "and its door comes out past the sixth hall")
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [2, 6]:
		var f := shop_of(k)
		f.solve()
		f.settle()
		f._bar_them()
		check(f.boards[2][f.page_column] == "#", "workshop %d: there is a walk under its hidden page" % k)
		await put(f.global_position + f.foot(Vector2i(f.page_column, 2)) + Vector2(0, -2))
		await press("jump", 24)
		await frames(40)
	check(d.is_open(), "both pages found over the highest boards, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the lifted pen")
	await _order(r)
	check(r.is_solved(), "the pen lifted where it must be, it is settled")
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

## the plates changed by hand until they lie as they should, then the drum turned
func _order(a: Node2D) -> void:
	await walk(a.global_position.x + 220.0)
	await press("interact")
	await frames(60 * a.times * a.order.length() / 7 + 30)
	check(not a.is_solved() and a.lines.size() > 0, "as they lie at first they draw something else")
	for i in a.order.length():
		if a.order[i] == a.answer[i]:
			continue
		var j: int = range(i + 1, a.order.length()).filter(func(k): return a.order[k] == a.answer[i])[0]
		for k in [i, j]:
			await walk(a.global_position.x + a.slot(k))
			await press("interact")
			await frames(4)
	check(a.order == a.answer, "the plates change places")
	await walk(a.global_position.x + 220.0)
	await press("interact")
	await frames(60 * a.times * a.order.length() / 7 + 30)

func _ending() -> void:
	var p: Node2D = W.get_node("DeepestWorkshop")
	await put(p.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	check(W.talking(), "the proof is found")
	await talk()
	check(PM.book(B).completed and not W.talking() and not p.enabled, "and that ends the book")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")
