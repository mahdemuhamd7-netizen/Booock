extends SceneTree
## Coming back to a book left halfway, and the save file when things go wrong.
## godot --headless --path . --fixed-fps 60 -s tests/test_resume.gd

var fails := 0
var passes := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
		print("PASS ", what)
	else:
		fails += 1
		printerr("FAIL ", what)

func write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _run() -> void:
	var PM := root.get_node("ProgressManager")
	PM.save_path = "user://test_resume.json"
	_save(PM)
	for data in root.get_node("BookManager").catalogue.all_books():
		if data.wing_id > 0:
			await _book(PM, data)
	print("\n%d passed, %d failed" % [passes, fails])
	quit(1 if fails else 0)

func _save(PM: Node) -> void:
	for end in ["", ".bak", ".broken"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path + end))
	PM.reset()
	PM.mark(&"wing1_book1", "puzzles", "clock_gate")
	check(PM.load_game() and PM.has(&"wing1_book1", "puzzles", "clock_gate"), "a save is read back")
	write(PM.save_path, '{"books": {"wing1_bo')
	check(PM.load_game() and PM.has(&"wing1_book1", "puzzles", "clock_gate"), "a save cut short: the one before it is used")
	check(FileAccess.file_exists(PM.save_path + ".broken"), "and the broken one is kept aside")
	write(PM.save_path, '{"books": {"wing1_book1": {"puzzles": 3, "items": ["a"], "events": null}, "wing1_book2": 7}, "library": {"wings": "x", "started": true}, "abilities": null}')
	check(PM.load_game(), "a save with wrong entries still opens")
	check(PM.book(&"wing1_book1").puzzles == [] and PM.has(&"wing1_book1", "items", "a") and PM.book(&"wing1_book2").events == {}, "its wrong entries are left out and the rest kept")
	check(PM.library.wings == [] and PM.has_journey() and PM.abilities == [], "in the library too")

func _book(PM: Node, data: Resource) -> void:
	var scene: PackedScene = load(data.world_scene)
	var k := 1
	var all := []
	var bad := []
	while k == 1 or k < all.size():
		PM.reset()
		PM.abilities.assign(["time_stop", "dash"])
		if k > 1:
			for i in k:
				PM.mark(data.id, "puzzles", all[i][1])
		var W: Node = scene.instantiate()
		root.add_child(W)
		if k == 1:
			all = W.stations()
			W.free()
			PM.mark(data.id, "puzzles", all[0][1])
			W = scene.instantiate()
			root.add_child(W)
		var w: CharacterBody2D = W.get_node("Wanderer")
		W.resume()
		for i in 40:
			await physics_frame
		var at: Vector2 = all[k][0]
		if not w.is_on_floor() or w.global_position.distance_to(at) > 12.0 or w.test_move(w.global_transform, Vector2(0, -4)):
			bad.append("%d: %s, not %s" % [k, w.global_position, at])
		W.queue_free()
		await process_frame
		k += 1
	check(all.size() >= 7 and bad.is_empty(), "%s: he comes back to the first of its %d places not yet settled %s" % [data.id, all.size(), bad])
	# finished: from the door, as a new visit
	PM.book(data.id).completed = true
	var W2: Node = scene.instantiate()
	root.add_child(W2)
	var door: Vector2 = W2.get_node("Wanderer").global_position
	W2.resume()
	check(W2.get_node("Wanderer").global_position == door, "%s: once finished it opens at its door" % data.id)
	W2.queue_free()
	await process_frame
