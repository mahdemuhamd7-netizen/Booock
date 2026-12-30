extends SceneTree
## The game's file put in the place of an older one: STEP=old in the older game begins a journey and solves a real puzzle, with
## the player's own save; STEP=new in the newer one must find it. For the exported games, on a machine without a journey.

const BOOK := &"wing1_book1"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var PM := root.get_node("ProgressManager")
	var ok: bool
	if OS.get_environment("STEP") == "old":
		if FileAccess.file_exists("user://save.json"):
			print("there is a journey here already, and it is left alone")
			quit(1)
			return
		PM.begin_journey()
		PM.book(BOOK).entered = true
		PM.mark(BOOK, "puzzles", "clock_gate")
		ok = FileAccess.file_exists("user://save.json")
	else:
		ok = PM.has_journey() and PM.book(BOOK).entered and PM.book(BOOK).puzzles == ["clock_gate"]      # read as the game opened
		root.add_child(load("res://scenes/main.tscn").instantiate())
		await create_timer(2.0).timeout
		ok = ok and root.get_node("SceneManager").current_world().has_node("Wanderer")
	print("%d passed, %d failed" % [int(ok), int(not ok)])
	quit(int(not ok))
