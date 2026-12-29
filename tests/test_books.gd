extends SceneTree
## Book system: library, panel, entering and leaving books, progress kept per book, save file.
## godot --headless --path . -s tests/test_books.gd
## Scripts that use autoloads are reached through nodes, not class names (see run_tests.gd).

var fails := 0
var passes := 0
var PM: Node
var BM: Node
var WM: Node
var SM: Node
var GM: Node
var w: CharacterBody2D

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

func press(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(1)

## a real input event, as a key or a screen tap makes (panels listen for events)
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

func world() -> Node:
	return SM.current_world()

func wait_world(path: String, secs := 12.0) -> bool:
	var until := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < until:
		await process_frame
		var cw := world()
		if cw and cw.scene_file_path == path and not WM.busy:
			w = cw.get_node("Wanderer")
			return true
	return false

func _abort() -> void:
	printerr("stopping: the flow could not go on")
	print("\n%d passed, %d failed" % [passes, fails + 1])
	quit(1)

func put(pos: Vector2) -> void:
	w.global_position = pos
	w.velocity = Vector2.ZERO
	await frames(12)

func _run() -> void:
	PM = root.get_node("ProgressManager")
	BM = root.get_node("BookManager")
	WM = root.get_node("WorldManager")
	SM = root.get_node("SceneManager")
	GM = root.get_node("GameManager")
	PM.save_path = "user://test_books_save.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()

	# catalogue
	check(BM.wings().size() == 6, "six wings")
	var names_ok := true
	for wing in BM.wings():
		names_ok = names_ok and wing.books.size() == 3 and wing.title != ""
	check(names_ok, "every wing has its three books")
	check(BM.wing(1).books[0].title == "الساعات المتوقفة" and BM.wing(6).books[2].title == "بذرة الحبر", "wing and book names follow the story file")
	var ids := {}
	for b in BM.catalogue.all_books():
		ids[b.id] = true
	check(ids.size() == 22, "22 books with their own ids (18 + 3 test + the boss alone)")
	var worlds_ok := true
	for b in BM.catalogue.test_books:
		worlds_ok = worlds_ok and ResourceLoader.exists(b.world_scene)
	check(worlds_ok, "each test book has its own world scene")

	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(10)
	var lib := world()
	w = lib.get_node("Wanderer")
	var library_path: String = lib.scene_file_path
	var book_nodes := get_nodes_in_group("interactable").filter(func(n): return "data" in n)
	check(book_nodes.size() == 22, "the library holds all 22 books (%d)" % book_nodes.size())
	var wing_of := true
	for n in book_nodes:
		var parent_name: String = n.get_parent().name
		if n.data.wing_id > 0:
			wing_of = wing_of and parent_name == "Wing%d" % n.data.wing_id
	check(wing_of, "each book stands in its own wing")
	var cam: Camera2D = w.get_node("Camera")
	check(cam.limit_right >= 8400, "the camera can follow into every wing")

	# near a book: highlight and prompt, but nothing happens without pressing
	var book1: Node = lib.get_node("Room/TestBook1")
	await put(book1.global_position + Vector2(-12, -2))
	var interactor: Node = lib.get_node("Interactor")
	var touch: Node = lib.get_node("UI/TouchControls")
	check(interactor.current == book1 and book1.highlighted, "standing at a book highlights it")
	check(touch.buttons().has("talk") and touch._talk_label == "افتح الكتاب", "the button offers to open the book")
	await frames(60)
	check(world() == lib, "standing at a book does not enter it")

	# panel, then cancel
	await press("interact")
	var panel: Node = lib.get_node("UI/BookPanel")
	check(panel.is_open() and panel.book == book1.data, "using the book opens its panel")
	check(w.frozen, "the Wanderer waits while the panel is open")
	panel.close()
	await create_timer(0.4).timeout
	check(not panel.is_open() and not w.frozen, "stepping back closes the panel")

	# locked book: panel has no way in
	var locked: Node = lib.get_node("Room/Wing2").get_children().filter(func(n): return "data" in n)[0]
	check(not BM.can_enter(locked.data.id), "a real book with no world yet cannot be entered")
	var refused: bool = await WM.enter_book(locked.data.id, Vector2.ZERO, Vector2.ZERO)
	check(not refused and world() == lib, "asking to enter it changes nothing")

	# enter book 1 through the panel
	await press("interact")
	await press_event("interact")   # confirm
	var entered := await wait_world(BM.get_book(&"test_book_1").world_scene)
	check(entered, "confirming enters the first test book")
	if not entered:
		return _abort()
	check(not is_instance_valid(lib), "the library is unloaded while inside a book")
	check(SM._host.get_child_count() == 1, "only one world is loaded")
	var b1 := world()
	check(w.global_position.distance_to(b1.get_node("Entry").global_position) < 2.0, "the Wanderer appears at the book's entry point")
	check(PM.book(&"test_book_1").entered, "the book is saved as entered")

	# puzzle: lever opens gate
	var gate: Node = b1.get_node("Gate")
	check(not gate.is_open(), "the gate starts shut")
	await put(Vector2(790, 498))
	await press("interact")
	await frames(70)
	check(PM.has(&"test_book_1", "puzzles", "test1_lever") and gate.get_child(0).disabled, "pulling the lever opens the gate and is saved")
	await put(Vector2(1600, 598))
	await frames(5)
	check(PM.has(&"test_book_1", "areas", "test1_beyond"), "the area past the gate is saved as found")

	# exit is only at the way in, and can be blocked
	check(b1.get_node("Exit").global_position.distance_to(b1.get_node("Entry").global_position) < 80.0, "the way out is the page you came in through")
	GM.set_flag("exit_blocked", true)
	var blocked: bool = await WM.return_to_library()
	check(not blocked and world() == b1, "no way out while a story moment holds it")
	GM.set_flag("exit_blocked", false)
	await put(b1.get_node("Exit").global_position + Vector2(20, -2))
	await press("interact")
	var back := await wait_world(library_path)
	check(back, "the exit page returns to the library")
	if not back:
		return _abort()
	var book1_x: float = world().get_node("Room/TestBook1").global_position.x
	check(absf(w.global_position.x - book1_x) < 20.0, "back where we stood before opening the book (%.0f)" % w.global_position.x)

	# back inside: everything as we left it
	lib = world()
	var again: Node = lib.get_node("Room/TestBook1")
	WM.enter_book(&"test_book_1", again.global_position, Vector2(640, 360))
	await wait_world(BM.get_book(&"test_book_1").world_scene)
	b1 = world()
	await frames(5)
	check(b1.get_node("Gate").get_child(0).disabled and not b1.get_node("Lever").enabled, "on return the lever stays pulled and the gate open")

	# a second request while one is running is ignored
	WM.return_to_library()
	var twice: bool = await WM.return_to_library()
	check(not twice, "a second request during a transition is ignored")
	await wait_world(library_path)

	# book 2: pages
	WM.enter_book(&"test_book_2", world().get_node("Room/TestBook2").global_position, Vector2(640, 360))
	await wait_world(BM.get_book(&"test_book_2").world_scene)
	var b2 := world()
	for p in ["Page1", "Page2", "Page3"]:
		await put(b2.get_node(p).global_position + Vector2(0, 10))
	check(PM.book(&"test_book_2").items.size() == 3, "all three pages collected and saved")
	WM.return_to_library()
	await wait_world(library_path)
	WM.enter_book(&"test_book_2", world().get_node("Room/TestBook2").global_position, Vector2(640, 360))
	await wait_world(BM.get_book(&"test_book_2").world_scene)
	await frames(5)
	check(world().get_node_or_null("Page1") == null and world().get_node_or_null("Page3") == null, "collected pages stay collected")
	WM.return_to_library()
	await wait_world(library_path)

	# book 3: hidden passage
	WM.enter_book(&"test_book_3", world().get_node("Room/TestBook3").global_position, Vector2(640, 360))
	await wait_world(BM.get_book(&"test_book_3").world_scene)
	var b3 := world()
	await put(Vector2(1540, 598))
	await frames(80)
	check(PM.has(&"test_book_3", "areas", "test3_secret") and b3.get_node("Wall")._a < 0.5, "walking into the hidden passage reveals it")
	check(PM.has(&"test_book_3", "items", "test3_page"), "the page hidden there is collected")
	WM.return_to_library()
	await wait_world(library_path)

	# the save file on disk
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PM.save_path))
	check(typeof(data) == TYPE_DICTIONARY and data.version == 1, "save file is valid")
	check("test1_lever" in data.books.test_book_1.puzzles and data.books.test_book_2.items.size() == 3 and "test3_secret" in data.books.test_book_3.areas, "save keeps each book's own puzzles, items and areas")
	check(data.location == "library" and data.library.return_pos.size() == 2, "save keeps where the Wanderer is")
	check(data.library.areas.size() >= 1, "the library remembers the places visited")

	# a broken save never crashes the game
	var broken := "user://test_broken.json"
	var f := FileAccess.open(broken, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	var real: String = PM.save_path
	PM.save_path = broken
	var ok: bool = PM.load_game()
	check(not ok and PM.books.is_empty() and FileAccess.file_exists(broken + ".broken"), "a broken save is set aside and the game starts clean")
	PM.save_path = real
	PM.load_game()

	print("\n%d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)
