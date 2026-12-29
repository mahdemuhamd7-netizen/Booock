extends SceneTree
## Book 14, the child who does not sleep: each room walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<hall> walks one, ONLY=rules none.

const B := &"wing5_book2"
const SHOPS := 7
## l r: to the next cell. L R: a hop up to it. u: up by a jump. d: down through the floor. t: a toy, whose picture is told again. w: the child.
const WAYS := ["rrrrrrrrrrrtllllLRrrRLlllLllldtuRrrrrrdw", "uRLuRrRrrrrRrrrtllllllllllLRLuRrRrrrrRrdwrrtllllllllllLRLuRrRrrrrRrrrtllllllllllLRLuRrRrrrrrw", "RLRtrrrrrrrrrRuLRLllLlldtlllLLRuRrrwrrrrrrRuLRLlldtllllllLLRtrrrrrrrrrRuLRLllLlldtlllLLRuw", "uuRuRrdtrrrrrrRLwllllllllLuRuRrdtrrrrtuRRrrwllllllllllLuRuRrdtrrrrtrrRtlllllllllLuRuRrrRw", "rrrrrrrrrRLutLtllllllLuuLRrrrrwlllLuuLRrrrtrrrrrRLutlllllllLuuLRrrrRrtllllLuuLRrrdwrrrrRtllllllLuuLRrrrtrrrrrRLLw", "rrRRRuRrrrdwlllllLRRrRrtllllLRRrRRrtlllllLRRrwllLRRRRrrrtllllllLRRrRrtllllLRRrRRrtLRwdtRRLLltllllLRRuRrrrrtllllllLRRrRutlllLRRRw", "RuRtrrrrrrrrRLLLltlllllLuRRrrwlllLuRtrrrrrrrrRLLLltlllllLuRRrrRtllllLuRuwrrrrrrrrRLtLRwllllltlllLuuuRrrRrRutlllllLuRRrrRtw"]
const TELLS := [2, 3, 5, 6, 7, 9, 9]            # how many tellings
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
	W = load("res://worlds/books/sleepless_child/sleepless_child.tscn").instantiate()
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
		"w", "t":
			await walk(x)
			await press("interact")
			await frames(44)

func follow(f: Node2D, way: String) -> int:
	var tells := 0
	for m in way:
		var before: Array = f.tale.duplicate()
		var met: int = f.met
		await move(f, m)
		tells += 1 if f.tale != before and f.met == met else 0
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", at(f).round(), " ", before, " -> ", f.tale, " ", f.met)
	return tells

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book14_%s.json" % only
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
		var tells := await follow(f, way.left(-1))
		check(not f.is_solved() and not f._gate.disabled, "room %d: before the child is met for the last time the way is shut" % k)
		await move(f, way[-1])
		check(f.is_solved(), "room %d: the child is met, and it opens" % k)
		check(tells == TELLS[k], "room %d: it took %d tellings, as reckoned" % [k, tells])
		await frames(40)
		for i in 5:
			if at(f).y < -20.0:
				await down()
		await walk(f.global_position.x + 1470.0)
		await talk()
		check(at(f).x > 1440.0, "room %d: and he goes on" % k)
		await enter()
		f = shop_of(k)
		check(f.is_solved() and f._gate.disabled, "room %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	print("book 14: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _rules() -> void:
	var f := shop_of(0)
	await put(f.global_position + Vector2(100, -2))
	await walk(f.global_position.x + 1470.0)
	check(at(f).x < f.gate_x, "no way past the room along the ground")
	await enter()
	var used := [0]
	f = shop_of(0)
	await put(f.global_position + Vector2(100, -2))
	await walk(f.global_position.x + 300.0)
	var s: Node2D = f.spot(Vector2(300, -f.ROW), "", func(): used[0] += 1)
	Input.action_press("jump")
	for i in 40:
		await press("interact", 1)
	Input.action_release("jump")
	await frames(20)
	s.free()
	check(used[0] == 0, "what is a storey up is not reached by a jump from under it")
	var right := 0
	var cells := 0
	var shut := 0
	for k in SHOPS:                          # told in every order, each cell is as the last picture over it has it
		f = shop_of(k)
		for i in 24:
			var j: int = f.tale[i % f.tale.size()]
			f.tell(j)
			if i % 7 == 6 and f.met < f.child.size() - 1:
				f.listen()
			await frames(2)
			for r in range(1, f.ROWS):
				for c in f.COLS:
					var want: bool = f.base.has(Vector2i(c, r))
					for n: int in f.tale:
						if f.pics[n].at.has_point(Vector2i(c, r)):
							want = f.pics[n].boards.has(Vector2i(c, r))
					cells += 1
					var there: bool = f._floors.has(Vector2i(c, r)) and not f._floors[Vector2i(c, r)].disabled
					right += 1 if there == want else 0
			shut += 0 if f._gate.disabled else 1
	check(right == cells, "of pictures that overlap, the one told last is the one that is (%d of %d)" % [right, cells])
	check(shut == SHOPS * 24, "telling alone opens no way")
	f = shop_of(6)
	var was: Array = f.tale.duplicate()
	f.tell(was[-1])
	check(f.tale == was and not f._toys[was[-1]].enabled, "the picture told last is not told again")

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and not W.get_node("AsideOut").is_open(), "the door before the sixth room leads to the cube, and its far door is shut")
	await _rolls(a, "ldrulddrulurulll")
	check(a.is_solved(), "rolled along its way, it lies as it should")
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
	check(r.inside(), "and leads to the harder cube")
	await _rolls(r, "rururuurdlldruurdldruuldll")
	check(r.is_solved(), "it lies as it should too")
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

## a few rolls astray, set back, and then the way
func _rolls(a: Node2D, way: String) -> void:
	for m in ["u", "l", "d"]:
		await _roll(a, m)
	await walk(a.global_position.x + 230.0)
	await press("interact")
	check(a.cell == a.start and a.faces == range(6) and not a.is_solved(), "it is set back as it was")
	var bad := 0
	seed(14)
	for i in 400:
		a.roll("lurd"[randi() % 4])
		var on: String = a.tray[a.cell.y][a.cell.x]
		if a.is_solved() or on == "#" or (on != "." and int(on) != a.faces[0]):
			bad += 1
	check(bad == 0, "however it is rolled, it lies on no square that would not take it")
	a.again()
	for m in way:
		await _roll(a, m)

func _roll(a: Node2D, m: String) -> void:
	await walk(a.global_position.x + 470.0 + "ludr".find(m) * 130.0)
	await press("interact")
	await frames(6)

func _ending() -> void:
	var p: Node2D = W.get_node("ChildBed")
	await put(p.global_position + Vector2(100, -2))
	check(not p._page.enabled and not p.is_solved(), "the pictures do not lie as they did, and there is no tale to keep")
	for i: int in p.ANSWER.slice(1):
		await walk(p.global_position.x + p.PULLS[i])
		await press("interact")
		await frames(4)
	check(p.is_solved() and p.order == p.ANSWER, "pulled in their order, they do")
	await walk(p.global_position.x + p.BED)
	await press("interact")
	await frames(20)
	check(W.talking(), "the tale is kept")
	await talk()
	check(PM.book(B).completed and not W.talking() and not p._page.enabled, "and that ends the book")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")
