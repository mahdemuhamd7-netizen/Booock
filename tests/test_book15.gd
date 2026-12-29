extends SceneTree
## Book 15, the seven doors: each room walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<hall> walks one, ONLY=rules none.

const B := &"wing5_book3"
const SHOPS := 7
## l r: to the next cell. L R: a hop up to it. u: up by a jump. d: down through the floor. e: through a door.
const WAYS := ["rrrrrrrrrRLReLLlllLLlLlerrrrrrRLLuRrrRreer", "rrrrrrrrrrRuelllllLLLllerrrrrrrrrRuelllllLLLlderrrrrrrRReel", "rrrrrrrRLuRrdelllllLlerrrrrRRuuRrdeelllLLuuRrRrrdellllllllllLRrerrrrrRRueer", "RLRLerrrrrrrrrrReelllllllllLLerrrrrrrrrrReelllllllLerrrrrrrReed", "rrrrrrrrrrRLellllllllLLRLRrrrrrrddellllllLReerrrrrrrrrRLellllllllLLRLRrrrrrrddellLeerrrrrrRLellllllllLLRLRrrrrrrddellllllLee", "rrrrrrRuLRrrRrellllllLRuLLllderrrrrrrrRuelllllLLLLRrrrelllLLuerrrrrrrRRRrellllllLRuLLllderrrrrrrrRuelllllLLLLRrrrelellLLRuerrrrrrrrRuelllllLLLLRrrreeld", "rrrrrrrrrRelllllllllLerrRuerRRLuRrrdellLRRelllLLerrrrrrrRelllllllllLerrRuerRRLuRrrdellLRRedellllllLerrRuerRRLuRrrdellLRRee"]
const DOORS := [4, 6, 8, 9, 12, 14, 17]            # how many doors gone through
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
	W = load("res://worlds/books/seven_doors/seven_doors.tscn").instantiate()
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
			await press("jump", 24)
			await frames(40)
		"d": await down()
		"e":
			await walk(x)
			await press("interact")
			await frames(44)

func follow(f: Node2D, way: String) -> int:
	var doors := 0
	for m in way:
		var before: int = f.now
		await move(f, m)
		doors += 1 if f.now != before else 0
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", at(f).round(), " ", before, " -> ", f.now)
	return doors

## sets every thing as it should be, by hand; the last colour is left to be set, if short
func arrange(f: Node2D, short := false) -> void:
	for i in f.truth.size():
		for colour in 2:
			await walk(f.global_position.x + f.place(i) + f.CELL * colour)
			for n in 4:
				if f.set_[i][colour] == f.truth[i][colour]:
					break
				await press("interact")
		if short and i == f.truth.size() - 1:
			await press("interact")

func try_lock(f: Node2D) -> void:
	await walk(f.global_position.x + f._lock.position.x)
	await press("interact")
	await frames(10)

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book15_%s.json" % only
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
		var doors := await follow(f, way)
		check(f.now == 0 and f.seen.size() == f.doors.size(), "room %d: every telling can be come to, and he is back (%d of %d)" % [k, f.seen.size(), f.doors.size()])
		check(doors == DOORS[k], "room %d: through %d doors, as reckoned" % [k, doors])
		await arrange(f, true)
		await try_lock(f)
		check(not f.is_solved() and f.barred and not f._gate.disabled and not f._lock.enabled, "room %d: one colour wrong, and the lock is barred" % k)
		var kept: Array = f.set_.duplicate()
		await press("interact")
		check(not f.is_solved() and f.set_ == kept, "room %d: what he has set stays" % k)
		f.enter(1)
		f.enter(1)
		await frames(3)
		check(f._lock.enabled and f.now == 0, "room %d: a door gone through frees the lock" % k)
		await arrange(f)
		await try_lock(f)
		check(f.is_solved(), "room %d: set as it was, it opens" % k)
		await frames(40)
		for i in 5:
			if at(f).y < -20.0:
				await down()
		await walk(f.global_position.x + 1540.0)
		await talk()
		check(at(f).x > 1500.0, "room %d: and he goes on" % k)
		await enter()
		f = shop_of(k)
		check(f.is_solved() and f._gate.disabled, "room %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 15: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

## how each door bends the truth, reckoned here again from its own rule
func honest(d: int, truth: Array, told: Array) -> bool:
	var n := truth.size()
	var apart := func(i: int) -> bool: return int(told[i][0]) != truth[i].x and "abc".find(told[i][1]) != truth[i].y
	var same := func(i: int) -> bool: return int(told[i][0]) == truth[i].x and "abc".find(told[i][1]) == truth[i].y
	match d:
		0: return range(n).filter(same).size() == 1 and range(n).filter(apart).size() == n - 1
		1: return range(4).any(func(s): return range(n).all(func(i): return (told[i][0] == "?") == (truth[i].x == s)) and told.any(func(x): return x[0] == "?"))
		2: return range(1, n).any(func(k): return range(n).all(func(i): return (told[i][0] == "T") == (truth[(i + k) % n].x < 2)))
		3: return range(n).all(func(i): return (told[i][1] == "a") == (truth[n - 1 - i].y == 0))
		4: return range(n - 1).all(func(i): return (told[i][0] == "=") == (truth[i].y == truth[i + 1].y))
		5: return range(n).all(apart)
	var kinds := {}
	for x: Vector2i in truth:
		kinds["%d%s" % [x.x, "abc"[x.y]]] = true
	var shown := told.filter(func(x): return x != "--")
	return shown.size() == kinds.size() and shown.all(func(x): return kinds.has(x))

func _rules() -> void:
	var f := shop_of(0)
	await put(f.global_position + Vector2(100, -2))
	await walk(f.global_position.x + 1540.0)
	check(at(f).x < f.gate_x, "no way past the room along the ground")
	var good := 0
	var all := 0
	var boards := 0
	var wrong := 0
	for k in SHOPS:
		f = shop_of(k)
		await put(f.global_position + Vector2(300, -2))
		check(f.doors.size() == [2, 3, 4, 4, 5, 6, 7][k] and f.cells.size() == f.doors.size() and f.boards.size() == f.doors.size() + 1, "room %d has its doors" % k)
		for i in f.doors.size():
			all += 1
			good += 1 if honest(f.doors[i], f.truth, Array(f.tellings[f.doors[i]])) else 0
			f.enter(i + 1)
			await frames(2)
			check(not f._lock.enabled and not f._things[0].enabled, "room %d: inside a telling nothing is set and no lock tried" % k)
			for c: Vector2i in f._floors:
				boards += 1
				wrong += 1 if f._floors[c].disabled == f.boards[i + 1].has(c) else 0
			f.enter(i + 1)
		f.turn()
		check(not f.is_solved(), "room %d: untouched, it does not open" % k)
	check(good == all and all == 31, "each telling bends the truth only as its door does (%d of %d)" % [good, all])
	check(wrong == 0 and boards > 0, "in each telling only its own boards are (%d looked at)" % boards)
	f = shop_of(6)
	await put(f.global_position + Vector2(400, -2))
	f.enter(3)
	await walk(f.global_position.x - 120.0)
	await frames(4)
	check(f.now == 0, "nobody leaves the room still inside a telling")
	await put(f.global_position + Vector2(f._book.position.x, -2))
	await press("interact")
	check(f.reading, "the ledger opens")
	await walk(f.global_position.x + f._book.position.x - 90.0)
	check(not f.reading, "and closes as he leaves it")

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and not W.get_node("AsideOut").is_open(), "the door before the sixth room leads to the keys, and its far door is shut")
	await _keys(a, "104103241034101")
	check(a.is_solved(), "turned in their order, all are open")
	await frames(10)
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not shop_of(5).is_solved(), "and its door comes out past the sixth room")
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
		check(at(f).y < -410.0, "room %d: once it is still he climbs to its page" % k)
	check(d.is_open(), "both pages found over the top, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the longer row")
	await _keys(r, "2130215302164530216530213212")
	check(r.is_solved(), "all are open there too")
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

## a few keys astray, set back, and then the way
func _keys(a: Node2D, way: String) -> void:
	for m in "210":
		await _key(a, m)
	await walk(a.global_position.x + 230.0)
	await press("interact")
	check(true not in a.open and not a.is_solved(), "it is set back as it was")
	var bad := 0
	for i in a.needs.size():
		var was: Array = a.open.duplicate()
		if a.needs[i] >= 0:
			a.turn(i)
			bad += 1 if a.open != was else 0
	check(bad == 0, "no key turns while the lock it hangs behind is shut")
	a.again()
	for m in way:
		await _key(a, m)

func _key(a: Node2D, m: String) -> void:
	await walk(a.global_position.x + a.lock_x(int(m)))
	await press("interact")
	await frames(6)

func _ending() -> void:
	var p: Node2D = W.get_node("SeventhDoor")
	await put(p.global_position + Vector2(100, -2))
	check(not p._door.enabled and not W.get_node("ShortWay").is_open(), "the last door is shut until the manuscript is read")
	await walk(p.global_position.x + p.DESK)
	await press("interact")
	await frames(10)
	check(W.talking() and p.is_solved(), "the manuscript is read")
	await talk()
	await frames(10)
	check(p._door.enabled and not PM.book(B).completed, "it opens the last door, and the book is not done yet")
	await put(W.get_node("ShortWay").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	check(p.inside(), "and a short way from the entrance leads to it")
	var host := Node.new()
	root.add_child(host)
	root.get_node("SceneManager").set_host(host)
	await walk(p.global_position.x + p.DOOR)
	await press("interact")
	await create_timer(3.0).timeout
	check(host.get_child_count() == 1 and host.get_child(0).name == "SeveredTale", "behind it waits the Severed Tale")
	var arena := host.get_child(0)
	check(root.get_node("WorldManager").current_id() == B and not PM.book(B).completed, "still in the same book")
	arena.tale.calmed.emit()
	await frames(170)
	check(PM.book(B).completed and arena.get_node("UI/DialogueBox").is_open(), "when it is calm, the book is done")
	for i in 40:
		if not arena.get_node("UI/DialogueBox").is_open():
			break
		arena.get_node("UI/DialogueBox").advance()
		await frames(4)
	await frames(30)
	check(not arena.wanderer.frozen, "and he may go")
