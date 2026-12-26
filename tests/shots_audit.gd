extends SceneTree
## Stills along a whole book or the library, for checking where things stand:
## AUDIT=book1|book2 SHOTS=/dir xvfb-run ... godot --path . --rendering-driver opengl3 -s tests/shots_audit.gd

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("Settings").change("language", "ar")
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://shots_audit.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	var which := OS.get_environment("AUDIT")
	var scene := "res://worlds/books/stopped_clocks/stopped_clocks.tscn" if which == "book1" else "res://worlds/books/yesterday/yesterday.tscn"
	for b in [&"wing1_book1", &"wing1_book2"]:
		PM.set_event(b, "arrived", true)
	var W: Node = load(scene).instantiate()
	root.add_child(W)
	var w: Node2D = W.get_node("Wanderer")
	w.set_physics_process(false)
	var out := OS.get_environment("SHOTS")
	var x := 400.0
	var n := 0
	while x < float(W.width):
		w.global_position = Vector2(x, 560)
		W.get_node("Wanderer/Camera").reset_smoothing()
		await frames(12)
		root.get_viewport().get_texture().get_image().save_png(out + "/%s_%02d.png" % [which, n])
		x += 1100.0
		n += 1
	quit()
