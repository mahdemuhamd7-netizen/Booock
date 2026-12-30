extends SceneTree
## Book 16, the unknown writer: each room walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<hall> walks one, ONLY=rules none.

const B := &"wing6_book1"
const SHOPS := 8
## l r: to the next cell. L R: a hop up to it. u: up by a jump. d: down through the floor. e: a word taken up, set down or changed.
const WAYS := ["errrrrrReLuelllllle", "rrrrrrrellllLeLuerrrrrreRLuellllLLue", "rrrrRelLeLLerrerRerrrrRRelllllLelLerRelLLLe", "rrrrrrrrrrelllerrRRellllerrrellllllLLuerrrrrrrrelllerrreuRe", "rrrrrrrRelllllllLerrrrrrrRRRelllllllllLerrrrrrrRellllllLerrrrrrRRRrellllllllllLerrrrrrrRelllllllLerRLelerrrrrrrRelllllllLerrrrrrrRRRere", "rrrrrrrerrrReLuelllerrrReuLelllllllluerre", "rrrrerrrrrReuLerelllllerrrrRRLeledRellllllelLLLerrrrerrrrrRellllllerrrrRRLe", "rrrrrrrellllllerrrrrrelllllllerrrrreLLelllerrrrrrrellllllerrrrrrelleLLerrrrrrueure"]
const MOVED := [4, 6, 10, 10, 16, 8, 14, 14]            # how many times a word is handled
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
	W = load("res://worlds/books/unknown_writer/unknown_writer.tscn").instantiate()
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

func follow(f: Node2D, way: String) -> int:
	var moved := 0
	for m in way:
		var before: Array = f.stands.duplicate()
		await move(f, m)
		moved += 1 if f.stands != before else 0
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", at(f).round(), " ", before, " -> ", f.stands, " ", f.hand)
	return moved

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book16_%s.json" % only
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
		var moved := await follow(f, way.left(-1))
		check(not f.is_solved() and not f._gate.disabled, "room %d: before the last word the door is shut" % k)
		moved += await follow(f, way[-1])
		check(f.is_solved() and f.hand < 0, "room %d: the last word moved, it opens" % k)
		check(moved == MOVED[k], "room %d: words handled %d times, as reckoned" % [k, moved])
		await frames(40)
		for i in 5:
			if at(f).y < -20.0:
				await down()
		await walk(f.global_position.x + 1580.0)
		await talk()
		check(at(f).x > 1500.0, "room %d: and he goes on" % k)
		await enter()
		f = shop_of(k)
		check(f.is_solved() and f._gate.disabled, "room %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 16: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _rules() -> void:
	var f := shop_of(0)
	await put(f.global_position + Vector2(30, -2))
	await walk(f.global_position.x + 1580.0)
	check(at(f).x < f.gate_x, "no way past the room along the ground")
	# every room again from its beginning: what is there is what the laws say, however its words are moved about
	seed(16)
	var bad := 0
	var lost := 0
	var tried := 0
	for k in SHOPS:
		f = shop_of(k)
		var first: Array = f.stands.duplicate()
		for n in 600:
			var i: int = randi() % f.slots.size()
			var before := [f.stands.duplicate(), f.hand]
			var fits: bool = f._fits(i)
			if fits and _would_open(f, i):
				continue
			f.use(i)
			tried += 1
			if not fits and before != [f.stands, f.hand]:
				bad += 1
			var held: Array = f.stands.filter(func(x): return x >= 0)
			if f.hand >= 0:
				held.append(f.hand)
			held.sort()
			lost += 1 if held != range(f.words.size()) else 0
			bad += 1 if f.is_solved() or not _as_said(f) else 0
		await frames(2)
		for c: Vector2i in f._floors:
			bad += 1 if f._floors[c].disabled == f.now.has(c) else 0
		await put(f.global_position + f._pot.position + Vector2(0, -2))
		await press("interact")
		check(f.stands == first and f.hand == -1 and not f.is_solved(), "room %d: the ink puts it back as it was" % k)
	check(bad == 0 and lost == 0, "the rooms are as their laws say, and no word is lost (%d moves, %d wrong, %d lost)" % [tried, bad, lost])
	# the door: open by its two laws and no other
	f = shop_of(4)
	for how in 4:
		for no in [false, true]:
			f.laws.assign([{"noun": 0, "at": Vector2i.ZERO}])
			f.slots.assign([{"law": 0, "kind": f.HOW, "at": Vector2i(0, 0), "was": 0}, {"law": 0, "kind": f.NEGATION, "at": Vector2i(1, 0), "was": 1}])
			f.words.assign([Vector2i(f.HOW, how), Vector2i(f.NEGATION, 0)])
			f.stands.assign([0, 1 if no else -1])
			f._read()
			check(f.is_solved() == ((how == f.OPEN and not no) or (how == f.WRITTEN and no)), "the door with word %d%s" % [how, ", not" if no else ""])
			PM.book(B).puzzles.erase(f.key)
	await enter()
	# a word is not carried out of its room, and neither is the leap
	f = shop_of(1)
	var n := 0
	while f.stands[n] < 0 or _would_open(f, n):
		n += 1
	await put(f.global_position + Vector2(100, -2))
	f.use(n)
	check(f.hand >= 0, "a word is in his hand")
	await walk(f.global_position.x - 60.0)
	await frames(4)
	check(f.hand == -1 and w.leap == 1.0, "out of the room, it is back in its place")
	var LM: Node = root.get_node("LibraryManager")
	var BM: Node = root.get_node("BookManager")
	for id in [1, 2, 3, 5]:
		for b in BM.wing(id).books:
			PM.book(b.id).completed = true
	check(not LM.wing_open(6), "fourteen or fewer books finished, the white wall stands")
	for b in BM.wing(4).books:
		PM.book(b.id).completed = true
	check(LM.wing_open(6), "all fifteen, and it cracks")

## whether handling this word would open the door
func _would_open(f: Node2D, i: int) -> bool:
	var s: Array = f.stands.duplicate()
	s[i] = f.hand
	return _told(f, s).has("open")

## the laws read here again, by themselves
func _told(f: Node2D, stands: Array) -> Dictionary:
	var out := {}
	var done := []
	for l in f.laws.size():
		var noun: int = f.laws[l].noun
		var how := -1
		var no := false
		for i in f.slots.size():
			if f.slots[i].law != l or stands[i] < 0:
				continue
			var word: Vector2i = f.words[stands[i]]
			if word.x == 0:
				noun = word.y
			elif word.x == 1:
				no = true
			else:
				how = word.y
		if noun < 0 or how < 0 or noun in done:
			continue
		done.append(noun)
		if noun == 0:
			if (how == 3 and not no) or (how == 0 and no):
				out["open"] = true
		elif noun == 4:
			if how == 2 and not no:
				out["high"] = true
		elif not ((how == 3 and not no) or (how == 0 and no)):
			for c: Vector2i in f.things[noun]:
				var d: Vector2i = c
				if not no and how == 1:
					d.x = 11 - c.x
				elif not no and how == 2:
					d.y += 1
				if d.y < 5:
					out[d] = true
	return out

func _as_said(f: Node2D) -> bool:
	var told := _told(f, f.stands)
	if f.high != told.has("high"):
		return false
	var cells := {}
	for s in f.slots:
		cells[s.at] = true
	for c in told:
		if c is Vector2i:
			cells[c] = true
	return cells.size() == f.now.size() and cells.keys().all(func(c): return f.now.has(c))

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and not W.get_node("AsideOut").is_open(), "the door before the fifth room leads to the shelf of sheets, and its far door is shut")
	await _lay(a, "34012")
	check(a.is_solved(), "laid in their order they give the drawing")
	await frames(10)
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not shop_of(4).is_solved(), "and its door comes out past the fifth room")
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [2, 6]:
		var f := shop_of(k)
		f.solve()
		f._stand()
		f._page()
		await put(f.global_position + f.foot(Vector2i(f.page_column, 0)) + Vector2(0, -2))
		for i in 8:
			await press("jump", 24)
			await frames(40)
		check(at(f).y < -360.0, "room %d: once it is still he climbs to its page" % k)
	check(d.is_open(), "both pages found over the top, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the seven sheets")
	await _lay(r, "6023145")
	check(r.is_solved(), "they give theirs too")
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

## another order first, lifted off again, and then the way
func _lay(a: Node2D, way: String) -> void:
	for m in way.reverse():
		await _sheet(a, m)
	check(a.laid.size() == way.length() and not a.is_solved(), "laid the other way about they do not")
	await walk(a.global_position.x + 235.0)
	for m in way:
		await press("interact")
		await frames(4)
	check(a.laid.is_empty(), "each can be lifted off again")
	for m in way:
		await _sheet(a, m)

func _sheet(a: Node2D, m: String) -> void:
	await walk(a.global_position.x + a.shelf_x(int(m)))
	await press("interact")
	await frames(6)

func _ending() -> void:
	var p: Node2D = W.get_node("WritersDesk")
	await put(p.global_position + Vector2(100, -2))
	await walk(p.global_position.x + p.DESK)
	await press("interact")
	await frames(20)
	check(W.talking() and PM.book(B).completed, "what was gathered is read, and that ends the book")
	await talk()
	check(not W.talking() and not w.frozen, "and he may go")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")
