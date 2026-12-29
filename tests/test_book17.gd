extends SceneTree
## Book 17, the white page: each room walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<hall> walks one, ONLY=rules none.

const B := &"wing6_book2"
const SHOPS := 8
## l r: to the next cell. L R: a hop up to it. u: up by a jump. d: down through the floor. e: a trace touched.
const WAYS := ["rrrrrrrellLRLerrreLRrRelllLLLlLerrrrRRrelere", "rrrrrrrrRLlelllllLerrrrrrrRLleuellllllLuRrRrerrrrRRreelllellLLerrrrRLuLLlLe", "rrrrrrRRRelllllerrrRRerdeuLRellllllllLerrrrrRRRRedrelLLelllllllerrrrrRRele", "rRRRRerrrrrelLllledllleuuerelederrrrrrRRrellldelllllerrrrrelllLererrrellle", "rrRRRRerrrrdeLLlLerrreLlLldelllleRRRRellLeRrRedlLeLRRLlerrrrrrledrrrreLLLledrrrrelllle", "rereeRRerRelLedeldeerrrrrrrReeLLelllLeRuRrellldeRRrelllerrRe", "rrRRRerRelledrerRRellLerRReLRellllLerrrrRellllllelerrelerererrrrReReldeLuReddelle", "rrRRRRelllleddeRLuerrrrrRellLLerrrrRelllLLeddeLLureerrrRrerRelellllderrRRerdrdelLLerrrdelle"]
const FIVE := [2, 1, 1, 2, 2]              # how often each name is touched
const SEVEN := [1, 2, 2, 2, 2, 2, 1]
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
	W = load("res://worlds/books/white_page/white_page.tscn").instantiate()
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
	var c := floori((at(f).x - f.LEFT) / f.CELL)
	var x: float = f.global_position.x + f.LEFT + (c + 0.5) * f.CELL
	match m:
		"l", "r":
			await walk(x + f.CELL * (-1.0 if m == "l" else 1.0))
			await frames(34)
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
			await press("jump", 40)
			await frames(44)
		"d": await down()
		"e":
			await walk(x)
			await press("interact")
			await frames(44)

func follow(f: Node2D, way: String) -> void:
	for m in way:
		await move(f, m)
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", at(f).round(), " white ", f.white, " ", f.chosen, " ", f.threads)

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book17_%s.json" % only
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
		await follow(f, way.left(-1))
		check(not f.is_solved() and not f._gate.disabled, "room %d: one thread short, the door is shut" % k)
		await follow(f, way[-1])
		check(f.is_solved() and f.white == 0, "room %d: all tied, it opens and the whiteness is gone" % k)
		check(f.threads.size() == f.traces.size() - f._whole.size() and not _crossed(f), "room %d: as few threads as can be, and none over another" % k)
		var tied: Array = f.threads.duplicate()
		await frames(40)
		for i in 5:
			if at(f).y < -20.0:
				await down()
		await walk(f.global_position.x + 1580.0)
		await talk()
		check(at(f).x > 1500.0, "room %d: and he goes on" % k)
		await enter()
		f = shop_of(k)
		check(f.is_solved() and f._gate.disabled and f.threads == tied and f._planks.size() > 0, "room %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 17: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

## the sums done here again, by themselves
func _crossed(f: Node2D) -> bool:
	for a in f.threads:
		for b in f.threads:
			if a.x in [b.x, b.y] or a.y in [b.x, b.y]:
				continue
			if Geometry2D.segment_intersects_segment(Vector2(f.traces[a.x]), Vector2(f.traces[a.y]), Vector2(f.traces[b.x]), Vector2(f.traces[b.y])) != null:
				return true
	return false

func _pieces(f: Node2D, w: int) -> int:
	return f.of_world.count(w) - f.threads.filter(func(t): return f.of_world[t.x] == w).size()

func _rules() -> void:
	var f := shop_of(0)
	await put(f.global_position + Vector2(30, -2))
	await walk(f.global_position.x + 1580.0)
	check(at(f).x < f.gate_x, "no way past the room along the ground")
	# every room, its traces touched anyhow
	seed(17)
	var bad := 0
	var tried := 0
	for k in SHOPS:
		f = shop_of(k)
		for n in 400:
			var i: int = randi() % f.traces.size()
			var last: bool = f.chosen >= 0 and f.can_tie(f.chosen, i) and f.threads.size() == f.traces.size() - f._whole.size() - 1
			if last:
				continue
			var before := [f.chosen, f.white, f.threads.size()]
			f.touch(i)
			tried += 1
			var more: int = f.threads.size() - before[2]
			if more == 1:                                   # tied: held, or driven back by two
				bad += 1 if f.white != (maxi(0, before[1] - 2) if _pieces(f, f.of_world[i]) == 1 else before[1]) else 0
				bad += 1 if f.of_world[before[0]] != f.of_world[i] else 0
			elif more == 0 and before[0] != i:              # touched only: it comes on
				bad += 1 if f.white != before[1] + 1 else 0
			for w_ in f._whole.size():
				bad += 1 if _pieces(f, w_) < 1 else 0
			bad += 1 if _crossed(f) or f.is_solved() else 0
			if n % 40 == 39:
				await frames(2)
				for l in f._floors:
					bad += 1 if l.shape.disabled != (l.column < f.white) else 0
				f.again()
		await put(f.global_position + f._again.position + Vector2(0, -2))
		await press("interact")
		check(f.threads.is_empty() and f.white == 0 and f.chosen == -1 and f._planks.is_empty() and not f.is_solved(), "room %d: begun again, all is as it was" % k)
	check(bad == 0, "no thread over another nor between two worlds, and the whiteness comes on as told (%d touches, %d wrong)" % [tried, bad])
	# it does not come on with time, and when it has him only the room begins again
	f = shop_of(0)
	await put(f.global_position + Vector2(f.LEFT + 550.0, -2))
	f.touch(0)
	await frames(300)
	check(f.white == 1 and f.chosen == 0, "standing still, it does not come on")
	for i in 6:
		f.touch(1 if f.chosen != 1 and f.of_world[1] != f.of_world[f.chosen] else f.of_world.find(1 - f.of_world[f.chosen]))
	await frames(200)
	check(f.white == 0 and at(f).x < f.LEFT and f.position.y - w.global_position.y < 40.0, "it has him: the room is white again and he stands before it")
	f.touch(0)
	await walk(f.global_position.x - 80.0)
	await frames(4)
	check(f.white == 0 and f.chosen == -1, "gone from the room, it begins anew")

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and not W.get_node("AsideOut").is_open(), "the door before the fifth room leads to the names, and its far door is shut")
	await _names(a, FIVE)
	await frames(10)
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not shop_of(4).is_solved(), "and its door comes out past the fifth room")
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [1, 5]:
		var f := shop_of(k)
		f.solve()
		f._stand()
		f._page()
		await put(f.global_position + f.foot(Vector2i(f.page_column, 0)) + Vector2(0, -2))
		for i in 8:
			await press("jump", 24)
			await frames(40)
		check(at(f).y < -360.0, "room %d: once it is joined he climbs to its page" % k)
	check(d.is_open(), "both pages found over the top, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the seven names")
	await _names(r, SEVEN)
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

func _names(a: Node2D, times: Array) -> void:
	await _touch(a, 0)
	await walk(a.global_position.x + 230.0)
	await press("interact")
	check(a.states.all(func(s): return s == 0), "begun again, all are white")
	for i in times.size():
		check(not a.is_solved(), "before name %d they are not all there" % i)
		for n in times[i]:
			await _touch(a, i)
	check(a.is_solved(), "each touched as often as it asks, all are plain at once")

func _touch(a: Node2D, i: int) -> void:
	await walk(a.global_position.x + a.name_x(i))
	await press("interact")
	await frames(6)

func _ending() -> void:
	var p: Node2D = W.get_node("LastSheet")
	await put(p.global_position + Vector2(100, -2))
	await walk(p.global_position.x + p.PAGE)
	await press("interact")
	await frames(20)
	check(W.talking() and PM.book(B).completed, "the page is read, and that ends the book")
	await talk()
	check(not W.talking() and not w.frozen, "and he may go")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")
