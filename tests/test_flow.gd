extends SceneTree
## The ways between worlds, through the real game: every engine error on the way counts as a failure.
## godot --headless --path . --fixed-fps 60 -s tests/test_flow.gd

class Ears extends Logger:
	var heard: Array[String] = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			heard.append("%s:%d %s: %s %s" % [file, line, function, code, rationale])

const HEART := "res://worlds/library_heart/library_heart.tscn"
var fails := 0
var passes := 0
var ears := Ears.new()
var boot: Node
var PM: Node
var SM: Node
var WM: Node
var AM: Node

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
		print("PASS ", what)
	else:
		fails += 1
		print("FAIL ", what)

func quiet(what: String) -> void:
	check(ears.heard.is_empty(), "%s: no engine error" % what)
	for h in ears.heard:
		print("     ", h)
	ears.heard.clear()

func wait(secs: float) -> void:
	await create_timer(secs).timeout

func him() -> Node:
	return SM.current_world().get_node("Wanderer")

func title() -> Node:
	return boot.get_node_or_null("Title")

func play() -> void:
	title().leave()
	await wait(2.4)

func _run() -> void:
	OS.add_logger(ears)
	PM = root.get_node("ProgressManager")
	SM = root.get_node("SceneManager")
	WM = root.get_node("WorldManager")
	AM = root.get_node("AbilityManager")
	PM.save_path = "user://test_flow.json"
	PM.reset()
	PM.begin_journey()
	boot = load("res://scenes/boot.tscn").instantiate()
	root.add_child(boot)
	await wait(0.3)
	title()._name()
	await wait(0.1)
	title()._show_menu(false)
	await play()
	quiet("the title and the way in")
	await _leaving_nothing()
	await _one_door()
	await _ending()
	await _title_and_ability()
	await _anew()
	await _bad_place()
	await _talks()
	print("\n%d passed, %d failed" % [passes, fails])
	OS.remove_logger(ears)
	quit(1 if fails else 0)

func _leaving_nothing() -> void:
	for id in [&"wing1_book1", &"wing1_book2", &"wing1_book3"]:
		check(await WM.enter_book(id, him().global_position, Vector2(600, 300)), "%s opens" % id)
		await wait(0.3)
		await WM.return_to_library()
		await wait(0.1)
		var left := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		check(left == 0, "%s leaves nothing behind (%d)" % [id, left])
	quiet("three books in and out")

## two presses on a door between two worlds, and the ways out while it opens
func _one_door() -> void:
	PM.library.wings = ["w2", "w3", "w4", "w5", "w6"]
	await WM.enter_book(&"wing6_book2", him().global_position, Vector2(600, 300))
	var came := [0]
	var count := func(_p): came[0] += 1
	SM.world_changed.connect(count)
	SM.goto("res://worlds/books/index_keeper/index_keeper.tscn")
	await wait(0.2)
	SM.goto("res://worlds/books/index_keeper/index_keeper.tscn")
	check(not WM.can_return() and not boot.pause.can_open(), "while a door opens there is no other way out")
	await wait(2.0)
	SM.world_changed.disconnect(count)
	check(came[0] == 1 and SM._host.get_child_count() == 1, "a door pressed twice opens once")
	check(WM.can_return() and not SM.moving, "and then he can leave again")
	quiet("a door pressed twice")

func _ending() -> void:
	PM.set_event(&"wing6_book3", "ending", 1)
	await SM.goto("res://worlds/books/index_keeper/ending.tscn")
	await wait(1.0)
	check(not boot.pause.can_open(), "an ending is not stopped halfway")
	var box: Node = SM.current_world().box
	for i in 400:
		if not is_instance_valid(box) or not SM.current_world().name == "Ending":
			break
		box.advance()
		await wait(0.05)
	await wait(4.0)
	check(SM.current_world().scene_file_path == HEART and not WM.busy, "after an ending he stands in the library")
	quiet("an ending")

## the last book that gives an ability is finished, and he leaves it by the title, not by its own way out
func _title_and_ability() -> void:
	var id: StringName = AM.LAYOUT.DASH_FROM_BOOK
	PM.abilities = []
	await WM.enter_book(id, him().global_position, Vector2(600, 300))
	PM.book(id).completed = true
	for i in 60:
		if boot.pause.can_open():
			break
		var box: Node = SM.current_world().get_node("UI/DialogueBox")
		box.advance()
		await wait(0.1)
	boot.pause._go_title()
	await wait(2.0)
	check(title() != null and title().stage == "menu", "back at the title")
	check(AM.has(&"dash"), "what the book gave is his, though he left by the title")
	await play()
	check(him().dash_unlocked and not him().frozen, "and he goes on with it")
	quiet("out by the title and in again")

## "begin anew", with an impatient hand
func _anew() -> void:
	boot.pause._go_title()
	await wait(1.5)
	title()._ask_anew()
	var yes: Node = title()._panel.find_children("*", "Button", true, false).filter(func(b): return b.text == "إي، ابدأ من جديد")[0]
	yes.pressed.emit()
	yes.pressed.emit()
	if title():
		title().leave()
	await wait(3.0)
	check(title() == null and SM._host.get_child_count() == 1, "a new journey begins once")
	check(PM.abilities.is_empty() and PM.library.get("started", false), "and it is a new one")
	quiet("begin anew")

func _bad_place() -> void:
	var LM := root.get_node("LibraryManager")
	for bad in [["a", null], [{}, []], [1]]:
		PM.library.return_pos = bad
		check(LM.return_position() == null, "a place that is no place is not used: %s" % [bad])
	PM.library.return_pos = [10.0, 20.0]
	check(LM.return_position() == Vector2(10, 20), "and a good one is")
	quiet("a save with a broken place")

## lines that come while other lines are being said wait for them, and nothing is said while the game is stopped
func _talks() -> void:
	var lib: Node = SM.current_world()
	var box: Node = lib.get_node("UI/DialogueBox")
	while him().frozen:
		box.advance()
		await wait(0.1)
	lib.tell([{"who": "", "text": "one"}])
	lib._on_seal_broke(6)
	check(box._lines[0].text == "one", "a seal that breaks does not talk over a talk")
	for i in 4:
		box.advance()
	await wait(0.6)
	check(box.is_open() and box._lines == DialogueLines.DELETED_WING and him().frozen, "and has its say after it")
	while him().frozen:
		box.advance()
		await wait(0.1)
	await WM.enter_book(&"wing1_book1", him().global_position, Vector2(600, 300))
	await wait(0.5)
	var town: Node = SM.current_world()
	box = town.get_node("UI/DialogueBox")
	while him().frozen:
		box.advance()
		await wait(0.1)
	town._say([{"who": "", "text": "one"}])
	town._say([{"who": "", "text": "two"}])
	check(box._lines[0].text == "one", "in the first book too, one talk waits for another")
	box.advance()
	box.advance()
	await wait(0.4)
	check(box.is_open() and box._lines[0].text == "two" and him().frozen, "and is told when it is over")
	box.advance()
	box.advance()
	await wait(0.4)
	check(not him().frozen, "then he is free")
	await WM.return_to_library()
	await WM.enter_book(&"wing5_book3", him().global_position, Vector2(600, 300))
	await SM.goto("res://worlds/books/severed_tale/severed_tale.tscn")
	await wait(0.5)
	box = SM.current_world().get_node("UI/DialogueBox")
	SM.current_world()._calmed()
	await wait(0.5)
	boot.pause.open()
	check(paused, "the game is stopped as the tale comes to rest")
	await wait(4.0)
	check(not box.is_open(), "nothing is said behind the pause")
	boot.pause.close()
	await wait(2.5)
	check(box.is_open() and him().frozen and not SM.current_world().get_node("UI/TouchControls").visible, "it is said after it")
	quiet("talks")
	while him().frozen:
		box.advance()
		await wait(0.1)
	SM.current_world()._calmed()
	boot.pause._go_title()
	await wait(4.0)
	quiet("leaving for the title just before a talk")
