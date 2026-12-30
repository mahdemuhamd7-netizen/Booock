extends SceneTree
## Restart test, part 1: play into a book, solve its puzzle, take its page, leave, and quit.
## Part 2 (test_restart_b.gd) is a separate run that must find all of it again.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var PM := root.get_node("ProgressManager")
	var WM := root.get_node("WorldManager")
	var SM := root.get_node("SceneManager")
	PM.save_path = "user://test_restart.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	var book: Node2D = SM.current_world().get_node("Room/TestBook2")
	await WM.enter_book(&"test_book_2", book.global_position, Vector2(640, 360))
	var w: CharacterBody2D = SM.current_world().get_node("Wanderer")
	for p in ["Page1", "Page2"]:
		w.global_position = SM.current_world().get_node(p).global_position + Vector2(0, 10)
		for i in 12:
			await physics_frame
	await WM.return_to_library()
	PM.mark(&"test_book_1", "puzzles", "test1_lever")
	# what it leaves is looked at in part 2; here, that there is something to leave
	var ok: bool = PM.book(&"test_book_2").items.size() == 2 and FileAccess.file_exists(PM.save_path)
	print("PASS " if ok else "FAIL ", "two pages taken, and the save is written")
	print("%d passed, %d failed" % [int(ok), int(not ok)])
	quit(0 if ok else 1)
