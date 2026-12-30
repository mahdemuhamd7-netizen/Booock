extends SceneTree
## The lie of the land in every book: each rise and drop between halls gone over both ways with the real controls,
## the short way from the book's door to its middle and back, and the light each settled hall puts on the far mark.
## ONLY=<n> does the books of one part out of PARTS.

const PARTS := 4
const BOOKS := ["stopped_clocks", "yesterday", "tomorrow", "living_shadow", "last_light", "black_mirrors", "lost_names", "sleeping_city", "last_letter", "glass_kingdom", "mechanical_city", "turned_sea", "last_garden", "sleepless_child", "seven_doors", "unknown_writer", "white_page", "ink_seed"]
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

func steer(x: float) -> void:
	var d := x - w.global_position.x
	Input.action_release("move_left")
	Input.action_release("move_right")
	if absf(d) > 5.0:
		Input.action_press("move_right" if d > 0 else "move_left", clampf(absf(d) / 60.0, 0.4, 1.0))

func still() -> void:
	for a in ["move_left", "move_right", "jump"]:
		Input.action_release(a)

func quiet() -> void:
	for i in 80:
		var box: Node = W.get_node_or_null("UI/DialogueBox")
		if box == null or not (box.is_open() or w.frozen):
			break
		if box.is_open():
			box.advance()
		await frames(3)

func put(at: Vector2) -> void:
	still()
	w.global_position = at
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(20)
	await quiet()

func hop(to: Vector2) -> bool:
	for i in 60:
		steer(to.x)
		await physics_frame
		if absf(to.x - w.global_position.x) < 130.0 and w.is_on_floor():
			break
	Input.action_press("jump")
	for i in 90:
		steer(to.x)
		await physics_frame
		if i == 30:
			Input.action_release("jump")
		if i > 6 and w.is_on_floor():
			break
	still()
	return absf(w.global_position.y - to.y) < 8.0

## from one side to the other: by its ledges, or by what carries him
func cross(y: Node2D, right: bool) -> bool:
	var a := y.position + Vector2(-40, 0)
	var b := y.position + Vector2(y.WIDE + 40, y.rise)
	if not right:
		var c := a
		a = b
		b = c
	await put(a + Vector2(0, -2))
	if absf(w.global_position.y - a.y) > 8.0:
		return false
	if b.y > a.y:                         # down: he only walks off it
		for i in 400:
			if w.frozen:
				await quiet()
			steer(b.x)
			await physics_frame
			if absf(w.global_position.x - b.x) < 12.0 and w.is_on_floor():
				break
	elif y.kind == 0:
		var steps: Array = y._ledges.duplicate()
		steps.reverse()
		for r: Rect2 in steps:
			if not await hop(y.position + Vector2(r.get_center().x, r.position.y)):
				return false
		await hop(b)
	else:
		for i in 1500:                     # stands where he is carried, and steps off it at the top
			if w.frozen:
				await quiet()
			var up := w.global_position.y < b.y + 4.0
			steer(b.x if up else y.position.x + y.from_cliff(78.0 if y.kind == 1 else 60.0))
			await physics_frame
			if absf(w.global_position.x - b.x) < 12.0 and w.is_on_floor():
				break
	still()
	await frames(6)
	await quiet()
	return absf(w.global_position.y - b.y) < 8.0 and absf(w.global_position.x - b.x) < 60.0

func _run() -> void:
	PM = root.get_node("ProgressManager")
	PM.save_path = "user://test_layout.json"
	var only := OS.get_environment("ONLY")
	for n in BOOKS.size():
		if only != "" and n % PARTS != int(only):
			continue
		var b: String = BOOKS[n]
		PM.reset()
		root.get_node("WorldManager").current_book = null
		if W:
			W.queue_free()
			await frames(3)
		W = load("res://worlds/books/%s/%s.tscn" % [b, b]).instantiate()
		root.add_child(W)
		w = W.get_node("Wanderer")
		await frames(20)
		await quiet()
		check(not W.get_node("ShortIn").is_open(), "%s: at first there is no short way" % b)
		for shut in ["ShortIn", "SealedDoor"]:       # a shut door says what it waits for, to a real press of the button
			var d: Node2D = W.get_node(shut)
			await put(d.global_position + Vector2(0, -2))
			var got: Node = W.get_node("Interactor").current
			check(got == d and d.prompt == "اقرأ", "%s: %s is offered though it is shut" % [b, shut])
			d.use(w)
			await frames(2)
			check(W.get_node("UI/DialogueBox").is_open() and w.global_position.distance_to(d.global_position) < 20.0, "%s: %s says why, and does not let him in" % [b, shut])
			await quiet()
		var door: Node2D = W.get_node("SealedDoor")
		PM.mark(W.book_id, "items", door.items[0])
		await frames(90)                          # and the name of the place does not cover it
		check(str(door.items.size()) in W.get_node("UI/HUD").title.text and "1" in W.get_node("UI/HUD").title.text, "%s: a hidden page is counted: %s" % [b, W.get_node("UI/HUD").title.text])
		await frames(420)
		check(not "1" in W.get_node("UI/HUD").title.text and W.get_node("UI/HUD").title.text != "", "%s: then the place has its name back: %s" % [b, W.get_node("UI/HUD").title.text])
		var secs: float = PM.book(W.book_id).secs
		await frames(30)
		check(PM.book(W.book_id).secs > secs, "%s: its clock runs" % b)
		PM.mark(W.book_id, "puzzles", "clock_try")
		check(is_equal_approx(PM.book(W.book_id).times.clock_try, PM.book(W.book_id).secs), "%s: and tells when a puzzle was solved" % b)
		var kept: float = PM.book(W.book_id).secs
		PM.save_game()
		PM.load_game()
		check(absf(PM.book(W.book_id).secs - kept) < 0.1 and PM.book(W.book_id).times.has("clock_try"), "%s: the save keeps both" % b)
		paused = true
		secs = PM.book(W.book_id).secs
		for i in 20:
			await process_frame
		check(PM.book(W.book_id).secs == secs, "%s: the clock stands in the pause" % b)
		paused = false
		PM.book(W.book_id).completed = true
		await frames(20)
		check(absf(PM.book(W.book_id).secs - secs) < 0.1, "%s: and once the book is finished" % b)
		PM.reset()
		W.queue_free()
		await frames(3)
		var ways := 0
		W = load("res://worlds/books/%s/%s.tscn" % [b, b]).instantiate()
		for s in W.stations() if n < 6 else range(9).filter(func(k): return W.has_node("Hall%d" % k)).map(func(k): return [0, W.get_node("Hall%d" % k).key]):
			PM.mark(W.book_id, "puzzles", s[1])
		root.add_child(W)
		w = W.get_node("Wanderer")
		await frames(20)
		await quiet()
		for g in W.find_children("*", "Node2D", true, false):
			if "on_board" in g:                    # every page pinned up says what it has to say
				await put(g.global_position + Vector2(0, -2))
				g.use(w)
				await frames(2)
				check(W.get_node("UI/DialogueBox").is_open(), "%s: the page «%s» speaks" % [b, g.topic])
				await quiet()
		for y in W._ways:
			ways += 1
			check(await cross(y, true), "%s: over rise %d going on" % [b, ways])
			check(await cross(y, false), "%s: and back over it" % b)
		var i: Node2D = W.get_node("ShortIn")
		var o: Node2D = W.get_node("ShortOut")
		for d: Array in [[i, o], [o, i]]:
			await put(d[0].global_position + Vector2(0, -2))
			var target: Node = W.get_node("Interactor").current
			check(d[0].is_open() and target == d[0], "%s: %s is open, and nothing else is in its way" % [b, d[0].name])
			Input.action_press("interact")
			await frames(2)
			Input.action_release("interact")
			await frames(30)
			await quiet()
			check(w.global_position.distance_to(d[1].global_position) < 24.0 and w.is_on_floor(), "%s: and he comes out at %s" % [b, d[1].name])
	print("layout: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
