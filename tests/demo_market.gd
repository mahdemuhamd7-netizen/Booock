extends SceneTree
## Records yesterday's market played through: the footprints and his trace on the light plate, a way of
## ink over the pit while time is held, the crate sent back onto the heavy plate, and the gate:
## xvfb-run ... godot --path . --write-movie out.avi --fixed-fps 30 -s tests/demo_market.gd

var W: Node
var w: CharacterBody2D
var m: Node
var o: Vector2

func _initialize() -> void:
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func press(action: String, hold := 2) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)
	await frames(2)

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

func until(cond: Callable, limit := 900) -> void:
	for i in limit:
		if cond.call():
			return
		await physics_frame

func read() -> void:
	await press("interact")
	var box: Node = W.get_node("UI/DialogueBox")
	await frames(20)
	for i in 10:
		if not box.is_open():
			break
		await frames(75)
		box.advance()
		await frames(6)
	await frames(30)

func _run() -> void:
	root.get_node("Settings").change("language", "ar")
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://demo_market.json"
	PM.reset()
	PM.abilities.append("time_stop")
	PM.set_event(&"wing1_book2", "arrived", true)
	for k in ["door", "dust", "letter"]:
		PM.mark(&"wing1_book2", "puzzles", k)
	W = load("res://worlds/books/yesterday/yesterday.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	m = W.get_node("Market")
	o = m.global_position
	await frames(5)
	w.global_position = o + Vector2(20, -10)
	w.reset_physics_interpolation()
	(w.get_node("Camera") as Camera2D).reset_smoothing()
	await frames(40)
	await walk(o.x + 46.0)
	await read()
	await walk(o.x + m.PLATE_A.x)
	await frames(60)
	await walk(o.x + 170.0)
	await frames(10)
	await press("interact")
	await until(func(): return m.echo_t > 0.5 and m.plate_a_pressed(), 600)
	await frames(40)
	await walk(o.x + 470.0)
	await read()
	await walk(o.x + m.PIT_X.x - 14.0)
	await frames(20)
	await press("time_stop")
	await frames(10)
	for step in 4:
		if w.global_position.x > o.x + m.PIT_X.y + 4.0:
			break
		Input.action_press("move_right")
		Input.action_press("jump")
		await until(func(): return not w.is_on_floor(), 30)
		await until(func(): return w.velocity.y > 60.0, 90)
		Input.action_release("jump")
		if w.global_position.x < o.x + m.PIT_X.y + 4.0:
			Input.action_press("move_down")
			await press("attack")
			Input.action_release("move_down")
		await until(func(): return w.is_on_floor(), 90)
		Input.action_release("move_right")
		await frames(2)
	await frames(30)
	await walk(o.x + m.PLATE_B.x)
	await frames(30)
	await walk(o.x + 915.0)
	await frames(10)
	await press("interact")
	await until(func(): return m.crate_u >= 1.0, 400)
	await until(func(): return m.lift > 0.95, 300)
	await frames(30)
	await walk(o.x + 930.0)
	Input.action_press("move_right")
	Input.action_press("jump")
	await frames(30)
	Input.action_release("jump")
	await until(func(): return w.global_position.x > o.x + 1180.0, 200)
	Input.action_release("move_right")
	await frames(60)
	quit()
