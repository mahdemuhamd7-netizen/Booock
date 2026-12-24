extends SceneTree
## Pictures of the menus, the hall, a talk, a book, the map and the journal in one language, for review:
## SHOT_LANG=en|ar xvfb-run godot --path . --rendering-driver opengl3 -s tests/shots_lang.gd (needs a display).

var OUT := "/tmp/langshots/"
var boot: Node
var lang := OS.get_environment("SHOT_LANG") if OS.get_environment("SHOT_LANG") != "" else "en"

func _initialize() -> void:
	_run.call_deferred()

func wait(secs: float) -> void:
	await create_timer(secs).timeout

func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(OUT + lang + "_" + name + ".png")

func press(text: String) -> void:
	for b in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == text and not b.is_queued_for_deletion():
			b.pressed.emit()
			await wait(0.6)
			return
	printerr("no button ", text)

func tap(at: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.pressed = true
	e.position = at
	root.push_input(e)
	await wait(0.2)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var PM: Node = root.get_node("ProgressManager")
	var ST: Node = root.get_node("Settings")
	var SM: Node = root.get_node("SceneManager")
	var kept: Dictionary = ST.values.duplicate()
	PM.save_path = "user://shots_lang.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	ST.change("language", lang)
	boot = load("res://scenes/boot.tscn").instantiate()
	root.add_child(boot)
	await wait(1.4)
	await shot("team")
	await tap(Vector2(640, 360))
	await tap(Vector2(640, 360))
	await wait(3.0)
	await shot("menu")
	await press("الإعدادات")
	await press("التحكم")
	await shot("settings")
	await press("رجوع")
	await press("ابدأ")
	await wait(3.0)
	var lib: Node = SM.current_world()
	await shot("hall")
	lib.dialogue.open(load("res://resources/dialogue/dialogue_lines.gd").CHAPTER_1)
	await wait(0.2)
	lib.dialogue.advance()   # past the narrator, to the Keeper's own words
	await wait(0.2)
	lib.dialogue.advance()
	await wait(4.0)
	await shot("dialogue")
	while lib.dialogue.is_open():
		lib.dialogue.advance()
		await process_frame
	await wait(0.5)
	lib.panel.open(root.get_node("BookManager").wing(1).books[0])
	await wait(1.0)
	await shot("book")
	lib.panel.close()
	await wait(0.6)
	await tap(Vector2(root.get_visible_rect().size.x - 58, 54))
	await wait(0.5)
	await shot("pause")
	await press("الخريطة")
	await wait(0.6)
	await shot("map")
	await press("رجوع")
	await press("الدفتر")
	await wait(0.6)
	await shot("journal")
	ST.values = kept
	ST.store()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	quit()
