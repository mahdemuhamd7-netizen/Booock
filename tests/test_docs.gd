extends SceneTree
## The documents against the project: PROJECT_STATUS.md must hold the counts taken here from the game itself, name every
## test and say truly whether every build runs it, and no document may name a file that is not there.
## Prints each line it expects, so a stale one is mended by copying. godot --headless --path . -s tests/test_docs.gd

const STATUS := "res://PROJECT_STATUS.md"
## removed since an old report, kept on another branch, or written by the game on the player's device
const GONE := ["effects/hint_guide.gd", "docs/PUZZLE_AUDIT_ADDENDUM.md", "settings.cfg"]
var passed := 0
var failed := 0
var files := {}          ## file name -> every path that ends in it

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("PASS " if ok else "FAIL ", what)

func walk(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		files.get_or_add(f, []).append(dir.path_join(f).trim_prefix("res://"))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and d not in ["build", "android"]:
			walk(dir.path_join(d))

func count(dir: String, ext: String) -> int:
	var n := 0
	for f: String in files:
		for p: String in files[f]:
			n += int(p.begins_with(dir) and p.ends_with(ext))
	return n

func _run() -> void:
	await process_frame
	walk("res://")
	var status := FileAccess.get_file_as_string(STATUS)
	root.get_node("ProgressManager").save_path = "user://test_docs.json"
	var n := 0
	var places := 0
	for b in root.get_node("BookManager").catalogue_order():
		n += 1
		var W: Node = load(b.world_scene).instantiate()
		root.add_child(W)
		await process_frame
		var rooms := 0
		var pages := 0
		for c in W.find_children("*", "", true, false):
			rooms += int("joined" in c and "length" in c and c.position.x >= W.width)      # a SideRoom off the way
			if "items" in c and c.items is PackedStringArray and not c.items.is_empty():
				pages = c.items.size()
		var at: int = W.stations().size()
		places += at
		var row := "| %d | %s | `%s` | %d | %d | %d |" % [n, b.title, b.world_scene.get_file(), at, rooms, pages]
		check(row in status, row)
		W.free()
	var rows := -1
	var csv := FileAccess.open("res://resources/i18n/text.csv", FileAccess.READ)
	while not csv.eof_reached():
		rows += int(csv.get_csv_line().size() > 1)
	for line: String in ["| الكتب | %d |" % n, "| الأماكن الأساسية | %d |" % places,
			"| أصوات المؤثرات | %d |" % (count("audio/sfx/", ".wav") + count("audio/sfx/", ".ogg")),
			"| أجواء الأماكن | %d |" % (count("audio/ambience/", ".ogg") + count("audio/ambience/", ".wav")),
			"| صوت خاص لكل كتاب | %d |" % count("audio/books/", ".ogg"),
			"| قطع الموسيقى | %d |" % count("audio/music/", ".ogg"),
			"| طبقات المواجهتين | %d |" % count("audio/heat/", ".ogg"),
			"| المشاهد | %d |" % count("", ".tscn"), "| أسطر الترجمة | %d |" % rows]:
		check(line in status, line)
	var ci := FileAccess.get_file_as_string("res://.github/workflows/android.yml")
	for f: String in files:
		if f == "run_tests.gd" or f.begins_with("test_") and f.ends_with(".gd"):
			var t := f.get_basename()
			var runs := f in ci or t.begins_with("test_book") and t != "test_books"
			var line := "| `%s` | %s |" % [t, "نعم" if runs else "لا"]
			check(line in status, line)
	var named := RegEx.create_from_string("`([^`\\n]+)`")
	var path := RegEx.create_from_string("[\\w./-]+\\.(gd|tscn|tres|py|cpp|md|csv|sh|yml|cfg)\\b")
	for f: String in files:
		for p: String in files[f]:
			if f.ends_with(".md"):
				for m in named.search_all(FileAccess.get_file_as_string("res://" + p)):
					if "*" in m.get_string(1) or "<" in m.get_string(1): continue
					for q in path.search_all(m.get_string(1)):
						var want := q.get_string().trim_prefix("res:").trim_prefix("//")
						var hit: bool = want in GONE or files.get(want.get_file(), []).any(func(x: String) -> bool: return x == want or x.ends_with("/" + want))
						if not hit: check(false, "%s names %s" % [p, want])
	check(true, "every document's files looked for")
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
