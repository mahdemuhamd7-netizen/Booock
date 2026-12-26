extends SceneTree
## Frame cost of a book with its air on or off: PROBE=book1|book2 [NO_ATMOS=1] xvfb-run ... -s tests/perf_probe.gd

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://perf_probe.json"
	PM.reset()
	for b in [&"wing1_book1", &"wing1_book2"]:
		PM.set_event(b, "arrived", true)
	var path := "res://worlds/books/stopped_clocks/stopped_clocks.tscn" if OS.get_environment("PROBE") == "book1" else "res://worlds/books/yesterday/yesterday.tscn"
	var W: Node = load(path).instantiate()
	root.add_child(W)
	var w: Node2D = W.get_node("Wanderer")
	for i in 60:
		await process_frame
	var proc := 0.0
	var draws := 0.0
	var prims := 0.0
	var n := 0
	for x in [600.0, 2200.0, 3800.0, 6000.0]:
		w.global_position = Vector2(x, 590)
		for i in 40:
			await process_frame
			if i > 10:
				proc += Performance.get_monitor(Performance.TIME_PROCESS)
				draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
				prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
				n += 1
	print("PROBE process_ms=%.3f draw_calls=%.0f primitives=%.0f objects=%d" % [proc / n * 1000.0, draws / n, prims / n, Performance.get_monitor(Performance.OBJECT_COUNT)])
	quit()
