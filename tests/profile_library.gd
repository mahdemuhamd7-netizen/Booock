extends Node
## Measures how heavy the library is to draw and run at a few places: -- --profile-library
## Prints, for each place, the average and worst frame time and the draw cost.

const SPOTS := [
	["start", Vector2(3500, 618)], ["index", Vector2(4200, 618)], ["upper_gallery", Vector2(3300, 58)],
	["top_bridge", Vector2(4200, -502)], ["wing1", Vector2(2000, 58)], ["wing2", Vector2(1500, 618)],
	["archive", Vector2(3800, 1178)], ["deep", Vector2(5150, 1738)], ["wing5", Vector2(6400, 618)],
]

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_run.call_deferred()

func _strip(lib: Node) -> void:
	var args := OS.get_cmdline_user_args()
	for n in lib.find_children("*", "PointLight2D", true, false):
		if "--prof-nolights" in args:
			n.enabled = false
	if "--prof-nobackdrop" in args:
		for k in ["Far", "Mid", "Near"]:
			lib.get_node(k).visible = false
	if "--prof-noparticles" in args:
		lib.get_node("Dust").emitting = false
		lib.get_node("Dust").visible = false
		lib.get_node("Pages").visible = false
	if "--prof-noroom" in args:
		for c in lib.get_node("Room").get_children():
			if c.name.begins_with("Tile"):
				c.visible = false
	if "--prof-unlitback" in args:
		for k in ["Far", "Mid", "Near"]:
			lib.get_node(k + "/Layer").light_mask = 2
	if "--prof-nograde" in args:
		for g in lib.get_children():
			if g is CanvasLayer and g.name != "UI":
				g.visible = false
	if "--prof-noastral" in args:
		lib.get_node("Room/AstralIndex").visible = false
	if "--prof-noshaftfx" in args:
		lib.get_node("Shafts").material = null
	if "--prof-nofar" in args:
		lib.get_node("Far").visible = false
	if "--prof-nomid" in args:
		lib.get_node("Mid").visible = false
	if "--prof-nonear" in args:
		lib.get_node("Near").visible = false
	if "--prof-nowings" in args:
		for w in lib.get_node("Room").wings.values():
			w.visible = false
	if "--prof-nomod" in args:
		lib.get_node("Dark").visible = false

func _run() -> void:
	var lib := SceneManager.current_world()
	_strip(lib)
	var w: CharacterBody2D = lib.get_node("Wanderer")
	var cam: Camera2D = w.get_node("Camera")
	print("PROFILE spot | avg ms | worst ms | draw calls | primitives | objects | script ms | physics ms")
	var total := 0.0
	for s in SPOTS:
		w.global_position = s[1]
		w.velocity = Vector2.ZERO
		w.reset_physics_interpolation()
		cam.reset_smoothing()
		for i in 60:
			await get_tree().process_frame
		var proc := 0.0
		var phys := 0.0
		var times: Array[float] = []
		var t0 := Time.get_ticks_usec()
		for i in 120:
			await get_tree().process_frame
			var t1 := Time.get_ticks_usec()
			times.append((t1 - t0) / 1000.0)
			proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			t0 = t1
		var avg := 0.0
		var worst := 0.0
		for t in times:
			avg += t
			worst = maxf(worst, t)
		avg /= times.size()
		total += avg
		print("PROFILE %s | %.2f | %.2f | %d | %d | %d | %.2f | %.2f" % [s[0], avg, worst,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), proc / 120.0, phys / 120.0])
	print("PROFILE mean | %.2f" % (total / SPOTS.size()))
	get_tree().quit()
