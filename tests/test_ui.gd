extends SceneTree
## Every control of the interface worked by real touches and real keys, in both languages and on three screen shapes.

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
	create_timer(240.0).timeout.connect(func():      # game seconds: a script error would otherwise stand still for ever
		print("FAIL it never came to its end")
		quit(1))

func frames(n := 3) -> void:
	for i in n:
		await process_frame

## a finger, as the phone sends it: a touch, and the mouse press the engine makes of it for the buttons
func touch(at: Vector2) -> void:
	for down in [true, false]:
		var t := InputEventScreenTouch.new()
		t.position = at
		t.pressed = down
		root.push_input(t, true)
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.position = at
		m.global_position = at
		m.pressed = down
		root.push_input(m, true)
		await process_frame
	await frames()

func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e, true)
		await process_frame
	await frames()

func buttons() -> Array:
	return root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion())

## by its Arabic words, or by what they are in the language now
func named(b: Button, text: String) -> bool:
	return b.text.contains(text) or b.text.contains(tr(text))

func button(text: String) -> Button:
	for b in buttons():
		if named(b, text):
			return b
	check(false, "no button «%s» among %s" % [text, buttons().map(func(b): return b.text)])
	return null

func tap(text: String) -> void:
	var b := button(text)
	if b:
		await touch(b.get_global_rect().get_center())

func has(text: String) -> bool:
	return buttons().any(func(b): return named(b, text))

## every button is on the screen, tall enough for a thumb, and none lies over another
func sound_layout(what: String) -> void:
	await frames()
	var all := root.find_children("*", "Control", true, false).filter(func(c): return (c is Button or c.has_method("_track")) and c.is_visible_in_tree())
	var screen := root.get_visible_rect()
	var bad := ""
	for i in all.size():
		var r: Rect2 = all[i].get_global_rect()
		if r.size.y < 59.0 or not screen.encloses(r):
			bad += " %s %s" % [all[i], r]
		for j in i:
			if r.grow(-1.0).intersects(all[j].get_global_rect().grow(-1.0)):
				bad += " %s over %s" % [r, all[j].get_global_rect()]
	check(bad == "", what + bad)

func settings(name: String) -> void:
	await tap("الإعدادات")
	var ar := Lang.arabic()
	# the sliders: a finger at each end, then the arrow that points the way it fills
	for s in root.find_children("*", "InkSlider", true, false):
		var t: Vector2 = s._track()
		await touch(s.global_position + Vector2(t.x, s.size.y * 0.5))
		check(is_equal_approx(s.value, s.from), "%s: a touch where the line starts empties it" % name)
		await touch(s.global_position + Vector2(t.y, s.size.y * 0.5))
		check(is_equal_approx(s.value, s.to), "%s: and where it ends fills it" % name)
		s.grab_focus()
		await key(KEY_RIGHT if ar else KEY_LEFT)
		check(s.value < s.to, "%s: the arrow back empties it" % name)
		await key(KEY_LEFT if ar else KEY_RIGHT)
		check(is_equal_approx(s.value, s.to), "%s: the arrow on fills it" % name)
		check((t.x > t.y) == ar, "%s: it fills the way it is read" % name)
	await sound_layout(name + " sound")
	await tap("الرسوم")
	await sound_layout(name + " graphics")
	for row in [["quality", "عالية"], ["resolution", "كاملة"], ["fps", "أقصى شي"], ["auto", "شغّال"], ["show_fps", "مطفي"]]:
		var b := button(row[1])
		if b == null:
			continue
		var was: Variant = ST.values[row[0]]
		b.grab_focus()
		await key(KEY_LEFT)
		check(ST.values[row[0]] != was, "%s: %s steps by the arrow" % [name, row[0]])
		await key(KEY_RIGHT)
		check(ST.values[row[0]] == was, "%s: %s steps back by the other" % [name, row[0]])
		await touch(b.get_global_rect().position + Vector2(40, 30))
		check(ST.values[row[0]] != was, "%s: %s steps by a finger" % [name, row[0]])
		await touch(b.get_global_rect().position + Vector2(b.size.x - 40, 30))
		check(ST.values[row[0]] == was, "%s: %s steps back by a finger on the other arrow" % [name, row[0]])
	await tap("التحكم")
	await sound_layout(name + " controls")
	await tap("شغّال")
	check(not ST.values.shake, name + ": the shaking goes off")
	await tap("الحقوق")
	await sound_layout(name + " credits")
	var rights: String = root.find_children("*", "RichTextLabel", true, false)[0].text
	check(rights.contains("Juan Linietsky") and rights.contains("SIL OPEN FONT LICENSE") and rights.contains(ProjectSettings.get_setting("application/config/version")), name + ": the credits carry the licences and the version")
	await tap("المفاتيح")
	await sound_layout(name + " keys")
	await tap("إرجاع الأصلي")
	check(ST.values.shake, name + ": and the defaults come back")
	await key(KEY_ESCAPE)
	check(not has("إرجاع الأصلي"), name + ": Esc leaves the settings")

func _run() -> void:
	PM = root.get_node("ProgressManager")
	ST = root.get_node("Settings")
	SM = root.get_node("SceneManager")
	PM.save_path = "user://test_ui.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	var kept: Dictionary = ST.values.duplicate()
	ST.restore()
	ST.change("language", "en")
	PM.reset()
	boot = load("res://scenes/boot.tscn").instantiate()
	root.add_child(boot)
	await create_timer(0.3).timeout
	for i in 2:
		await touch(Vector2(300, 300))
		await create_timer(0.2).timeout
	await create_timer(1.8).timeout
	check(boot.get_node("Title").stage == "menu", "two touches reach the menu")
	# the language, by its own name, from the first screen
	await tap("العربية")
	check(Lang.arabic() and has("ابدأ") and has("English"), "one touch turns the menu to Arabic")
	await tap("English")
	check(not Lang.arabic() and has("العربية"), "and another back")
	for lang in ["en", "ar"]:
		ST.change("language", lang)
		boot.get_node("Title")._settle()
		for size in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(960, 720)]:
			root.size = size
			await frames(5)
			await sound_layout("%s title %s" % [lang, size])
		root.size = Vector2i(1280, 720)
		await frames(5)
		await settings(lang)
	# the menu by the keys alone: down to the settings and in, out, down to the way out, and no
	button("ابدأ").grab_focus()
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	check(has("إرجاع الأصلي"), "the keys reach the settings")
	await key(KEY_ESCAPE)
	button("ابدأ").grab_focus()
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	check(has("لا، رجوع"), "and the way out, which asks")
	await key(KEY_ENTER)
	check(has("ابدأ"), "and Enter there says no")
	button("ابدأ").grab_focus()
	await key(KEY_ENTER)
	await create_timer(2.6).timeout
	var world: Node = SM.current_world()
	var box: Node = world.get_node("UI/DialogueBox")
	check(box.is_open(), "Enter begins")
	for i in 40:                                 # the talk, by touch, then by the key
		if box.is_open():
			if i % 2:
				await touch(Vector2(640, 600))
			else:
				await key(KEY_E)
	check(not box.is_open(), "touches and the key both carry the talk on")
	await create_timer(0.5).timeout
	# the painted controls stand aside for the keys, and come back for a finger
	var controls: Node = world.get_node("UI/TouchControls")
	await key(KEY_D)
	check(controls.by_keys, "a key puts the painted controls away")
	var jump: Array = controls.buttons()["jump"]
	var t := InputEventScreenTouch.new()
	t.position = jump[0]
	t.pressed = true
	root.push_input(t, true)
	check(not controls.by_keys and Input.is_action_pressed("jump"), "a finger brings them back, and that same touch jumps")
	t = t.duplicate()
	t.pressed = false
	root.push_input(t, true)
	check(not Input.is_action_pressed("jump"), "and lets go")
	for name in controls.buttons():
		var at: Vector2 = controls.buttons()[name][0]
		check(controls._hit(at) == name and root.get_visible_rect().has_point(at), "the %s button answers where it is drawn" % name)
	await frames(30)
	# the pause, by the mark and by the keys
	for lang in ["en", "ar"]:
		ST.change("language", lang)
		await touch(Vector2(1280 - 58, 54))
		check(paused, lang + ": the mark pauses")
		await sound_layout(lang + " pause")
		for page in [["الخريطة", "LibraryMap"], ["الدفتر", "Journal"]]:
			await tap(page[0])
			var open := root.find_children("*", page[1], true, false).filter(func(m): return not m.is_queued_for_deletion())
			check(open.size() == 1, "%s: %s opens" % [lang, page[1]])
			for size in [Vector2i(1600, 720), Vector2i(960, 720), Vector2i(1280, 720)]:
				root.size = size
				await frames(5)
				check(boot.pause._panel != null and root.get_visible_rect().encloses(boot.pause._panel.get_global_rect()), "%s: %s fits %s" % [lang, page[1], size])
			await key(KEY_ENTER)
			check(has("متابعة"), "%s: Enter goes back from %s" % [lang, page[1]])
		await settings(lang + " pause")
		await tap("خروج من اللعبة")
		check(has("لا، رجوع"), lang + ": leaving asks")
		await tap("لا، رجوع")
		await tap("القائمة الرئيسية")
		await create_timer(2.0).timeout
		check(boot.has_node("Title") and has("متابعة"), lang + ": the main menu, which goes on with the journey")
		await tap("متابعة")
		for i in 60:                         # through the way in and whatever is said there, until he is free
			await create_timer(0.2).timeout
			world = SM.current_world()
			if not boot.has_node("Title") and boot.pause.can_open():
				break
			if world.get_node("UI/DialogueBox").is_open():
				world.get_node("UI/DialogueBox").advance()
		check(boot.pause.can_open(), "%s: free again after the title: active %s frozen %s busy %s talk %s" % [lang, boot.pause.active, world.get_node("Wanderer").frozen, root.get_node("WorldManager").busy, world.get_node("UI/DialogueBox").is_open()])
		check(not paused, lang + ": and he is back in the library")
	await key(KEY_M)
	check(paused and root.find_children("*", "LibraryMap", true, false).size() == 1, "M opens the map")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	check(not paused, "and Esc twice leaves it")
	# the book in his hands
	var panel: Node = world.get_node("UI/BookPanel")
	var gone := [0, 0]
	panel.confirmed.disconnect(world._on_book_confirmed)
	panel.confirmed.connect(func(_b): gone[0] += 1)
	panel.closed.connect(func(): gone[1] += 1)
	var first: BookData = root.get_node("BookManager").wing(1).books[0]
	var shut: BookData = root.get_node("BookManager").wing(4).books[0]
	for size in [Vector2i(1600, 720), Vector2i(960, 720), Vector2i(1280, 720)]:
		root.size = size
		await frames(5)
		check(root.get_visible_rect().encloses(panel._box()), "the book fits %s" % size)
		for name in ["enter", "back"]:
			check(panel._box().encloses(panel.button_rect(name)) and panel.button_rect(name).size.y >= 59.0, "its %s fits a thumb" % name)
	panel.open(first)
	await frames(30)
	check(panel._at == "enter", "an open book offers the way in")
	await key(KEY_LEFT)
	check(panel._at == "back", "the arrow turns to the way back")
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	check(gone[0] == 1, "and Enter takes the choice at hand: in")
	panel.open(first)
	await frames(30)
	await key(KEY_A)
	await key(KEY_E)
	check(gone == [1, 1], "or back: %s" % [gone])
	panel.open(first)
	await frames(30)
	await touch(panel.button_rect("enter").get_center())
	check(gone == [2, 1], "a finger goes in: %s" % [gone])
	panel.open(shut)
	await frames(30)
	await key(KEY_RIGHT)
	check(panel._at == "back", "a sealed book has only the way back")
	await key(KEY_ENTER)
	check(gone == [2, 2], "and takes it: %s" % [gone])
	# a finished book is told once, large, with the count
	var hud: Node = world.get_node("UI/HUD")
	hud.show_title("اكتمل الكتاب")
	await frames(5)
	check(hud._done < 1.0 and hud.title.modulate.a == 0.0, "a finished book is told in the middle")
	hud._done = 90.0
	hud.show_title("x")
	await create_timer(1.2).timeout
	check(hud.title.modulate.a > 0.9, "and the next place in its corner again")
	ST.values = kept
	ST.apply()
	ST.store()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
