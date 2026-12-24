extends SceneTree
## Records running jumps where the stick is let go in the air, with a mark where it was let go and where
## he lands, for the before/after video.
## xvfb-run ... godot --path . --write-movie out.avi --fixed-fps 60 -s tests/demo_drift.gd

var w: CharacterBody2D
var label: Label
var world: Node

func _init() -> void:
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func mark(x: float, col: Color) -> void:
	var l := Line2D.new()
	l.width = 4.0
	l.default_color = col
	l.points = PackedVector2Array([Vector2(x, w.global_position.y - 150), Vector2(x, w.global_position.y + 4)])
	world.add_child(l)

func jump_and_let_go(push_back: bool) -> void:
	Input.action_press("move_right")
	await frames(30)
	Input.action_press("jump")
	await frames(10)
	Input.action_release("move_right")
	mark(w.global_position.x, Color(1, 0.8, 0.3))
	if push_back:
		Input.action_press("move_left")
	while not w.is_on_floor():
		await frames(1)
	Input.action_release("jump")
	Input.action_release("move_left")
	await frames(2)
	mark(w.global_position.x, Color(0.5, 0.8, 1.0))
	await frames(50)

func _run() -> void:
	root.get_node("ProgressManager").save_path = "user://demo_drift.json"
	root.get_node("ProgressManager").reset()
	change_scene_to_file("res://scenes/main.tscn")
	await frames(30)
	world = root.get_node("SceneManager").current_world()
	w = world.get_node("Wanderer")
	var layer := CanvasLayer.new()
	layer.layer = 10
	label = Label.new()
	label.add_theme_font_override("font", load("res://resources/fonts/text_bold.tres"))
	label.add_theme_font_size_override("font_size", 38)
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.position = Vector2(380, 110)
	label.text = "يركض، يقفز، ويترك الدائرة بالهوا"
	layer.add_child(label)
	world.add_child(layer)
	w.global_position = Vector2(3200, 618)
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(60)
	for i in 3:
		await jump_and_let_go(false)
	label.text = "يقفز ويدفع لورا بالهوا"
	await frames(30)
	for i in 2:
		await jump_and_let_go(true)
	await frames(30)
	quit()
