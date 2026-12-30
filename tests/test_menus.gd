extends SceneTree
## The title, settings and pause: every way in and out, and that everything fits on wide and square screens.

var passed := 0
var failed := 0
var boot: Node
var PM: Node
var ST: Node
var SM: Node

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func wait(secs: float) -> void:
	await create_timer(secs).timeout

func press(text: String) -> void:
	for b in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == text and not b.is_queued_for_deletion():
			b.pressed.emit()
			await process_frame
			await process_frame
			return
	check(false, "no button «%s»" % text)

func labels() -> Array:
	return root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.text)

func fits(what: String) -> void:
	var holder: Node = boot.get_node_or_null("Title")
	if holder == null:
		holder = boot.pause
	await process_frame
	await process_frame
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1.0)
	for c in holder.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and not screen.encloses(c.get_global_rect()):
			check(false, "%s: %s %s off a %s screen" % [what, c, c.get_global_rect(), screen.size])
	check(root.gui_get_focus_owner() != null, what + ": something has the focus")

## a new journey opens with the way in, and then he is free
func prologue() -> void:
	var world: Node = SM.current_world()
	var box: Node = world.get_node("UI/DialogueBox")
	check(box.is_open() and box._lines == DialogueLines.PROLOGUE, "a new journey opens with the way in")
	for i in 12:
		if box.is_open():
			box.advance()
	await wait(0.4)
	check(not world.get_node("Wanderer").frozen, "and he is free when it is told")

func _run() -> void:
	PM = root.get_node("ProgressManager")
	ST = root.get_node("Settings")
	SM = root.get_node("SceneManager")
	PM.save_path = "user://test_menus.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	var kept: Dictionary = ST.values.duplicate()
	ST.change("language", "ar")   # the menus are checked by their Arabic words; English is checked at the end
	PM.reset()
	boot = load("res://scenes/boot.tscn").instantiate()
	root.add_child(boot)
	await wait(0.3)
	var title: Node = boot.get_node("Title")
	check(title.stage == "team", "it opens on the makers' sign")
	for i in 2:                                   # two touches pass the opening
		var e := InputEventScreenTouch.new()
		e.pressed = true
		root.push_input(e)
		await wait(0.2)
	await wait(1.8)
	check(title.stage == "menu", "two touches reach the menu")
	check(labels() == ["ابدأ", "الإعدادات", "خروج", "English"], "a new player: %s" % [labels()])
	var w: Node = SM.current_world().get_node("Wanderer")
	check(w.frozen, "he waits behind the title")
	check(not SM.current_world().get_node("UI").visible, "no controls over the title")
	for size in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1280, 960)]:
		root.size = size
		await wait(0.1)
		await fits("menu")
		var r: Rect2 = title._rights.get_global_rect()
		check(title._rights.is_visible_in_tree() and title._rights.text == "© 2026 Team Grefy. All rights reserved.", "the makers' rights stand under the menu")
		check(not title._menu.get_children().any(func(b): return b.get_global_rect().intersects(r)), "the rights keep clear of the buttons")
		await press("الإعدادات")
		await fits("settings")
		await press("الرسوم")
		await fits("graphics")
		await press("التحكم")
		await fits("controls")
		await press("رجوع")
		await press("خروج")
		await fits("question")
		await press("لا، رجوع")
	root.size = Vector2i(1280, 720)
	# settings take hold, are kept, and can be put back
	await press("الإعدادات")
	var bus := AudioServer.get_bus_index("SFX")
	var before := AudioServer.get_bus_volume_linear(bus)
	ST.change("effects", 0.5)
	check(AudioServer.get_bus_volume_linear(bus) < before, "the effects get quieter")
	ST.change("effects", 0.0)
	check(AudioServer.is_bus_mute(bus), "and silent at nothing")
	await press("إرجاع الأصلي")
	check(ST.values == ST.DEFAULTS.merged({"language": "ar"}, true) and not AudioServer.is_bus_mute(bus), "restoring brings them back")
	await fits("settings again")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	root.push_input(cancel)
	await wait(0.2)
	check("ابدأ" in labels(), "back leaves the settings: %s" % [labels()])
	# the picture's settings
	var lib: Node = SM.current_world()
	ST.change("quality", 0)
	check(not lib.get_node("Shafts").visible and not lib.get_node("Pages").visible, "plain: no beams, no falling pages")
	ST.change("quality", 1)
	check(lib.get_node("Shafts").visible and not lib.get_node("Pages").visible, "middling: the beams are back")
	ST.change("fps", 30)
	check(Engine.max_fps == 30, "thirty frames")
	var seen := root.get_visible_rect()
	ST.change("resolution", 0.5)
	check(root.get_visible_rect() == seen, "a smaller picture moves nothing on the screen")
	ST.restore()
	# a device that cannot keep up is given less, and then a steady thirty
	var p: Pace = ST.pace
	var run := func(dt: float, rate: float, seconds: float) -> int:
		var downs := 0
		for i in int(seconds / dt):
			downs += int(p.feed(dt, rate, "w"))
		return downs
	check(run.call(1.0 / 60.0, 60.0, 60.0) == 0, "sixty held: nothing is taken")
	p.feed(3.0, 60.0, "w")
	check(p.rung == 0, "one long load is not a slow device")
	for i in 600:
		p.feed(0.03 if i % 10 == 0 else 1.0 / 60.0, 60.0, "w")
	check(p.rung == 0, "nor is a stumble now and then")
	check(run.call(0.026, 60.0, 5.5) == 1, "slow for seconds: one step down")
	ST.apply()
	check(ST._low and Engine.max_fps == 0 and ST.values.resolution == 1.0, "a softer picture, and the player's own choice untouched")
	run.call(0.026, 60.0, 12.0)
	ST.apply()
	check(p.rung == 3 and Engine.max_fps == 30 and not ST._low and Fx.quality == 2, "then thirty, with the full picture back")
	p.forget()
	check(run.call(1.0 / 30.0, 30.0, 60.0) == 0, "and there it stays")
	run.call(0.09, 30.0, 60.0)
	ST.apply()
	check(p.rung == 5 and Engine.max_fps == 30, "never under thirty asked for")
	p.enter("other")
	check(p.rung == 4, "a new world is tried one step better")
	p.enter("w")
	check(p.rung == 5, "a known one as it was left")
	ST.change("auto", false)
	check(Engine.max_fps == 0 and not ST._low and Fx.quality == 2, "switched off: only what the player chose")
	ST.restore()
	check(lib.get_node("Pages").visible and Engine.max_fps == 0, "everything back")
	# begin
	await press("ابدأ")
	await wait(2.6)
	check(not boot.has_node("Title"), "the game begins")
	await prologue()
	check(SM.current_world().get_node("UI").visible and boot.pause.active, "with controls and the pause")
	check(w.get_node("Camera").is_current(), "through his own camera")
	check(PM.has_journey(), "a journey is under way")
	# pause
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.position = Vector2(root.get_visible_rect().size.x - 58, 54)
	root.push_input(tap)
	await process_frame
	check(paused, "the mark pauses")
	await fits("pause")
	var map_open := func(): return root.find_children("*", "LibraryMap", true, false).filter(func(m): return not m.is_queued_for_deletion())
	await press("الخريطة")
	check(map_open.call().size() == 1, "the map opens")
	check(map_open.call()[0].caption() == "أنت هنا: قلب المكتبة", "and says where he is: " + map_open.call()[0].caption())
	check(map_open.call()[0].minutes([600.0, 180.0, 1320.0]) == "3، 7، 12", "the minutes of each place, in the order they were solved")
	for size in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1280, 960)]:
		root.size = size
		await wait(0.1)
		await fits("map")
		await press("رجوع")
		await fits("pause")
		await press("الدفتر")
		await fits("journal")
		boot.pause.go_back()                      # the phone's back button
		await process_frame
		check("متابعة" in labels() and paused, "back leaves the journal for the pause")
		await press("الخريطة")
	root.size = Vector2i(1280, 720)
	await press("رجوع")
	w.global_position = Vector2(1500, 58)         # inside the Time wing
	await press("الخريطة")
	check(map_open.call()[0].zone == "wing1", "the map follows him into a wing: " + map_open.call()[0].zone)
	await press("رجوع")
	var journal: GDScript = load("res://ui/menu/journal.gd")
	check(journal.summary().begins_with("الكتب المكتملة: 0 من 18"), "nothing finished yet")
	PM.book(&"wing1_book1").completed = true
	check(journal.summary().begins_with("الكتب المكتملة: 1 من 18"), "a finished book is counted")
	PM.book(&"wing1_book1").completed = false
	await press("الإعدادات")
	await fits("settings in the pause")
	await press("رجوع")
	await press("متابعة")
	check(not paused and SM.current_world().get_node("UI/TouchControls").visible, "and he goes on")
	w.frozen = true
	boot.pause.open()
	check(not paused, "no pause in the middle of a talk")
	w.frozen = false
	# back to the title, on with it, then a fresh start
	boot.pause.open()
	await press("القائمة الرئيسية")
	await wait(1.6)
	check(labels() == ["متابعة", "بداية جديدة", "الإعدادات", "خروج", "English"], "a returning player: %s" % [labels()])
	await fits("returning menu")
	PM.library["found"] = ["x"]
	await press("بداية جديدة")
	await press("لا، رجوع")
	check(PM.library.found == ["x"], "saying no keeps everything")
	await press("بداية جديدة")
	await press("إي، ابدأ من جديد")
	await wait(2.8)
	check(PM.library.get("found", []).is_empty(), "a fresh start forgets")
	check(not boot.has_node("Title"), "and begins")
	await prologue()
	ST.change("language", "en")
	check(tr("ابدأ") == "Start" and tr("الإعدادات") == "Settings", "in English the menu reads Start, Settings")
	check(journal.summary().begins_with("Books finished: "), "and the journal speaks English: " + journal.summary())
	check(root.get_node("BookManager").wing(1).display_name() == "Wing of Time" and root.get_node("BookManager").wing(6).display_name() == "The Deleted Wing", "the wings have English names")
	ST.restore()
	check(ST.values.language == "en", "restoring the defaults keeps the chosen language")
	ST.values = kept
	ST.apply()
	ST.store()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
