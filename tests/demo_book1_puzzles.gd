extends SceneTree
## Records book 1's later puzzles for review: the mechanical bridge, the clock door, the bells rung in the
## order of the moments' times, and the late page back at the city gate.
## SHOT_LANG=ar|en xvfb-run ... godot --path . --write-movie out.avi --fixed-fps 60 -s tests/demo_book1_puzzles.gd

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

func leap_to(x: float) -> void:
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
	await frames(30)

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
	PM.save_path = "user://demo_book1.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	for k in ["clock_gate", "clock_shadow", "clock_sand", "moment_1", "moment_2", "moment_3", "clock_moments"]:
		PM.mark(&"wing1_book1", "puzzles", k)
	PM.set_event(&"wing1_book1", "arrived", true)
	W = load("res://worlds/books/stopped_clocks/stopped_clocks.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	w.global_position = Vector2(6980, 598)
	w.reset_physics_interpolation()
	await frames(60)
	var sw: Node = W.get_node("BridgeSwitch")
	var plates := [W.get_node("Plate0"), W.get_node("Plate1"), W.get_node("Plate2")]
	await walk(sw.global_position.x - 16.0)
	await frames(30)
	await press("interact")
	await frames(150)
	for i in 900:
		if plates.all(func(p): return p.amount > 0.99):
			break
		await frames(1)
	await press("interact")
	await frames(60)
	await walk(7815)
	await frames(20)
	var ds: Node = W.get_node("DoorSwitch")
	var door: Node = W.get_node("StreetDoor")
	await press("interact")
	await frames(60)
	for i in 900:
		if door.hand_at_top():
			break
		await frames(1)
	await press("interact")
	await frames(40)
	await walk(7990)
	await frames(50)
	await walk(7815)
	await leap_to(7852)
	await leap_to(7960)
	await walk(8380)
	await frames(30)
	var bells: Node = W.get_node("Bells")
	bells.turn = bells.Turn.MOMENTS      # the tune rounds are skipped in this clip
	bells.at = 0
	await frames(40)
	for k in bells.moment_order():
		await strike(bells, k)
	await frames(120)
	root.get_node("Settings").change("language", "en")
	quit()
