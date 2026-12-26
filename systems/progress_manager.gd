extends Node
## Progress Manager: everything the player has done, saved to one JSON file.
## Each book keeps its own state; the library keeps where to put the Wanderer on return.

signal saved
signal marked(id: StringName, list: String, value: String)   ## a new entry, as a puzzle is solved

const VERSION := 1
var save_path := "user://save.json"
var books := {}          # id -> state, see _new_book()
var library := {"return_book": "", "return_pos": [], "areas": [], "wings": [], "found": []}
var location := "library"
var abilities: Array = []   # lasting abilities earned, by id (see AbilityManager)

func _ready() -> void:
	load_game()

func _new_book() -> Dictionary:
	return {"unlocked": false, "entered": false, "completed": false, "areas": [], "puzzles": [], "items": [], "events": {}, "return_point": []}

func book(id: StringName) -> Dictionary:
	var key := String(id)
	if not books.has(key):
		books[key] = _new_book()
	return books[key]

func is_unlocked(data: BookData) -> bool:
	return data.unlocked_at_start or book(data.id).unlocked

func has(id: StringName, list: String, value: String) -> bool:
	return value in book(id)[list]

## Adds value to one of the book's lists (areas, puzzles, items) and saves.
func mark(id: StringName, list: String, value: String) -> void:
	var l: Array = book(id)[list]
	if not value in l:
		l.append(value)
		save_game()
		marked.emit(id, list, value)

func set_event(id: StringName, key: String, value: Variant) -> void:
	book(id)["events"][key] = value
	save_game()

func reset() -> void:
	books = {}
	library = {"return_book": "", "return_pos": [], "areas": [], "wings": [], "found": []}
	location = "library"
	abilities = []

## True once a journey has begun, so the title offers to go on with it.
func has_journey() -> bool:
	if library.get("started", false) or not library.get("wings", []).is_empty() or not library.get("found", []).is_empty():
		return true
	return books.values().any(func(b): return b.entered)

func begin_journey() -> void:
	library["started"] = true
	save_game()

func save_game() -> bool:
	var data := {"version": VERSION, "books": books, "library": library, "location": location, "abilities": abilities}
	# write a temporary file first so a crash mid-write never destroys the old save
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("save failed: %s" % FileAccess.get_open_error())
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(save_path))
	if err != OK:
		push_error("save rename failed: %s" % err)
		return false
	saved.emit()
	return true

func load_game() -> bool:
	reset()
	if not FileAccess.file_exists(save_path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("books"):
		# keep the broken file for inspection and start clean rather than crash
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + ".broken"))
		push_warning("save file unreadable, starting fresh")
		return false
	for id in parsed.books:
		var s := _new_book()
		s.merge(parsed.books[id], true)
		books[id] = s
	library.merge(parsed.get("library", {}), true)
	location = parsed.get("location", "library")
	abilities = parsed.get("abilities", [])
	return true
