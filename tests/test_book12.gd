extends SceneTree
## Book 12, the turned sea: each harbour walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<hall> walks one, ONLY=rules none.

const B := &"wing4_book3"
const SHOPS := 7
## l r: to the next cell. j: a jump across the face of the water. *: a tap. w: a light.
const WAYS := ["rrrrrrrlll*ljrrrjrrrrr**llllllllllljrrrrrrjlw", "rrrrrrrrrrr**llllllllllljr*rrrrjrjrr**lllllllrrrrrjrrjw", "rrrrr**lljrrrrrr*rr*lllllllljrrrrrr*lllwljrrrrrr**llllllllrlrrrrrrw", "rrrrrrrrrjl**jllllll*rrjrrrr*llljlll*rrrrrrrlllwlll***l*lrrrw", "rrrrjrr*rjrwlllll**rrrrr*ll*rr*ll*rr*ll*llllj*lrrrrrrrrrrw", "rrrrrrrrrlll**rr*ll**rr**rlllllljrrrrrrrrwllllj**rrrwlllllllrrrrrrr*ljlll***rrrl*llllw", "rrrrrrrrrrrjll*rwll*r*l*r*l*llll*lljrrwrrrr**lllllljrrrrrr*r*l*r*l*lllllr**llrrrrrrjw"]
const POURS := [3, 5, 7, 9, 10, 14, 16]            # how many pours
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
	W = load("res://worlds/books/turned_sea/turned_sea.tscn").instantiate()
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

## one move of a way, from the middle of a cell to the middle of the next, falling whichever way he must
func move(f: Node2D, m: String) -> void:
	var x: float = f.global_position.x + f.LEFT + (floorf((w.global_position.x - f.global_position.x - f.LEFT) / f.CELL) + 0.5) * f.CELL
	match m:
		"l", "r":
			await walk(x + f.CELL * (-1.0 if m == "l" else 1.0))
			await frames(30)
		"j":
			await walk(x)
			await press("jump", 24)
			await frames(40)
		"*", "w":
			await press("interact")
			await frames(50)

func follow(f: Node2D, way: String) -> int:
	var pours := 0
	for m in way:
		var before: Array = f.level.duplicate()
		await move(f, m)
		pours += 1 if f.level != before else 0
		if f.level.reduce(func(a, b): return a + b) != before.reduce(func(a, b): return a + b) and not f.is_solved():
			failed += 1
			print("FAIL water made or lost")
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", f.cell, " ", w.fall, " ", before, " -> ", f.level, " ", f.lit.keys())
	return pours

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book12_%s.json" % only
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
		var pours := await follow(f, way.left(-1))
		check(not f.is_solved() and not f._gate.disabled, "harbour %d: with one light left the way is shut" % k)
		await move(f, way[-1])
		check(f.is_solved(), "harbour %d: every light lit, and it opens" % k)
		check(pours == POURS[k], "harbour %d: it took %d pours, as reckoned" % [k, pours])
		await frames(40)
		for i in 3:
			if at(f).y < -20.0 or w.fall < 0:
				await down()
		await walk(f.global_position.x + 1470.0)
		await talk()
		check(at(f).x > 1440.0, "harbour %d: and he goes on" % k)
		await enter()
		f = shop_of(k)
		check(f.is_solved() and f._gate.disabled and f.level.all(func(l): return l == f.ROWS), "harbour %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 12: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _rules() -> void:
	var f := shop_of(0)
	await put(f.global_position + Vector2(100, -2))
	await walk(f.global_position.x + 1470.0)
	check(at(f).x < f.gate_x, "no way past the harbour along the ground")
	await enter()
	var up := 0
	var tried := 0
	var stays := true
	for k in SHOPS:                          # stood in every basin, dry to the ground and full to it, he falls as he should
		f = shop_of(k)
		for full in [true, false]:
			for z in f.level.size():
				f.level.fill(0 if full else f.ROWS)
				await put(f.global_position + Vector2(f.LEFT + (z + 0.5) * f.cols * f.CELL / f.level.size() + 20.0, -30.0))
				await frames(40)                 # the narrator speaks when he lands in a new place
				await talk()
				tried += 1
				up += 1 if w.is_on_floor() and w.fall == (-1 if full else 1) and not w.frozen else 0
				var x := w.global_position.x
				await press("jump", 3)
				await frames(50)
				stays = stays and w.is_on_floor() and absf(w.global_position.x - x) < 4.0
	check(up == tried, "in the water he falls up, in the air down (%d of %d)" % [up, tried])
	check(stays, "and jumps from under a floor as he does from one")
	f = shop_of(1)
	f.level.assign([4, 0])
	var full: Array = f.things.keys().filter(func(c): return f.things[c][0] == "tap" and f.things[c][2] == 0)
	f.pour(full[0])
	check(Array(f.level) == [4, 0], "a dry basin has nothing to pour")
	f.level.assign([2, 2])
	f.pour(full[0])
	check(Array(f.level) == [3, 1], "a tap takes one row here and puts it there")
	w.turn_over(true)
	var shape: Node2D = w.get_node("Shape")
	check(shape.position.y > 0.0 and w.up_direction == Vector2.DOWN, "turned over, his feet are above him")
	w.turn_over(false)
	check(shape.position.y < 0.0 and w.up_direction == Vector2.UP and w.get_node("Rig").scale.y > 0.0, "and turned back he is as he was")
	PM.abilities.append("dash")
	await enter()
	check(not w.dash_unlocked, "the dash is not for these halls, on a second reading either")
	PM.abilities.erase("dash")
	var gates := 0
	var right := 0
	for k in SHOPS:                          # each gate on a float, with its basin's water at every height
		f = shop_of(k)
		for c: Vector2i in f.floats:
			gates += 1
			for l in f.ROWS + 1:
				f.level[f.floats[c]] = l
				f._open()
				await frames(2)
				right += 1 if f._gates[c].disabled == (l > c.y) else 0
	check(gates > 1 and right == gates * 5, "a gate on a float is shut while its basin's water stands at its row (%d of %d)" % [right, gates * 5])
	await enter()
	f = shop_of(2)                           # leaving while turned puts him on his feet
	f.level.fill(0)
	await put(f.global_position + Vector2(f.LEFT + 60.0, -30.0))
	await enter()
	check(w.fall == 1, "a new start sets him on his feet")

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and not W.get_node("AsideOut").is_open(), "the door before the sixth harbour leads to the box, and its far door is shut")
	await _tips(a, "rldrdluruldldu")
	check(a.is_solved(), "tipped as reckoned, all lie where they should")
	await frames(10)
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not shop_of(5).is_solved(), "and its door comes out past the sixth harbour")
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [2, 6]:
		var f := shop_of(k)
		f.solve()
		f.settle()
		f._open()
		await put(f.global_position + f.foot(Vector2i(f.page_column, 0)) + Vector2(0, -2))
		for i in 6:
			await press("jump", 24)
			await frames(40)
		check(at(f).y < -350.0, "harbour %d: with the sea drawn back he climbs to its page" % k)
	check(d.is_open(), "both pages found under the sea's bed, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the bed of the sea")
	await _tips(r, "dluldrurluldlurdrdlurdlu")
	check(r.is_solved(), "the greater box is settled")
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

## one wrong tip, all set back, and then the way
func _tips(a: Node2D, way: String) -> void:
	var first: Array = a.at_.duplicate()
	await _tip(a, "u")
	await _tip(a, "r")
	check(a.at_ != first and not a.is_solved(), "they move when it is tipped")
	await walk(a.global_position.x + 230.0)
	await press("interact")
	check(a.at_ == first, "and are set back as they lay")
	for m in way:
		await _tip(a, m)

func _tip(a: Node2D, m: String) -> void:
	await walk(a._spots["ludr".find(m)].global_position.x)
	await press("interact")
	await frames(6)

func _ending() -> void:
	var p: Node2D = W.get_node("TurnedLighthouse")
	await put(p.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	check(W.talking(), "the record is found")
	await talk()
	check(PM.book(B).completed and not W.talking() and not p.enabled, "and that ends the book")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")
