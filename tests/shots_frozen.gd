extends SceneTree
## Pictures of the Frozen Clocks world at each of its places.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/shots_frozen.gd -- out_dir [solved]

const SPOTS := [["gate", Vector2(300, 598)], ["square", Vector2(1100, 598)], ["roofs", Vector2(1850, 370)],
	["street_door", Vector2(2280, 598)], ["clock_room", Vector2(2750, 598)], ["gallery", Vector2(3100, 448)],
	["bridge", Vector2(3360, 598)], ["canal", Vector2(3700, 818)], ["gears", Vector2(4200, 818)],
	["tower", Vector2(4560, 598)], ["tower_mid", Vector2(4700, 298)], ["bells", Vector2(4620, -322)], ["chamber", Vector2(4800, -562)]]

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/fc_shots"
	DirAccess.make_dir_recursive_absolute(out)
	var pm := root.get_node("ProgressManager")
	pm.save_path = "user://shots_save.json"
	pm.reset()
	pm.book(&"wing1_book1").events["arrived"] = true
	if args.has("solved"):
		for k in ["moment_1", "moment_2", "moment_3", "street_door", "bridge", "bells"]:
			pm.book(&"wing1_book1").puzzles.append(k)
	change_scene_to_file("res://worlds/books/frozen_clocks/frozen_clocks.tscn")
	for i in 30:
		await process_frame
	var only := OS.get_environment("SHOTS_ONLY").split(",", false)
	for s in SPOTS:
		if only.size() > 0 and not s[0] in only:
			continue
		var w := current_scene.get_node("Wanderer") as CharacterBody2D
		w.global_position = s[1]
		w.velocity = Vector2.ZERO
		w.reset_physics_interpolation()
		var cam := w.get_node("Camera") as Camera2D
		cam.reset_smoothing()
		for i in 50:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
	quit()
