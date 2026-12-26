extends SceneTree
## Records a walk for reviewing the look: the library's round hall, then book 1's street, square and tower.
## xvfb-run ... godot --path . --write-movie out.avi --fixed-fps 60 -s tests/demo_look.gd

var w: CharacterBody2D

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func walk(x: float, limit := 900) -> void:
	var act := "move_right" if x > w.global_position.x else "move_left"
	var dir := signf(x - w.global_position.x)
	Input.action_press(act)
	for i in limit:
		await physics_frame
		if (x - w.global_position.x) * dir <= 0.0:
			break
	Input.action_release(act)
	await frames(10)

func hop() -> void:
	Input.action_press("jump")
	await frames(20)
	Input.action_release("jump")
	await frames(40)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("Settings").change("language", "ar")
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://demo_look.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	var L: Node = load("res://worlds/library_heart/library_heart.tscn").instantiate()
	root.add_child(L)
	w = L.get_node("Wanderer")
	await frames(60)
	await walk(3380)
	await hop()
	await walk(3900)
	await frames(60)
	await walk(3500)
	L.queue_free()
	await frames(4)
	for k in ["clock_gate", "clock_shadow", "moment_1", "moment_2", "moment_3", "clock_moments", "bridge", "street_door", "wall_beams"]:
		PM.mark(&"wing1_book1", "puzzles", k)
	PM.set_event(&"wing1_book1", "arrived", true)
	var W: Node = load("res://worlds/books/stopped_clocks/stopped_clocks.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	for seg in [[6200.0, 6950.0], [8620.0, 9300.0], [11180.0, 11650.0]]:
		w.global_position = Vector2(seg[0], 598)
		w.reset_physics_interpolation()
		await frames(30)
		await walk(seg[1])
		await hop()
		await frames(30)
	quit()
