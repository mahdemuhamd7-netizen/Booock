extends SceneTree
## The story in the library: who says what and when, every line in both languages, and what each book leaves behind.
## godot --headless --path . -s tests/test_story.gd

var fails := 0
var passes := 0
var PM: Node
var LM: Node
var DL: GDScript

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
	else:
		fails += 1
		printerr("FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

## every spoken line held anywhere in a constant
func lines_in(v: Variant) -> Array:
	if v is Dictionary and v.has("who"):
		return [v]
	var out := []
	for x in (v.values() if v is Dictionary else v if v is Array else []):
		out.append_array(lines_in(x))
	return out

func read(lib: Node) -> void:
	var box: Node = lib.get_node("UI/DialogueBox")
	for i in 40:
		if not box.is_open():
			break
		box.advance()
	await frames(30)

func _run() -> void:
	PM = root.get_node("ProgressManager")
	LM = root.get_node("LibraryManager")
	DL = load("res://resources/dialogue/dialogue_lines.gd")
	PM.save_path = "user://test_story.json"
	PM.reset()
	var books: Array = root.get_node("BookManager").catalogue_order()

	var en := TranslationServer.get_translation_object("en")
	var consts := DL.get_script_constant_map()
	for name in consts:
		for l in lines_in(consts[name]):
			for s in [l.who, l.text]:
				check(s == "" or en.get_message(s) != &"", "%s in English: %s" % [name, s])
	check(books.size() == 18 and DL.FOUND.size() == 18, "eighteen books, and something found in each")

	# played in order: who has something new after each number of finished books
	var news := {}
	for n in 19:
		if n > 0:
			PM.book(books[n - 1].id).completed = true
		for who in DL.TALKS:
			while LM.has_news(who):
				news[who] = news.get(who, []) + [n]
				check(LM.talk(who) == DL.TALKS[who][news[who].size() - 1][1], "%s says it in the story's order" % who)
				LM.hear(who)
			check(who == "keeper" or n >= 9 or LM.talk(who).is_empty(), "%s keeps silent before the third act" % who)
	check(news == {"keeper": [0, 0, 3, 6, 9, 16, 17], "scribe": [9, 12], "merchant": [9], "bearer": [9]}, "each thing is said when its time comes: %s" % news)
	check(LM.talk("keeper") == DL.LIBRARY_SEED, "with nothing new, the last is said again")
	PM.save_game()
	PM.load_game()
	check(not LM.has_news("keeper"), "what was heard is remembered in the save")
	PM.library.heard = {"keeper": 99.0}
	check(LM.talk("keeper") == DL.LIBRARY_SEED, "a strange number in a save does no harm")

	check(DL.epilogue(1) == DL.EPILOGUE and DL.epilogue(3) == DL.EPILOGUE and DL.epilogue(2).size() == DL.EPILOGUE.size(), "every ending keeps its epilogue")
	check(not DL.epilogue(2)[0].text.contains("لم تعد المكتبة كما كانت"), "and where the library is kept, it is not said to have changed")

	# in the library itself, nine books on
	PM.reset()
	for k in 9:
		PM.book(books[k].id).completed = true
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await frames(120)
	var lib: Node = root.get_node("SceneManager").current_world()
	var w: Node2D = lib.get_node("Wanderer")
	check(lib.get_node("Keeper").news, "the Keeper's sign shows")
	for id in ["MemoryScribe", "PageMerchant", "LanternBearer"]:
		var p: Node2D = lib.get_node("Room/" + id)
		w.global_position = p.global_position + Vector2(-40, -2)   # clear of the lift
		w.velocity = Vector2.ZERO
		await frames(20)
		check(p.news and lib.get_node("Interactor").current == p.talk, "standing by %s offers a talk" % id)
		p.talk.use(w)
		await frames(3)
		check(w.frozen and lib.get_node("UI/DialogueBox").is_open(), "%s speaks" % id)
		await read(lib)
		check(not w.frozen and not p.news, "%s has been heard, and he can go on" % id)
	# every line stays inside the frame of the box, in both languages
	var box: Node = lib.get_node("UI/DialogueBox")
	var kept: String = root.get_node("Settings").values.language
	for lang in ["ar", "en"]:
		root.get_node("Settings").change("language", lang)
		for name in consts:
			for l in lines_in(consts[name]):
				box.open([l])
				await process_frame
				check(box.tall() <= box.ROOM, "%s fits in %s: %s" % [name, lang, l.text])
	root.get_node("Settings").change("language", kept)
	box._open = false
	var armour: Node2D = lib.get_node("Room/LastKnight")
	w.global_position = armour.global_position + Vector2(-40, -2)
	await frames(30)
	check(armour.act == "" and armour.title == "" and lib.get_node("Interactor").current == null, "the old armour is no one: no name, no greeting, no talk")
	lib._on_seal_broke(6)
	await frames(3)
	check(lib.get_node("UI/DialogueBox")._lines == DL.DELETED_WING, "the crack in the wall is told")
	await read(lib)
	check(not w.frozen, "and he can go on")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	print("%d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)
