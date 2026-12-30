extends SceneTree
## Saves written by builds players already have (tests/saves/, named by build) go on in this one: nothing in them is lost,
## every puzzle they call solved is still a puzzle of its book and stands solved, and the wings are open that were earned.
## `half` is in the middle of the ninth book or the tenth, `whole` has all eighteen behind it.
## godot --headless --path . --fixed-fps 60 -s tests/test_old_saves.gd

class Ears extends Logger:
	var heard: Array[String] = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		heard.append("%s:%d %s: %s %s" % [file, line, function, code, rationale])

var passed := 0
var failed := 0
var ears := Ears.new()

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("PASS " if ok else "FAIL ", what)

func lost(old: Variant, now: Variant, at := "") -> Array:
	var gone := []
	if old is Dictionary and now is Dictionary:
		for k in old:
			gone += lost(old[k], now[k], at + "/" + k) if now.has(k) else [at + "/" + k]
	elif old != now:
		gone.append(at)
	return gone

func _run() -> void:
	OS.add_logger(ears)
	var here: String = get_script().resource_path.get_base_dir()      # the exported game is given this test from outside
	for f in DirAccess.get_files_at(here + "/saves"):
		if f.ends_with(".json"):
			await _one(here + "/saves/" + f, f.get_basename())
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed or passed < 20 else 0)

func _one(file: String, name: String) -> void:
	var PM := root.get_node("ProgressManager")
	var WM := root.get_node("WorldManager")
	var LM := root.get_node("LibraryManager")
	var BM := root.get_node("BookManager")
	var SM := root.get_node("SceneManager")
	PM.save_path = "user://test_old_saves.json"
	for end in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path + end))
	var text := FileAccess.get_file_as_string(file)
	var mine := FileAccess.open(PM.save_path, FileAccess.WRITE)
	mine.store_string(text)
	mine.close()
	var old: Dictionary = JSON.parse_string(text)
	check(PM.load_game() and PM.has_journey() and lost(old.books, PM.books) + lost(old.library, PM.library) == [], "%s: opened, nothing in it lost" % name)
	check(PM.save_game() and PM.load_game() and lost(old.books, PM.books) == [], "%s: written anew, and still whole" % name)
	var strange := []
	var unsolved := []
	var solved := 0
	for data: BookData in BM.catalogue_order():
		var had: Array = old.books.get(String(data.id), {}).get("puzzles", [])
		WM.current_book = null
		var w: Node = load(data.world_scene).instantiate()
		root.add_child(w)
		for i in 5:
			await physics_frame
		var rooms := w.find_children("*", "", true, false).filter(func(c): return "key" in c and c.has_method("is_solved"))
		var keys: Array = rooms.map(func(c): return c.key) + w.stations().map(func(s): return s[1])
		strange += had.filter(func(k): return not k in keys)
		unsolved += rooms.filter(func(c): return c.key in had and not c.is_solved()).map(func(c): return c.key)
		solved += had.size()
		w.free()
	check(solved > 20 and strange.is_empty(), "%s: its %d solved puzzles are all still there %s" % [name, solved, strange])
	check(unsolved.is_empty(), "%s: and stand solved %s" % [name, unsolved])
	var done: int = BM.catalogue_order().filter(func(b): return PM.book(b.id).completed).size()
	check(range(1, 7).filter(LM.wing_open) == range(1, mini(done / 3 + 1, 6) + 1), "%s: %d books ended, the wings open are the earned ones" % [name, done])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	check(SM.current_world() != null and SM.current_world().has_node("Wanderer"), "%s: he stands in the library" % name)
	main.free()
	await process_frame
	check(ears.heard.is_empty(), "%s: no error and no warning %s" % [name, ears.heard.slice(0, 3)])
	ears.heard.clear()
