extends SceneTree
## Stills of book 2's seven places, for review: xvfb-run ... godot --path . --rendering-driver opengl3 -s tests/shots_book2.gd

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("Settings").change("language", "ar")
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://shots_book2.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	PM.set_event(&"wing1_book2", "arrived", true)
	PM.mark(&"wing1_book2", "puzzles", "door")
	var W: Node = load("res://worlds/books/yesterday/yesterday.tscn").instantiate()
	root.add_child(W)
	var w: Node2D = W.get_node("Wanderer")
	var out := OS.get_environment("SHOTS")
	var spots := [[560.0, 598.0, "1_door"], [1250.0, 598.0, "2_dust"], [1750.0, 598.0, "2b_dust_far"], [2700.0, 598.0, "3_house"],
		[3900.0, 598.0, "4_market"], [4830.0, 598.0, "5_corridor"], [5240.0, 598.0, "5b_corridor"], [5600.0, 598.0, "5c_corridor"], [5850.0, 598.0, "5d_steps"], [6250.0, 598.0, "5e_steps"], [6950.0, 598.0, "6_cracks"], [8450.0, 598.0, "7_record"]]
	for s in spots:
		w.global_position = Vector2(s[0], s[1])
		w.reset_physics_interpolation()
		W.get_node("Wanderer/Camera").reset_smoothing()
		await frames(70)
		root.get_viewport().get_texture().get_image().save_png(out + "/" + s[2] + ".png")
	quit()
