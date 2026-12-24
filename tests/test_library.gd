extends SceneTree
## The library itself: the round hall on three storeys, six wings around it, eighteen books standing
## in them, the stairs up the hall, and wings opening one after another.
## godot --headless --path . -s tests/test_library.gd

var fails := 0
var passes := 0
var PM: Node
var BM: Node
var LM: Node
var SM: Node
var w: CharacterBody2D
var room: Node

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
		print("PASS ", what)
	else:
		fails += 1
		printerr("FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func put(pos: Vector2) -> void:
	w.global_position = pos
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(12)

func press(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(1)

func press_event(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await frames(1)

## Jump from where the Wanderer stands onto the top of `r`, the way a player would: walk up close,
## then jump and steer toward its middle. True if he lands on it.
func hop(r: Rect2) -> bool:
	var dir := signf(r.get_center().x - w.global_position.x)
	var near_edge := r.position.x if dir > 0.0 else r.end.x
	var inside := w.global_position.x > r.position.x and w.global_position.x < r.end.x
	if not inside:
		var key := "move_right" if dir > 0.0 else "move_left"
		Input.action_press(key)
		for i in 120:
			if (near_edge - w.global_position.x) * dir < 70.0 or not w.is_on_floor():
				break
			await physics_frame
	Input.action_press("jump")
	var left := false
	for i in 90:
		var dx: float = r.get_center().x - w.global_position.x
		Input.action_release("move_left")
		Input.action_release("move_right")
		if dx > 10.0:
			Input.action_press("move_right")
		elif dx < -10.0:
			Input.action_press("move_left")
		await physics_frame
		if not w.is_on_floor():
			left = true
		elif left:
			break
	Input.action_release("jump")
	Input.action_release("move_left")
	Input.action_release("move_right")
	await frames(8)
	return w.is_on_floor() and absf(w.global_position.y - r.position.y) < 3.0

func _run() -> void:
	PM = root.get_node("ProgressManager")
	BM = root.get_node("BookManager")
	LM = root.get_node("LibraryManager")
	SM = root.get_node("SceneManager")
	PM.save_path = "user://test_library_save.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	var lib: Node = SM.current_world()
	w = lib.get_node("Wanderer")
	room = lib.get_node("Room")
	var R: GDScript = room.get_script()

	# layout: six wings, two on each storey, one each side of the hall
	check(room.wings.size() == 6, "six wings around the hall")
	var slots_ok := true
	var wing_books := 0
	var books_on_storey := true
	for id in room.wings:
		var ws: Node = room.wings[id]
		var slot: Array = R.WING_SLOT[id]
		slots_ok = slots_ok and is_equal_approx(ws.global_position.y, R.LEVELS[slot[0]]) and ws.dir == slot[1]
		slots_ok = slots_ok and ws.wing.id == id
		for b in ws.books:
			wing_books += 1
			books_on_storey = books_on_storey and b.data.wing_id == id and b.global_position.y < ws.global_position.y and b.global_position.y > ws.global_position.y - ws.height
	check(slots_ok, "each wing sits on its own storey and side, in story order")
	check(wing_books == 18, "the eighteen books stand in their wings (%d)" % wing_books)
	check(books_on_storey, "every book stands inside its own wing's storey")
	check(R.level_of(618.0) == 0 and R.level_of(58.0) == 1 and R.level_of(-502.0) == 2, "storeys are told apart by height")
	var cam: Camera2D = w.get_node("Camera")
	check(cam.limit_top <= int(R.TOP_Y) and cam.limit_right >= int(R.WIDTH), "the camera follows up to the dome and out to every wing's end")

	# the stairs: every rise is a jump, every gap a short step
	var stair_ok := true
	var chain: Array = []
	for c in R.CLIMB:
		chain.append(Rect2(R.COLUMNS[c[1]], c[0], R.LEDGE_W, 14))
	for i in chain.size() - 1:
		var a: Rect2 = chain[i]
		var b: Rect2 = chain[i + 1]
		if a.position.y > 100.0 and b.position.y < 0.0:
			continue   # the first storey's gallery sits between these two
		stair_ok = stair_ok and a.position.y - b.position.y <= 75.0
	check(stair_ok, "no rise on the hall's stairs is higher than a jump")

	# and they can really be climbed: from the floor to the top storey's gallery on the left
	var targets: Array = []
	for s in R.SHELVES.slice(0, 2):
		targets.append(Rect2(s[0], s[2], s[1] - s[0], 14))
	for i in 5:
		targets.append(chain[i])
	targets.append(Rect2(R.HALL_X0, R.LEVELS[1], R.GALLERY_W, 14))
	for i in range(5, chain.size()):
		targets.append(chain[i])
	targets.append(Rect2(R.HALL_X0, R.LEVELS[2], R.GALLERY_W, 14))
	await put(Vector2(R.HALL_X0 + 400.0, R.FLOOR_Y - 2.0))
	var reached := 0
	for t in targets:
		if not await hop(t):
			printerr("  missed the step at %s, standing at %s" % [t, w.global_position])
			break
		reached += 1
	check(reached == targets.size(), "the Wanderer climbs from the floor to the top gallery (%d of %d steps)" % [reached, targets.size()])
	check(R.level_of(w.global_position.y) == 2, "and stands on the top storey")

	# wing one opens at the start: its seal falls when he comes near, once
	var seal1: Node = room.wings[1].seal
	check(seal1.is_whole() and LM.wing_open(1), "the first wing is open; its seal waits for him")
	await put(Vector2(R.HALL_X0 + 100.0, R.FLOOR_Y - 2.0))
	await frames(140)
	check(seal1.is_gone() and LM.seal_broken(1), "the first wing's seal breaks as he comes to it, and is saved")
	check(BM.is_open(BM.wing(1).books[0]), "the first wing's books are open")
	check(not BM.can_enter(BM.wing(1).books[0].id), "but a book with no world written yet still cannot be entered")

	# wing two stays shut until wing one is finished
	var seal2: Node = room.wings[2].seal
	check(not LM.wing_open(2) and not BM.is_open(BM.wing(2).books[0]), "the second wing and its books are sealed")
	await put(Vector2(seal2.global_position.x - 120.0, R.FLOOR_Y - 2.0))
	Input.action_press("move_right")
	await frames(70)
	Input.action_release("move_right")
	check(w.global_position.x < seal2.global_position.x - 10.0 and seal2.is_whole(), "a sealed door stops him")
	var interactor: Node = lib.get_node("Interactor")
	await frames(4)
	check(interactor.current == seal2, "standing at the seal offers to read it")
	await press("interact")
	await frames(10)
	var dialogue: Node = lib.get_node("UI/DialogueBox")
	check(dialogue.visible and seal2.text().contains("جناح الزمن"), "reading it says the Time wing opens it")
	for i in 12:
		await press_event("interact")
		await frames(20)
		if not dialogue.visible:
			break
	await frames(30)

	# finishing the three books of wing one opens wing two
	for b in BM.wing(1).books:
		PM.book(b.id).completed = true
	check(LM.wing_complete(1) and LM.wing_open(2) and not LM.wing_open(3), "finishing wing one opens wing two, and only that")
	await frames(140)
	check(seal2.is_gone() and LM.seal_broken(2), "the second seal breaks with the Wanderer beside it")
	Input.action_press("move_right")
	await frames(60)
	Input.action_release("move_right")
	check(w.global_position.x > seal2.global_position.x + 40.0, "and he walks into the Shadows wing (%s, frozen %s)" % [w.global_position, w.frozen])
	check(BM.is_open(BM.wing(2).books[0]), "the Shadows wing's books are open now")
	check(room.wings[3].seal.is_whole(), "the third wing is still sealed")

	# the corner title names the wing he is in
	var hud: Node = lib.get_node("UI/HUD")
	await put(Vector2(6000.0, R.FLOOR_Y - 2.0))
	await frames(240)
	check(hud.get_node("Title").text == "جناح الظلال", "the title names the Shadows wing (%s)" % hud.get_node("Title").text)
	await put(Vector2(6800.0, R.LEVELS[2] - 2.0))
	await frames(10)
	check(hud.get_node("Title").text == "الجناح المحذوف", "the sixth wing keeps its own name")

	# a broken seal stays broken after a restart
	PM.save_game()
	PM.load_game()
	check(LM.seal_broken(1) and LM.seal_broken(2) and not LM.seal_broken(3), "broken seals are kept in the save")

	print("\n%d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)
