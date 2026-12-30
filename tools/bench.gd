extends SceneTree
## The game's meter: stands him at every place of every world and writes down what a frame costs there.
## Without a screen it times the scripts; with one it counts what is drawn. See docs/PERFORMANCE.md.
##   godot --headless --fixed-fps 60 -s tools/bench.gd
##   PART=0/4 godot --rendering-driver opengl3 --resolution 1600x720 --fixed-fps 60 -s tools/bench.gd
## ONLY=<book id or library> for one world.

const SETTLE := 40
const FRAMES := 90
var drawn := DisplayServer.get_name() != "headless"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	Engine.max_fps = 0
	var pm := root.get_node("ProgressManager")
	pm.save_path = "user://bench.json"
	pm.reset()
	var sm := root.get_node("SceneManager")
	var host := Node.new()
	root.add_child(host)
	sm.set_host(host)
	var worlds := [["library", "res://worlds/library_heart/library_heart.tscn", null]]
	for d in root.get_node("BookManager").catalogue.all_books():
		if d.wing_id > 0:
			worlds.append([String(d.id), d.world_scene, d])
	worlds.append(["index_keeper", "res://worlds/books/index_keeper/index_keeper.tscn", null])
	var part := OS.get_environment("PART").split("/")
	var only := OS.get_environment("ONLY")
	print("world,x,load_ms,frame_avg,frame_p95,frame_worst,physics_avg,calls,items,tris,tex_mb,static_mb,nodes,pixels_ms")
	for n in worlds.size():
		var w: Array = worlds[n]
		if part.size() == 2 and n % int(part[1]) != int(part[0]):
			continue
		if only != "" and w[0] != only:
			continue
		RenderingServer.render_loop_enabled = false
		root.get_node("WorldManager").current_book = w[2]
		var t := Time.get_ticks_usec()
		await sm.goto(w[1], false)
		var loading := (Time.get_ticks_usec() - t) / 1000.0
		var world: Node = sm.current_world()
		var he: Node2D = world.get_node_or_null("Wanderer")
		var spots := [he.global_position]
		if world.has_method("stations"):
			for s in world.stations():
				spots.append(s[0] + Vector2(260, 0))
		elif w[0] == "library":
			spots += [Vector2(1500, 58), Vector2(3400, 598), Vector2(5600, 598)]
		for at: Vector2 in spots:
			while world.has_node("UI/DialogueBox") and world.get_node("UI/DialogueBox").is_open():
				world.get_node("UI/DialogueBox").advance()
			he.global_position = at
			he.velocity = Vector2.ZERO
			he.reset_physics_interpolation()
			he.get_node("Camera").reset_smoothing()
			for i in SETTLE:
				await process_frame
			var times := PackedFloat32Array()
			var physics := 0.0
			var last := Time.get_ticks_usec()
			for i in FRAMES:
				await process_frame
				var now := Time.get_ticks_usec()
				times.append((now - last) / 1000.0)
				last = now
				physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			times.sort()
			var sum := 0.0
			for x in times:
				sum += x
			var pixels := 0.0
			if drawn:
				RenderingServer.render_loop_enabled = true
				for i in 3:
					await process_frame
				paused = true
				await process_frame
				var small := INF
				for i in 3:                 # one still frame drawn whole and waited for: what its pixels cost
					var from := Time.get_ticks_usec()
					RenderingServer.force_draw(false)
					root.get_texture().get_image()
					small = minf(small, (Time.get_ticks_usec() - from) / 1000.0)
				pixels = small
				paused = false
				RenderingServer.render_loop_enabled = false
			print("%s,%d,%.0f,%.2f,%.2f,%.2f,%.2f,%d,%d,%d,%.0f,%.0f,%d,%.1f" % [w[0], at.x, loading, sum / FRAMES, times[int(FRAMES * 0.95)], times[-1], physics / FRAMES,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), pixels])
		root.get_node("WorldManager").current_book = null
	quit()
