extends SceneTree
## Stills of the three steps of help, in the market of Yesterday: SHOTS=/dir xvfb-run ... -s tests/shots_hints.gd

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("Settings").change("language", "ar")
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://shots_hints.json"
	PM.reset()
	for k in ["door", "dust", "letter"]:
		PM.mark(&"wing1_book2", "puzzles", k)
	for e in ["arrived", "door", "letter", "order"]:
		PM.set_event(&"wing1_book2", e, true)
	var W: Node = load("res://worlds/books/yesterday/yesterday.tscn").instantiate()
	root.add_child(W)
	var w: Node2D = W.get_node("Wanderer")
	for i in 10:
		await process_frame
	w.global_position = Vector2(3400, 598)
	w.reset_physics_interpolation()
	(w.get_node("Camera") as Camera2D).reset_smoothing()
	var out := OS.get_environment("SHOTS")
	for step in [0, 1, 2, 3]:
		W.waited[3] = [0.0, W.HINT_AFTER * 0.5 + 1.0, W.HINT_AFTER + 1.0, W.HINT_AFTER * 2.0 + 1.0][step]
		for i in 45:
			await process_frame
		get_root().get_viewport().get_texture().get_image().save_png(out + "/hint_%d.png" % step)
	quit()
