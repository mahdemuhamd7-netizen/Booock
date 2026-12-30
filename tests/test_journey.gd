extends SceneTree
## The whole game's road, from the first book to the last ending, through the real library and its doors: each book opens
## when it should, is come back to where he left it, is ended with the game shut in his face, and is ended all the same.
## What stands between a book's door and its end is settled here by hand; tests/test_book<n>.gd walk it for real.
## godot --headless --path . --fixed-fps 60 -s tests/test_journey.gd

const HEART := "res://worlds/library_heart/library_heart.tscn"
## what he uses at each book's end; the few that end otherwise are in _finish()
const ENDS := {&"wing1_book1": "TornPage", &"wing2_book3": "GreatMirror", &"wing3_book1": "NamesPage", &"wing3_book2": "CityGate", &"wing3_book3": "PostOffice", &"wing4_book1": "QueensPalace", &"wing4_book2": "DeepestWorkshop", &"wing4_book3": "TurnedLighthouse", &"wing5_book1": "WaitingSeat", &"wing5_book2": "ChildBed", &"wing6_book1": "WritersDesk", &"wing6_book2": "LastSheet"}
var fails := 0
var passes := 0
var boot: Node
var PM: Node
var SM: Node
var WM: Node
var BM: Node
var w: CharacterBody2D

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
	else:
		fails += 1
	print("PASS " if ok else "FAIL ", what)

func wait(secs: float) -> void:
	await create_timer(secs).timeout

func world() -> Node:
	return SM.current_world()

## every line read, and he can move
func quiet() -> bool:
	for i in 400:
		w = world().get_node("Wanderer") if world() and world().has_node("Wanderer") else null
		if w and not w.frozen and not WM.busy and not SM.moving:
			return true
		var box: Node = world().get_node_or_null("UI/DialogueBox") if world() else null
		if box and box.is_open():
			box.advance()
		await wait(0.05)
	return false

func press() -> void:
	Input.action_press("interact")
	await physics_frame
	await physics_frame
	Input.action_release("interact")

func put(at: Vector2) -> void:
	w.global_position = at
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await wait(0.4)
	await quiet()

func into(id: StringName) -> bool:
	var came: bool = await WM.enter_book(id, w.global_position, Vector2(600, 300))
	return came and world().get("book_id") == id

## the game is shut and opened again: only what the file holds is left
func shut() -> void:
	while SM.moving or world() == null:
		await process_frame
	PM.load_game()
	WM.current_book = null
	await SM.goto(HEART, false)
	await quiet()

## stands at a thing and presses the button, as he would
func use(thing: Node2D, off := 0.0) -> bool:
	await put(thing.global_position + Vector2(off, -2))
	for i in 60:                                  # a word may begin as he comes to it
		if world().get_node("Interactor").current == thing:
			await press()
			return true
		await wait(0.05)
		await quiet()
	return false

func offered(room: Node2D) -> Node2D:
	for i in room.get_children():
		if "prompt" in i and i.enabled and not "topic" in i and i.prompt != "احكِها من جديد" and i.prompt != "بدّل مكانه":
			return i
	return null

func _finish(id: StringName) -> bool:
	var W := world()
	if ENDS.has(id):
		var end: Node2D = W.get_node(ENDS[id])
		if "joined" in end:                        # what it asks for first is walked in its book's own test
			if id in [&"wing5_book1", &"wing5_book2"]:
				PM.mark(id, "puzzles", end.key)
			await wait(0.1)
			end = offered(end)
		return end != null and await use(end)
	match id:
		&"wing1_book2":
			W.get_node("Record").read.emit()
		&"wing1_book3":
			var pages: Node2D = W.get_node("Pages")
			pages.gathered = true
			for i in 3:
				pages._read_page(i)
		&"wing2_book1":
			await put(W.get_node("Lost").global_position + Vector2(2230 + 200, -2))
		&"wing2_book2":
			return await use(W.get_node("Floor6").get_children().filter(func(n): return "prompt" in n and n.prompt == "اقرأ الشذرة")[0], -96.0)
		&"wing5_book3":
			PM.mark(id, "puzzles", W.get_node("SeventhDoor").key)
			await SM.goto("res://worlds/books/severed_tale/severed_tale.tscn", false)
			await quiet()
			world().tale.calmed.emit()
		&"wing6_book3":
			await SM.goto("res://worlds/books/index_keeper/index_keeper.tscn", false)
			await quiet()
			world().plant(1)
	return true

func _run() -> void:
	PM = root.get_node("ProgressManager")
	SM = root.get_node("SceneManager")
	WM = root.get_node("WorldManager")
	BM = root.get_node("BookManager")
	var AM := root.get_node("AbilityManager")
	PM.save_path = "user://test_journey.json"
	PM.reset()
	PM.begin_journey()
	boot = load("res://scenes/boot.tscn").instantiate()
	root.add_child(boot)
	await wait(0.3)
	boot.get_node("Title")._name()
	await wait(0.1)
	boot.get_node("Title").leave()
	await wait(2.4)
	await quiet()
	var order: Array = BM.catalogue_order()
	for n in order.size():
		await _book(order[n], n, order)
		check(AM.has(&"dash") == (n >= 11), "book %d: the dash is %s" % [n + 1, "his" if n >= 11 else "not his yet"])
	check(PM.book(&"wing6_book3").events.get("ending") != null, "the last ending is kept")
	print("\n%d passed, %d failed" % [passes, fails])
	quit(1 if fails else 0)

func _book(data: Resource, n: int, order: Array) -> void:
	var b := "book %d" % (n + 1)
	if n % 3 == 0 and n + 3 < order.size():
		check(not BM.can_enter(order[n + 3].id), "%s: the next wing is still shut" % b)
	check(BM.can_enter(data.id) and await into(data.id), "%s: opens in its turn" % b)
	var W := world()
	check(w == null or W.get_node("Wanderer").global_position.distance_to(W.get_node(String(data.entry_point)).global_position) < 4.0, "%s: he stands at its door" % b)
	check(await quiet(), "%s: its first words end, and he can move" % b)
	# half of it settled, and the game shut
	var all: Array = W.stations()
	var half := all.size() / 2
	for i in half:
		PM.mark(data.id, "puzzles", all[i][1])
	await shut()
	check(await into(data.id) and world().get_node("Wanderer").global_position.distance_to(all[half][0]) < 12.0, "%s: come back to, at the place he had got to" % b)
	await quiet()
	# all of it settled but its end; the third book settles its last place by its end
	for i in all.size():
		if data.id != &"wing1_book3" or i < all.size() - 1:
			PM.mark(data.id, "puzzles", all[i][1])
	await WM.return_to_library()
	await quiet()
	await into(data.id)
	await quiet()
	check(not PM.book(data.id).completed, "%s: not done before its end" % b)
	check(await _finish(data.id), "%s: its end is there to be used" % b)
	await wait(0.1)
	await shut()                               # at once, before a word of it is said
	if not PM.book(data.id).completed:
		await into(data.id)
		await quiet()
		await _finish(data.id)
		await wait(4.0)
		await quiet()
	check(PM.book(data.id).completed, "%s: done, though the game was shut in the middle of its end" % b)
	if world().scene_file_path != HEART:
		await WM.return_to_library()
	for i in 40:                               # an ending goes home by itself
		if world() and world().scene_file_path == HEART:
			break
		await quiet()
	await quiet()
	# a finished book is opened again, from its door, and left by the far way out
	check(await into(data.id), "%s: a finished book opens again" % b)
	check(await quiet(), "%s: and he can move in it" % b)
	var out: Node2D = world().get_node("TowerExit" if n == 0 else "LastExit")
	check(await use(out), "%s: its far way out is there to be used" % b)
	for i in 100:
		if world() and world().scene_file_path == HEART and not WM.busy:
			break
		await wait(0.05)
	check(world().scene_file_path == HEART and await quiet(), "%s: and leads to the library" % b)
