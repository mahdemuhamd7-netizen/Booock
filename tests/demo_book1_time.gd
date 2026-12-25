extends SceneTree
## Records the stopping of time for review: the pocket watch on the house roof, then the wall of ledges
## that slide out and back too fast to climb unless time is held.
## SHOT_LANG=ar|en xvfb-run ... godot --path . --write-movie out.avi --fixed-fps 60 -s tests/demo_book1_time.gd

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

func leap_to(x: float, settle := 30) -> void:
	var dir := signf(x - w.global_position.x)
	var act := "move_right" if dir > 0.0 else "move_left"
	Input.action_press(act)
	Input.action_press("jump")
	for i in 60:
		await physics_frame
		if (x - w.global_position.x) * dir <= 12.0:
			Input.action_release(act)
	Input.action_release(act)
	Input.action_release("jump")
	await frames(settle)

func strike(bells: Node, k: int) -> void:
	await walk(bells.global_position.x + bells.BELLS[k] - 27.0)
	if w.facing < 0:
		await press("move_right")
		await frames(6)
	await press("attack")
	await frames(40)

func _run() -> void:
	var lang := OS.get_environment("SHOT_LANG") if OS.get_environment("SHOT_LANG") != "" else "ar"
	root.get_node("Settings").change("language", lang)
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://demo_book1_time.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	for k in ["clock_gate", "clock_shadow", "clock_sand", "moment_1", "moment_2", "moment_3", "clock_moments", "bridge", "street_door"]:
		PM.mark(&"wing1_book1", "puzzles", k)
	PM.set_event(&"wing1_book1", "arrived", true)
	W = load("res://worlds/books/stopped_clocks/stopped_clocks.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	w.global_position = Vector2(7900, 394)
	w.reset_physics_interpolation()
	await frames(60)
	await walk(7978)
	await frames(20)
	await press("interact")
	await frames(150)
	await walk(8150)
	await walk(8370)
	await walk(8560, 90)
	await frames(30)
	await walk(8370)
	await frames(120)
	var beams := [W.get_node("Beam0"), W.get_node("Beam1"), W.get_node("Beam2"), W.get_node("Beam3")]
	for i in 300:
		if beams.all(func(b): return b.amount > 0.99):
			break
		await frames(1)
	await press("time_stop")
	await frames(20)
	for i in 4:
		await leap_to(8420, 6)
	await leap_to(8478, 6)
	await frames(240)
	await walk(8580)
	await frames(90)
	root.get_node("Settings").change("language", "en")
	quit()
