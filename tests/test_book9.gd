extends SceneTree
## Book 9, the last letter: each sheet walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<sheet> walks one, ONLY=rules none.

const B := &"wing3_book3"
const HALLS := 7
## l r: to the next cell. L R: over one. u: up by the step. d: down through the board. j: a hop. *: use. w: read.
const WAYS := ["rRRRuRrRrulLLlLlLl*rw", "r*RuRR*luLd*lllLL*rurR*luLlLlLlw", "rRRRRRR*LLLuRrRrulLL*rRrrwRR*LLLuRrRru*lLLd*lRRR*LLurRrulLlw", "rRRR*LLL*RRRulLlLur*RrRRwll*LLL*RRRRulLLlLur*RrRRR*ldw", "rRRRRRR*lulL*rulLL*RRrRr*lLLlwrRrR*LlLLwlurw", "rRRRRRRu*lLLLlLu*RRd*dRwRRu*lLLlLu*RRd*LLuRRrRrRR*lLLw", "rRRR*lL*rRRRulLl*lLwd*rR*lLL*rRRwRulLLuRr*llLdw"]
const FOLDS := [1, 5, 6, 7, 5, 7, 7]            # how many times it is folded or opened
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
	W = load("res://worlds/books/last_letter/last_letter.tscn").instantiate()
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
			await frames(36)

func follow(f: Node2D, way: String) -> int:
	var folds := 0
	for m in way:
		var before: Array = f.closed.duplicate()
		await move(f, m)
		folds += 1 if f.closed != before else 0
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", f.cell, " ", before, " -> ", f.closed, " ", f.read.keys())
	return folds

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book9_%s.json" % only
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
		var folds := await follow(f, way.left(-1))
		check(not f.is_solved() and not f._end.disabled, "sheet %d: with one line left the way is shut" % k)
		await move(f, way[-1])
		check(f.is_solved(), "sheet %d: every line read, and it opens" % k)
		check(folds == FOLDS[k], "sheet %d: it took %d folds, as reckoned" % [k, folds])
		await frames(40)
		for i in 3:
			if at(f).y < -20.0:
				await down()
		await walk(f.global_position.x + 1660.0)
		await talk()
		check(at(f).x > 1600.0, "sheet %d: and he goes on" % k)
		await enter()
		f = hall_of(k)
		check(f.is_solved() and f._end.disabled and f.walls.keys().all(func(c): return f._solid[c].disabled), "sheet %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 9: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _rules() -> void:
	var f := hall_of(1)
	await put(f.global_position + f.foot(Vector2i(0, 0)) + Vector2(0, -2))
	await walk(f.global_position.x + 1660.0)
	check(at(f).x < f.gate_x, "no way past the sheet along the ground")
	var all := 0
	var right := 0
	for k in HALLS:
		f = hall_of(k)
		for c in f.things:                    # each ribbon folds its own pleat, and he comes with his column
			if f.things[c][0] != "tab":
				continue
			var p: int = f.things[c][1]
			f.closed.fill(false)
			f._here = 0.0
			f.wide.fill(1.0)
			f._lay()
			f._stand()
			await frames(3)
			await put(f.global_position + f.foot(c) + Vector2(0, -2))
			await press("interact")
			await frames(36)
			all += 1
			var gone: float = (f.pleats[p].y - f.pleats[p].x) * f.CELL
			if f.closed[p] and f.cell == c and absf(f._edge.position.x - (f.gate_x - gone)) < 1.0 and absf(at(f).x - f.foot(c).x) < 30.0 and not w.frozen:
				right += 1
			else:
				print("  sheet ", k, " ribbon ", c, " ", f.closed, " ", f.cell, " ", at(f))
			for q in f.pleats.size():         # none that shares a column with it may be shut too
				if q != p and f.pleats[q].x < f.pleats[p].y and f.pleats[p].x < f.pleats[q].y:
					all += 1
					f.closed[p] = false
					f.closed[q] = true
					f.fold(p)
					right += 1 if f.closed[p] and not f.closed[q] else 0
					await frames(36)
	check(all > 12 and all == right, "ribbons fold what they should, and he keeps his place (%d of %d)" % [right, all])
	await enter()
	var wet := 0
	for k in HALLS:                           # ink bears where it was wet, and across the pleat only once it was shut
		f = hall_of(k)
		for r in [1, 2]:
			for c in f.cols:
				for p in f.pleats.size():
					var o: int = f.pleats[p].x + f.pleats[p].y - 1 - c
					if f.boards[r][c] == "~" and c >= f.pleats[p].x and c < f.pleats[p].y and f.boards[r][o] == ".":
						var before: bool = f.bears(Vector2i(o, r))
						f.printed[p] = true
						f._stand()
						await put(f.global_position + f.foot(Vector2i(o, r)) + Vector2(0, -4))
						wet += 1 if not before and f.cell == Vector2i(o, r) else -10
	check(wet > 0, "wet ink prints itself across its pleat, and bears him there (%d places)" % wet)

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and not W.get_node("AsideOut").is_open(), "the door before the sixth sheet leads to the strip, and its far door is shut")
	await _strip(a, ["p2", "p4"])
	check(not a.is_solved() and a._over > 0.0, "two holes in the open strip are not enough")
	await frames(150)
	check(a.pierced.is_empty() and a.strip.size() == 9, "and it is whole again")
	await _strip(a, ["f3", "p2", "f2", "f2"])
	check(not a.is_solved() and a.left == 1, "one hole left to make")
	await _strip(a, ["p1"])
	check(a.is_solved(), "folded and pierced as asked, it is settled")
	await frames(10)
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not hall_of(5).is_solved(), "and its door comes out past the sixth sheet")
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [2, 6]:
		var f := hall_of(k)
		check(f.boards[2][f.page_column] != ".", "sheet %d: there is a board under its hidden page" % k)
		await put(f.global_position + f.foot(Vector2i(f.page_column, 2)) + Vector2(0, -2))
		await press("jump", 24)
		await frames(40)
	check(d.is_open(), "both pages found over the highest boards, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the letter to be folded small")
	await _strip(r, ["f7", "f6", "f5", "f4", "f3", "f2", "f1"])
	check(not r.is_solved() and r._over > 0.0, "folded down any way at all, the pile is wrong")
	await frames(150)
	await _strip(r, ["f1", "f1", "f1", "f2", "f2", "f1"])
	check(r.is_solved(), "folded the one way there is, the pile is as asked")
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

## f3: a fold at the third crease of the strip as it now is. p2: a hole through its third place.
func _strip(a: Node2D, moves: Array) -> void:
	for m: String in moves:
		var i := int(m.substr(1))
		await walk(a.global_position.x + a.LEFT + (a.place + i + (0.5 if m[0] == "p" else 0.0)) * a.CELL)
		await press("interact")
		await frames(26)

func _ending() -> void:
	var p: Node2D = W.get_node("PostOffice")
	await put(p.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	check(W.talking(), "the letter is read")
	await talk()
	check(PM.book(B).completed and not W.talking() and not p.enabled, "and that ends the book")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")
