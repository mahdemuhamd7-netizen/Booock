extends SceneTree
## Restart test, part 2: a fresh run loads the save written by part 1 and checks every piece of it.

var fails := 0
var passes := 0

func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
		print("PASS ", what)
	else:
		fails += 1
		printerr("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var PM := root.get_node("ProgressManager")
	var SM := root.get_node("SceneManager")
	var LM := root.get_node("LibraryManager")
	PM.save_path = "user://test_restart.json"
	check(PM.load_game(), "the save from the last run loads")
	check(PM.book(&"test_book_2").entered and PM.book(&"test_book_2").items.size() == 2, "the two pages taken last time are still taken")
	check(PM.has(&"test_book_1", "puzzles", "test1_lever"), "the lever pulled last time is still pulled")
	check(PM.location == "library", "the game knows the Wanderer was in the library")
	var back: Variant = LM.return_position()
	check(back != null, "the return point is kept")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	await physics_frame
	var w: Node2D = SM.current_world().get_node("Wanderer")
	check(back != null and w.global_position.distance_to(back) < 2.0, "the Wanderer starts where he left the library")
	print("\n%d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)
