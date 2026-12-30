extends SceneTree
## Book 13, the last garden: each bed walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<hall> walks one, ONLY=rules none.

const B := &"wing5_book1"
const SHOPS := 7
## l r: to the next cell. L R: a hop up to it. u: up by a jump. d: down through the floor. w: a bud.
const WAYS := ["rrrrrrrrrrrllLRlw", "rrrlrrrlrrrrrrrllLRlw", "rrrrlllrrrrRRLuLlRlllRrlwllrLw", "rrrrrrrLuRrrrRlLlrrRlLLrrRlwllrLw", "rrrlllrrrlrrrRRLuLlRrrwllllRlw", "rrrlrrrlllrrrlllRRRrwllllRLlwLRRw", "rrrlllrrrlllrrrllLRRuRlwrrrrrRwlrrrrLLlrLw"]
const TURNS := [2, 4, 6, 7, 7, 8, 10]            # how many turns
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
	W = load("res://worlds/books/last_garden/last_garden.tscn").instantiate()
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
	var c: int = f.cell
	var x: float = f.global_position.x + f.LEFT + (c + 0.5) * f.CELL
	match m:
		"l", "r":
			await walk(x + f.CELL * (-1.0 if m == "l" else 1.0))
			await frames(30)
		"L", "R":
			var s := -1.0 if m == "L" else 1.0
			await walk(x + s * 20.0)
			Input.action_press("jump")
			Input.action_press("move_left" if m == "L" else "move_right")
			while (x + s * f.CELL - w.global_position.x) * s > 14.0:
				await physics_frame
			let_go()
			await frames(36)
			await walk(x + s * f.CELL)
		"u":
			await walk(x)
			await press("jump", 24)
			await frames(40)
		"d": await down()
		"w":
			await press("interact")
			await frames(10)

func follow(f: Node2D, way: String) -> int:
	var turns := 0
	for m in way:
		var look: int = f.look
		var gone: int = f.gone
		var before: Array = f.tall.duplicate()
		await move(f, m)
		turns += 1 if f.look != look and gone == f.FAR else 0
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", f.cell, " ", at(f).round(), " ", before, " -> ", f.tall, " ", f.gone, " ", f.open.keys())
	return turns

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book13_%s.json" % only
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	await enter()
	if only in ["", "rules"]:
		await _rules()
	for k in SHOPS:
		if only != "" and only != str(k):
			continue
		var f := shop_of(k)
		await put(f.global_position + Vector2(100, -2))
		await walk(f.global_position.x + f.LEFT + 50.0)
		await frames(40)
		var way: String = WAYS[k]
		var turns := await follow(f, way.left(-1))
		check(not f.is_solved() and not f._gate.disabled, "bed %d: with one bud left the way is shut" % k)
		await move(f, way[-1])
		check(f.is_solved(), "bed %d: every bud opened, and it opens" % k)
		check(turns == TURNS[k], "bed %d: it took %d turns, as reckoned" % [k, turns])
		await frames(40)
		for i in 5:
			if at(f).y < -20.0:
				await down()
		await walk(f.global_position.x + 1470.0)
		await talk()
		check(at(f).x > 1440.0, "bed %d: and he goes on" % k)
		await enter()
		f = shop_of(k)
		check(f.is_solved() and f._gate.disabled, "bed %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 13: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _rules() -> void:
	var f := shop_of(0)
	await put(f.global_position + Vector2(100, -2))
	await walk(f.global_position.x + 1470.0)
	check(at(f).x < f.gate_x, "no way past the bed along the ground")
	var used := [0]
	await walk(f.global_position.x + 300.0)
	for up: float in [f.ROW, 120.0]:         # the rows of this book, and of those before it
		var s: Node2D = f.spot(Vector2(300, -up), "", func(): used[0] += 1)
		s.reach_up = 50.0
		Input.action_press("jump")
		for i in 40:
			await press("interact", 1)
		Input.action_release("jump")
		await frames(20)
		s.free()
	check(used[0] == 0, "what is a storey up is not reached by a jump from under it (%d)" % used[0])
	await enter()
	var good := 0
	var stays := 0
	for k in SHOPS:                          # turned about at the middle, after three steps and after two
		f = shop_of(k)
		await put(f.global_position + Vector2(f.LEFT + 50.0, -2))
		var x: float = f.global_position.x + f.LEFT + 50.0
		var was: Array = f.tall.duplicate()
		await walk(x + 400.0)
		await walk(x + 300.0)
		var want: Array = range(f.plants.size()).map(func(i): return posmod(was[i] + signi(f.plants[i][3]), f.plants[i][2] + 1) if (f.plants[i][0] < 3 if f.plants[i][3] == f.GILT else f.plants[i][0] > 3) else was[i])
		good += 1 if Array(f.tall) == want else 0
		was = f.tall.duplicate()
		await walk(x + 400.0)
		await walk(x + 500.0)
		await walk(x + 400.0)
		stays += 1 if Array(f.tall) == was else 0
	check(good == SHOPS, "three steps and a turn, what is behind him takes its step, and what is gold and before him (%d)" % good)
	check(stays == SHOPS, "a turn made sooner changes nothing (%d)" % stays)
	f = shop_of(0)
	var i := 0
	f.cell = f.plants[0][0]
	var h: int = f.tall[0]
	f.turn()
	check(f.tall[0] == h, "the plant he stands by stays")
	f.cell = f.plants[0][0] + 1
	f.look = 1
	while f.tall[0] != f.plants[0][2] and i < 9:
		f.turn()
		i += 1
	f.turn()
	check(f.tall[0] == 0 and is_equal_approx(f._crowns[0].position.y, f.foot(Vector2i(0, f.plants[0][1])).y + 6.0), "from its top it goes back to the soil, and its crown with it")

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and not W.get_node("AsideOut").is_open(), "the door before the sixth bed leads to the garland, and its far door is shut")
	await _seasons(a, "0210121")
	check(a.is_solved(), "the seasons in their order, it comes out as drawn")
	await frames(10)
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not shop_of(5).is_solved(), "and its door comes out past the sixth bed")
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [2, 6]:
		var f := shop_of(k)
		f.solve()
		f._stand()
		await put(f.global_position + f.foot(Vector2i(f.page_column, 0)) + Vector2(0, -2))
		for i in 8:
			await press("jump", 24)
			await frames(40)
		check(at(f).y < -410.0, "bed %d: once it is still he climbs to its page" % k)
	check(d.is_open(), "both pages found over the top, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the long garland")
	await _seasons(r, "1010310312")
	check(r.is_solved(), "it comes out as drawn too")
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

## one season out of order, all set back, and then the way
func _seasons(a: Node2D, way: String) -> void:
	for m in ["1", "2", "1"]:
		await _season(a, int(m))
	check(not a.is_solved(), "out of their order they do not make it")
	await walk(a.global_position.x + 230.0)
	await press("interact")
	check(a.row == a.start, "and it is set back as it was")
	for i in 40:
		a.season(1)
		a.season(2)
	check(a.row.length() <= a.most, "it never outgrows its string")
	a.again()
	for m in way:
		await _season(a, int(m))

func _season(a: Node2D, i: int) -> void:
	await walk(a.global_position.x + a.lever(i))
	await press("interact")
	await frames(6)

func _ending() -> void:
	var p: Node2D = W.get_node("WaitingSeat")
	await put(p.global_position + Vector2(100, -2))
	check(not p._page.enabled, "the page is not there yet")
	check(not p.is_solved(), "as the things stand they do not agree with the marks")
	for i in 6:
		if p.order[i] == p.ANSWER[i]:
			continue
		var j: int = p.order.find(p.ANSWER[i])
		for k in [i, j]:
			await walk(p.global_position.x + p.PLACES[k])
			await press("interact")
			await frames(4)
	check(p.is_solved(), "each thing where it left its mark, and the page shows")
	await walk(p.global_position.x + p.SEAT)
	await press("interact")
	await frames(20)
	check(W.talking(), "the page is read")
	await talk()
	check(PM.book(B).completed and not W.talking() and not p._page.enabled, "and that ends the book")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")
