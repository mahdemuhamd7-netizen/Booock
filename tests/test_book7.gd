extends SceneTree
## Book 7, the field of names: each hall played with the real controls, its record read by the game's own rule,
## and what must not work. ONLY=<hall> plays one hall, ONLY=rules none.

const B := &"wing3_book1"
const HALLS := 7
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
	W = load("res://worlds/books/lost_names/lost_names.tscn").instantiate()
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

## the rooms off the way

func at(f: Node2D) -> Vector2:
	return w.global_position - f.global_position

## to a place in the hall, on the ground or on the row above it
func go(f: Node2D, to: Vector2) -> bool:
	var left: float = f.first - 84.0
	if to.y < -20.0 and at(f).y > -20.0:             # up by the step at the row's left end
		await walk(f.global_position.x + left + 8.0)
		for k in 2:
			await press("jump", 24)
			await frames(30)
		await walk(f.global_position.x + left + 30.0)
	elif to.y > -20.0 and at(f).y < -20.0:           # down through the board
		Input.action_press("move_down")
		await frames(3)
		await press("jump")
		Input.action_release("move_down")
		await frames(40)
	await walk(f.global_position.x + to.x)
	await frames(6)
	return absf(at(f).x - to.x) < 14.0 and absf(at(f).y - to.y) < 8.0

func set_name_at(f: Node2D, n: int, niche: int) -> bool:
	if not await go(f, f.slots[f.at_slot.find(n)].position):
		return false
	await press("interact")
	if f.hand != n or not await go(f, f.niche_at(niche)):
		return false
	await press("interact")
	return f.at_slot[niche] == n or f.is_solved()

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book7_%s.json" % only
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	await enter()
	if only in ["", "rules"]:
		await _rules()
	for k in HALLS:
		if only != "" and only != str(k):
			continue
		var f := hall_of(k)
		await put(f.global_position + Vector2(20, -2))
		var ok := true
		# all of them set, the last two the wrong way round
		var want: Array = range(f.answer.size()).filter(func(i): return f.answer[i] >= 0)
		var last: Array = want.slice(-2)
		for i: int in want:
			var n: int = f.answer[i] if not i in last else f.answer[last[1] if i == last[0] else last[0]]
			if ok and not await set_name_at(f, n, i):
				ok = false
				print("  stopped with ", n, " for ", i, " at ", at(f), " hand ", f.hand, " slots ", f.at_slot)
		check(ok and not f.is_solved() and not f._gate.disabled, "hall %d: two names the wrong way round, and the gate stays shut" % k)
		await go(f, f.niche_at(last[0]))
		await press("interact")
		await go(f, f.niche_at(last[1]))
		await press("interact")
		await go(f, f.niche_at(last[0]))
		await press("interact")
		await frames(4)
		check(f.is_solved(), "hall %d: every name with its owner, and it opens" % k)
		await go(f, Vector2(f.gate_x - 60.0, 0))
		await walk(f.global_position.x + 1690.0)
		await talk()
		check(at(f).x > 1650.0, "hall %d: and he goes on" % k)
		await enter()
		f = hall_of(k)
		check(f.is_solved() and f.slots.all(func(s): return not s.enabled) and f.is_right(), "hall %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 7: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _each(of: Array) -> Array:
	if of.size() < 2:
		return [of]
	var out := []
	for i in of.size():
		var rest := of.duplicate()
		var x = rest.pop_at(i)
		for r in _each(rest):
			out.append([x] + r)
	return out

func _rules() -> void:
	for k in HALLS + 1:
		var f := hall_of(k) if k < HALLS else W.get_node("SecretRoom") as Node2D
		var says: Array = f.records.map(func(r): return r.map(func(l): return f.holds(l, f.answer)))
		if says.size() == 1:
			check(not false in says[0], "hall %d: its record is true of the answer, by the game's own reading" % k)
		else:
			check((not false in says[0] and not true in says[1]) or (not true in says[0] and not false in says[1]), "hall %d: one record true in every line, the other false in every line" % k)
	# in the small ones, every other way of giving the names is tried, with every place a wiped thing may have
	for k in 4:
		var f := hall_of(k)
		var real: Array = f.things.duplicate()
		var gone: Array = range(real.size()).filter(func(i): return f.wiped[i])
		var fit := {}
		for order: Array in _each(gone.map(func(i): return real[i])):
			for i in gone.size():
				f.things[gone[i]] = order[i]
			for names: Array in _each(range(f.count)):
				var a: bool = f.records[0].all(func(l): return f.holds(l, names))
				if f.records.size() == 2:
					a = (a and not f.records[1].any(func(l): return f.holds(l, names))) or (f.records[1].all(func(l): return f.holds(l, names)) and not f.records[0].any(func(l): return f.holds(l, names)))
				if a:
					fit[names] = true
		for i in real.size():
			f.things[i] = real[i]
		check(fit.size() == 1 and fit.keys()[0] == Array(f.answer), "hall %d: of every way to give the names, one alone fits the record" % k)
	var f := hall_of(1)
	await put(f.global_position + f.niche_at(2) + Vector2(0, -2))
	check(f._near == 2 and f._bell.playing, "an owner is heard by whoever stands there")
	await go(f, f.slots[f.cols * f.rows].position)
	await press("interact")
	check(f.hand == 0, "a name is taken from the shelf")
	await walk(f.global_position.x - 90.0)
	await frames(4)
	check(f.hand < 0 and f.at_slot.slice(f.cols * f.rows) == range(f.count), "carried out of its hall, it is back on the shelf")
	f = hall_of(5)
	await put(f.global_position + Vector2(20, -2))
	await set_name_at(f, 0, 0)
	await frames(60)
	check(f._white[0] == 1.0 and f._white[1] == 0.0, "in the white hall a name set wipes a line")
	await press("interact")
	await frames(60)
	check(f._white[0] == 0.0, "and taken back, the line is there again")
	await enter()
	check(hall_of(5).set_names() == 0 and not hall_of(5).is_solved(), "a hall left half done begins again")

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside(), "the door before the white hall leads to the calling")
	# against whoever only calls what still fits, however it was begun, eight are enough
	var worst := 0
	var all: Array = a.every()
	for begin: Array in [all[0], all[77], all[200], all[359]]:
		var left: Array = all
		var call_: Array = begin
		var n := 1
		while true:
			var got: Vector2i = a.answer(left, call_)
			if got.x == 4:
				break
			left = left.filter(func(x): return a.lights(x, call_) == got)
			call_ = left[left.size() / 2]
			n += 1
		worst = maxi(worst, n)
	check(worst <= a.MOST and worst >= 4, "it is found by thinking within its eight calls (%d)" % worst)
	for i in 8:                                      # the same call over and over: the white takes them
		for k in 4:
			a.call_sign(k)
	check(a.calls.is_empty() and a.left.size() == 360 and not a.is_solved(), "eight calls wasted, and it begins anew")
	while not a.is_solved():
		for k: int in a.left[a.left.size() / 2]:
			await walk(a.global_position.x + a.SPOTS + k * a.GAP)
			await press("interact")
	check(a.is_solved(), "called from the stones, it gives its name")
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not hall_of(5).is_solved(), "and its door comes out past the white hall")
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [["RowsPage", 2], ["LastPage", 6]]:
		var f := hall_of(k[1])
		await put(f.global_position + Vector2(20, -2))
		await go(f, f.niche_at(f.cols))
		await walk(f.global_position.x + f.first - 84.0 + 14.0)
		Input.action_press("jump")
		Input.action_press("move_left")
		await frames(26)
		Input.action_release("jump")
		for i in 40:
			await physics_frame
			if w.global_position.x < W.get_node(k[0]).global_position.x if W.has_node(k[0]) else true:
				break
		let_go()
		await frames(30)
	check(d.is_open(), "both pages found on their high boards, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the hall without his name")
	var ok := true
	for i in r.answer.size():
		if r.answer[i] != r.himself and ok:
			ok = await set_name_at(r, r.answer[i], i)
	check(ok and r.is_right() and not r.is_solved(), "every name is back, and still it is shut")
	await go(r, r.niche_at(0))
	await frames(80)
	check(not r.is_solved(), "standing where he does not belong opens nothing")
	await go(r, r.niche_at(r.answer.find(r.himself)))
	await frames(80)
	check(r.is_solved(), "standing where the record says, it opens")
	await go(r, Vector2(r.gate_x - 60.0, 0))
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

func _ending() -> void:
	var p: Node2D = W.get_node("NamesPage")
	await put(p.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	check(W.talking(), "the page is read")
	await talk()
	check(PM.book(B).completed and not W.talking() and not p.enabled, "and that ends the book")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")
