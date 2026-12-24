extends SceneTree
## Records slashing one way, then turning mid-run of slashes, for the before/after video.
## xvfb-run ... godot --path . --write-movie out.avi --fixed-fps 60 -s tests/demo_turn.gd

var w: CharacterBody2D
var label: Label

func _init() -> void:
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func say(t: String) -> void:
	label.text = t

func slash(n: int, gap := 12) -> void:
	for k in n:
		Input.action_press("attack")
		await frames(2)
		Input.action_release("attack")
		await frames(gap)

func _run() -> void:
	root.get_node("ProgressManager").save_path = "user://demo_turn.json"
	root.get_node("ProgressManager").reset()
	change_scene_to_file("res://scenes/main.tscn")
	await frames(30)
	var world := current_scene
	if world.has_method("current_world") or world.get_node_or_null("Wanderer") == null:
		world = root.get_node("SceneManager").current_world()
	w = world.get_node("Wanderer")
	var dlg := world.get_node_or_null("UI/DialogueBox")
	var layer := CanvasLayer.new()
	layer.layer = 10
	label = Label.new()
	label.add_theme_font_override("font", load("res://resources/fonts/Amiri-Bold.ttf"))
	label.add_theme_font_size_override("font_size", 40)
	label.position = Vector2(470, 90)
	layer.add_child(label)
	world.add_child(layer)
	w.global_position = Vector2(3300, 618)
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(60)
	for round in 2:
		say("ضربات لليمين")
		Input.action_press("move_right")
		await frames(3)
		Input.action_release("move_right")
		await slash(4)
		say("ظل يضرب، وحوّل لليسار")
		Input.action_press("move_left")
		await frames(1)
		await slash(5)
		Input.action_release("move_left")
		say("حوّل لليمين وهو يضرب")
		Input.action_press("move_right")
		await frames(1)
		await slash(5)
		Input.action_release("move_right")
		say("")
		await frames(50)
	quit()
