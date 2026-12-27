extends SceneTree
## Records the Wanderer walking through the air of both books, then standing still, to see that it stays put:
## xvfb-run ... godot --path . --write-movie out.avi --fixed-fps 30 -s tests/demo_air_walk.gd

var W: Node
var w: CharacterBody2D

func _initialize() -> void:
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func walk(x: float, limit := 600) -> void:
	var act := "move_right" if x > w.global_position.x else "move_left"
	var dir := signf(x - w.global_position.x)
	Input.action_press(act)
	for i in limit:
		await physics_frame
		if (x - w.global_position.x) * dir <= 0.0:
			break
	Input.action_release(act)
	await frames(12)

func open(path: String, at: Vector2) -> void:
	if W:
		W.queue_free()
		await frames(3)
	W = load(path).instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(5)
	w.global_position = at
	w.reset_physics_interpolation()
	(w.get_node("Camera") as Camera2D).reset_smoothing()
	await frames(30)

func _run() -> void:
	root.get_node("Settings").change("language", "ar")
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://demo_air.json"
	PM.reset()
	for b in [&"wing1_book1", &"wing1_book2"]:
		PM.set_event(b, "arrived", true)
	await open("res://worlds/books/stopped_clocks/stopped_clocks.tscn", Vector2(1500, 590))
	await frames(45)
	await walk(2700)
	await frames(45)
	await walk(1900)
	await open("res://worlds/books/yesterday/yesterday.tscn", Vector2(2800, 590))
	await walk(3900)
	await frames(30)
	quit()
