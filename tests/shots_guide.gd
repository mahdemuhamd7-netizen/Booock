extends SceneTree
## Stills of the how-to-play pages and the reworked clock puzzles of book 1:
## LANG=ar|en SHOTS=/dir xvfb-run ... godot --path . --rendering-driver opengl3 -s tests/shots_guide.gd

var W: Node
var w: Node2D

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func shot(name: String) -> void:
	await frames(8)
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/" + name + ".png")

func at(x: float, y := 560.0) -> void:
	w.global_position = Vector2(x, y)
	W.get_node("Wanderer/Camera").reset_smoothing()
	await frames(12)

func _run() -> void:
	var lang := OS.get_environment("LANG_SHOT")
	root.get_node("Settings").change("language", lang if lang != "" else "ar")
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://shots_guide.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	PM.set_event(&"wing1_book1", "arrived", true)
	W = load("res://worlds/books/stopped_clocks/stopped_clocks.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(5)
	await at(505, 598)
	await shot("guide_gate_page")
	W.get_node("GuideGate").use(w)
	await frames(90)
	await shot("guide_gate_read")
	W.get_node("UI/DialogueBox").advance()
	W.get_node("UI/DialogueBox").advance()
	await frames(90)
	await shot("guide_gate_read2")
	for k in 6:
		W.get_node("UI/DialogueBox").advance()
	await frames(30)
	await at(1640, 598)
	W.get_node("GuidePuzzles").use(w)
	await frames(120)
	await shot("guide_puzzles_read")
	for k in 10:
		W.get_node("UI/DialogueBox").advance()
	await frames(30)
	# the court's clock and its mirrored shadow, with the bird
	w.set_physics_process(false)
	await at(2150, 560)
	await shot("shadow_clock_mirrored")
	# the bells of the moments, with the townsfolk's signs
	PM.mark(&"wing1_book1", "puzzles", "clock_moments")
	var bells: Node = W.get_node("Bells")
	bells.turn = 4    # Turn.MOMENTS
	await at(bells.global_position.x, 560)
	await shot("moment_bells_signs")
	quit()
