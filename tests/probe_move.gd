extends SceneTree
## Measures the Wanderer's movement in the library and prints the numbers (changes nothing):
## godot --headless --path . -s tests/probe_move.gd

var w: CharacterBody2D
var out := "/tmp/probe"

func _init() -> void:
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func mon() -> String:
	return "static %.0f MB, textures %.0f MB, video %.0f MB, objects %d, nodes %d, draw calls %d" % [
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6,
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]

func frame_times(n: int) -> String:
	var ts: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		ts.append((now - last) / 1000.0)
		last = now
	ts.sort()
	var sum := 0.0
	for t in ts:
		sum += t
	return "mean %.1f ms, p95 %.1f ms, worst %.1f ms" % [sum / ts.size(), ts[int(ts.size() * 0.95)], ts[-1]]

func shot(name: String) -> void:
	await frames(40)
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])

func place(p: Vector2) -> void:
	for a in ["move_left", "move_right", "jump", "attack"]:
		Input.action_release(a)
	w.global_position = p
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(30)

func movement(at: Vector2) -> void:
	await place(at)
	Input.action_press("move_right")
	var n := 0
	while w.velocity.x < 239.0 and n < 120:
		await frames(1)
		n += 1
	print("MOVE frames to full run speed: ", n)
	await frames(40)
	Input.action_release("move_right")
	var x0 := w.global_position.x
	n = 0
	while absf(w.velocity.x) > 1.0 and n < 120:
		await frames(1)
		n += 1
	print("MOVE stop after release: %d frames, slides %.1f px" % [n, w.global_position.x - x0])
	await place(at)
	Input.action_press("move_right")
	await frames(40)
	Input.action_release("move_right")
	Input.action_press("move_left")
	n = 0
	var flip := -1
	while w.velocity.x > -239.0 and n < 120:
		await frames(1)
		n += 1
		if flip < 0 and w.facing == -1:
			flip = n
	Input.action_release("move_left")
	print("MOVE turn round at full run: faces back after %d frames, full speed back after %d" % [flip, n])
	# standing full jump
	await place(at)
	var y0 := w.global_position.y
	Input.action_press("jump")
	var top := y0
	n = 0
	await frames(2)
	while not w.is_on_floor() and n < 200:
		await frames(1)
		n += 1
		top = minf(top, w.global_position.y)
	Input.action_release("jump")
	print("MOVE full jump: apex %.0f px, %d frames in the air" % [y0 - top, n])
	await place(at)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	top = y0
	n = 0
	while not w.is_on_floor() and n < 200:
		await frames(1)
		n += 1
		top = minf(top, w.global_position.y)
	print("MOVE tap jump: apex %.0f px, %d frames in the air" % [y0 - top, n])
	# running jump distance
	await place(at)
	Input.action_press("move_right")
	await frames(30)
	var xs := w.global_position.x
	Input.action_press("jump")
	await frames(2)
	n = 0
	while not w.is_on_floor() and n < 200:
		await frames(1)
		n += 1
	Input.action_release("jump")
	print("MOVE running full jump covers %.0f px" % (w.global_position.x - xs))
	# letting go of the stick in the air
	await place(at)
	Input.action_press("move_right")
	await frames(30)
	Input.action_press("jump")
	await frames(10)
	Input.action_release("move_right")
	xs = w.global_position.x
	while not w.is_on_floor():
		await frames(1)
	Input.action_release("jump")
	print("MOVE drift after letting go in the air: %.0f px" % (w.global_position.x - xs))
	await frames(5)
	x0 = w.global_position.x
	n = 0
	while absf(w.velocity.x) > 1.0 and n < 60:
		await frames(1)
		n += 1
	print("MOVE slide after landing with no input: %.1f px" % (w.global_position.x - x0))
	Input.action_release("move_right")
	# a fall from a height: how long the landing holds him still
	await place(at)
	w.global_position = at + Vector2(0, -260)
	w.reset_physics_interpolation()
	n = 0
	while w.state != 5 and n < 120:   # State.LAND
		await frames(1)
		n += 1
	n = 0
	while w.state == 5 and n < 60:
		await frames(1)
		n += 1
	print("MOVE landing from 260 px holds him %d frames with no input" % n)

func air_turn(at: Vector2) -> void:
	# running jump, then the stick held the other way: how soon he heads back
	await place(at)
	Input.action_press("move_right")
	await frames(30)
	Input.action_press("jump")
	await frames(8)
	Input.action_release("move_right")
	Input.action_press("move_left")
	var n := 0
	while w.velocity.x > 0.0 and n < 60:
		await frames(1)
		n += 1
	print("MOVE air turn: heading back after %d frames" % n)
	Input.action_release("move_left")
	Input.action_release("jump")

func _run() -> void:
	var pm := root.get_node("ProgressManager")
	pm.save_path = "user://probe.json"
	pm.reset()
	change_scene_to_file("res://scenes/main.tscn")
	var sm := root.get_node("SceneManager")
	var world: Node = null
	for i in 600:
		await process_frame
		world = sm.current_world()
		if world and world.get_node_or_null("Wanderer"):
			break
	w = world.get_node("Wanderer")
	await frames(120)
	await movement(Vector2(3500, 618))
	await air_turn(Vector2(3500, 618))
	quit()
