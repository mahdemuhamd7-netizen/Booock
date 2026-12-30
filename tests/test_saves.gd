extends SceneTree
## What is kept and what it opens: a whole save written and read back, saves that go wrong, which wing opens after which
## books, when the dash is his, and the three endings through a shut game.
## godot --headless --path . --fixed-fps 60 -s tests/test_saves.gd

const LAST := &"wing6_book3"
var passed := 0
var failed := 0
var PM: Node
var BM: Node
var LM: Node
var AM: Node
var SM: Node
var WM: Node

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS " if ok else "FAIL ", what)

func _run() -> void:
	PM = root.get_node("ProgressManager")
	BM = root.get_node("BookManager")
	LM = root.get_node("LibraryManager")
	AM = root.get_node("AbilityManager")
	SM = root.get_node("SceneManager")
	WM = root.get_node("WorldManager")
	PM.save_path = "user://test_saves.json"
	wipe()
	_whole()
	_wrong()
	_wings()
	_dash()
	await _endings()
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

func wipe() -> void:
	for end in ["", ".bak", ".broken", ".tmp"]:
		if FileAccess.file_exists(PM.save_path + end):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path + end))
	PM.reset()

## the same state as the file can hold it: JSON has one kind of number
func words() -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify([PM.books, PM.library, PM.location, PM.abilities])), "", true)

func _whole() -> void:
	for d in BM.catalogue_order():
		var b: Dictionary = PM.book(d.id)
		b.entered = true
		b.unlocked = true
		b.completed = d.wing_id < 3
		b.secs = 61.5 + d.wing_id
		b.return_point = [10.0, 20.0]
		PM.mark(d.id, "areas", "%s_a" % d.id)
		PM.mark(d.id, "puzzles", "%s_p" % d.id)
		PM.mark(d.id, "items", "%s_i" % d.id)
		PM.set_event(d.id, "seen", true)
	PM.begin_journey()
	LM.break_seal(2)
	LM.visit_area("hall")
	LM.find("attic")
	LM.set_return(&"wing2_book1", Vector2(123, 456))
	PM.abilities.assign(["time_stop"])
	PM.location = "wing2_book1"
	check(PM.save_game(), "a journey through all 18 books is saved")
	var was := words()
	PM.reset()
	check(words() != was and PM.load_game(), "forgotten, then read from the file")
	check(words() == was, "every word of it is as it was")
	for d in BM.catalogue_order():
		check([["areas", "a"], ["puzzles", "p"], ["items", "i"]].all(func(l): return PM.has(d.id, l[0], "%s_%s" % [d.id, l[1]])) and PM.book(d.id).completed == (d.wing_id < 3) and is_equal_approx(PM.book(d.id).times["%s_p" % d.id], 61.5 + d.wing_id), "%s: its places, puzzles, pages, end and clock are its own" % d.id)
	check(LM.return_position() == Vector2(123, 456) and LM.seal_broken(2) and LM.found("attic") and AM.has(&"time_stop"), "and the library's")
	PM.mark(&"wing1_book1", "puzzles", "wing1_book1_p")
	check(PM.book(&"wing1_book1").puzzles.size() == 1, "a puzzle solved twice is kept once")

func _wrong() -> void:
	var was := words()
	var file := FileAccess.get_file_as_string(PM.save_path)
	var good: String = PM.save_path
	PM.save_path = "user://no_such_place/save.json"
	check(not PM.save_game(), "a save that cannot be written says so")
	PM.save_path = good
	check(FileAccess.get_file_as_string(good) == file, "and the one before it is untouched")
	var half := FileAccess.open(good + ".tmp", FileAccess.WRITE)
	half.store_string("{\"books\": {")
	half.close()
	check(PM.load_game() and words() == was, "the game shut in the middle of a save goes on from the last whole one")
	# where a file is replaced by taking the old one away first, the game can be shut between the two
	DirAccess.remove_absolute(ProjectSettings.globalize_path(good))
	check(PM.load_game() and words() == was, "the save gone, the copy beside it is used")
	PM.mark(&"wing1_book2", "puzzles", "just_now")
	was = words()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(good), ProjectSettings.globalize_path(good + ".tmp"))
	check(PM.load_game() and words() == was, "and the new one, whole but not yet named, comes before that copy")
	var old := FileAccess.open(good, FileAccess.WRITE)
	old.store_string('{"version": 1, "books": {"wing1_book1": {"completed": true, "puzzles": ["x"]}}}')
	old.close()
	var b: Dictionary = PM.book(&"wing1_book1") if PM.load_game() else {}
	check(b.get("completed", false) and b.get("times") == {} and b.get("secs") == 0.0 and PM.library.wings == [], "a save from before the clocks opens, with what it lacks begun anew")
	wipe()
	check(not PM.load_game() and not PM.has_journey() and PM.books.is_empty(), "no save at all is a new journey")

func finish(books: Array) -> void:
	PM.reset()
	for b in books:
		PM.book(b.id).completed = true

func _wings() -> void:
	var all: Array = BM.catalogue_order()
	finish([])
	check(range(1, 7).filter(LM.wing_open) == [1], "at first only the first wing is open")
	for d in all:
		check(BM.can_enter(d.id) == (d.wing_id == 1), "%s: %s at first" % [d.id, "open" if d.wing_id == 1 else "shut"])
	for n in range(1, 6):
		var before: Array = all.filter(func(b): return b.wing_id <= n)
		for lack in before.filter(func(b): return b.wing_id == n):
			finish(before.filter(func(b): return b != lack))
			check(not LM.wing_open(n + 1), "wing %d stays shut while %s is not finished" % [n + 1, lack.id])
		finish(before)
		check(LM.wing_open(n + 1) and BM.wing(n + 1).books.all(func(b): return BM.can_enter(b.id)), "wing %d and its three books open once the ones before are finished" % (n + 1))
		check(n == 5 or not LM.wing_open(n + 2), "and none past it")
	for lack in all.filter(func(b): return b.wing_id < 6):
		finish(all.filter(func(b): return b.wing_id < 6 and b != lack))
		LM.break_seal(5)
		check(not LM.wing_open(6), "the deleted wing asks for %s too" % lack.id)
	finish([])
	for d in all:                                  # all is found and solved in them, but not one is ended
		PM.book(d.id).puzzles = ["a", "b", "c"]
		PM.book(d.id).entered = true
	check(range(1, 7).filter(LM.wing_open) == [1], "puzzles alone open no wing: a book has to be ended")

func _dash() -> void:
	var all: Array = BM.catalogue_order()
	for d in all:
		finish([d])
		AM.refresh()
		check(AM.has(&"dash") == (d == all[11]), "%s, ended, %s" % [d.id, "gives the dash" if d == all[11] else "does not give the dash"])

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func quiet() -> void:
	for i in 200:
		var box: Node = SM.current_world().get_node_or_null("UI/DialogueBox")
		if box and box.is_open():
			box.advance()
		elif not SM.current_world().get_node("Wanderer").frozen:
			return
		await frames(4)

func press() -> void:
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	await frames(2)

func _endings() -> void:
	var host := Node.new()
	root.add_child(host)
	SM.set_host(host)
	wipe()
	PM.mark(LAST, "puzzles", "index_keeper")
	for n in [2, 1, 3, 2]:
		var seen: Array = PM.book(LAST).events.get("endings", []).duplicate()
		var had: int = int(PM.book(LAST).events.get("ending", 0))
		await SM.goto("res://worlds/books/index_keeper/index_keeper.tscn", false)
		await frames(30)
		await quiet()
		var p: Node2D = SM.current_world().get_node("Places")
		var w: CharacterBody2D = SM.current_world().get_node("Wanderer")
		w.global_position = p.global_position + Vector2(p.AT[n - 1], -2)
		w.velocity = Vector2.ZERO
		await frames(12)
		await press()
		await quiet()
		check(int(PM.book(LAST).events.get("ending", 0)) == had and PM.book(LAST).completed == (had > 0), "ending %d: its price told, nothing has ended yet" % n)
		await press()
		PM.load_game()                             # shut at once, before a word of it is told
		check(PM.book(LAST).completed and int(PM.book(LAST).events.get("ending", 0)) == n, "ending %d is his, though the game was shut as it began" % n)
		if not n in seen.map(func(x): return int(x)):
			seen.append(n)
		check(PM.book(LAST).events.endings.map(func(x): return int(x)) == seen.map(func(x): return int(x)), "and beside it those he had: %s" % [seen])
		WM.current_book = null
		while SM.moving or SM.current_world() == null:
			await process_frame
		await SM.goto("res://worlds/library_heart/library_heart.tscn", false)
		await frames(12)
		var after: Array = SM.current_world().get_children().filter(func(c): return c is Node2D and c.get_script() and c.get_script().resource_path.ends_with("after_ending.gd"))
		check(after.size() == 1 and after[0].which == n, "ending %d: the library shows it when the game is opened again" % n)
