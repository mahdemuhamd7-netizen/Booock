extends SceneTree
## Records the end of book 1 for review: the square of the moment (the story's opening, three townsfolk
## noticed on their odd beat), the way to the tower, and the torn page that ends the book.
## SHOT_LANG=ar|en xvfb-run ... godot --path . --write-movie out.avi --fixed-fps 60 -s tests/demo_book1.gd

var W: Node
var w: CharacterBody2D

func _initialize() -> void:
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func walk(x: float, limit := 900) -> void:
	var act := "move_right" if x > w.global_position.x else "move_left"
	var dir := signf(x - w.global_position.x)
	Input.action_press(act)
	for i in limit:
		await physics_frame
		if (x - w.global_position.x) * dir <= 0.0 or w.frozen:
			break
	Input.action_release(act)
	await frames(10)

func press(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(2)

func read_through() -> void:
	var box: Node = W.get_node("UI/DialogueBox")
	while box.is_open():
		await frames(150 if box.line_done() else 1)
		if box.line_done():
			box.advance()
	await frames(40)

func _run() -> void:
	var lang := OS.get_environment("SHOT_LANG") if OS.get_environment("SHOT_LANG") != "" else "ar"
	root.get_node("Settings").change("language", lang)
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://demo_book1.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	for k in ["clock_gate", "clock_shadow", "clock_sand", "clock_bells"]:
		PM.mark(&"wing1_book1", "puzzles", k)
	W = load("res://worlds/books/stopped_clocks/stopped_clocks.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	w.global_position = Vector2(5950, 258)
	w.reset_physics_interpolation()
	await frames(60)
	await walk(6300)
	await frames(20)
	await read_through()
	for n in ["Moment1", "Moment2", "Moment3"]:
		var p: Node = W.get_node(n)
		await walk(p.global_position.x - 34.0)
		await frames(40)
		for i in 400:
			if p.is_odd():
				break
			await frames(1)
		await frames(20)
		await press("interact")
		await frames(70)
	await frames(20)
	await read_through()
	await frames(60)
	await walk(8530, 1200)
	await frames(30)
	await press("interact")
	await frames(10)
	await read_through()
	await frames(90)
	root.get_node("Settings").change("language", "en")
	quit()
