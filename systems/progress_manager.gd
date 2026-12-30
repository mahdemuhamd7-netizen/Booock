extends Node
## Progress Manager: everything the player has done, saved to one JSON file.
## Each book keeps its own state; the library keeps where to put the Wanderer on return.

signal saved
signal marked(id: StringName, list: String, value: String)   ## a new entry, as a puzzle is solved

const VERSION := 1
var save_path := "user://save.json"
var books := {}          # id -> state, see _new_book()
var library := {"return_book": "", "return_pos": [], "areas": [], "wings": [], "found": [], "heard": {}}
var location := "library"
var abilities: Array = []   # lasting abilities earned, by id (see AbilityManager)

func _ready() -> void:
	load_game()

## the clock of the book he is in: it stops in the pause and once the book is finished
func _process(delta: float) -> void:
	if WorldManager.current_book and not WorldManager.busy and not book(WorldManager.current_id()).completed:
		book(WorldManager.current_id()).secs += delta

func _new_book() -> Dictionary:
	return {"unlocked": false, "entered": false, "completed": false, "areas": [], "puzzles": [], "items": [], "events": {}, "return_point": [],
		"secs": 0.0, "times": {}}      # how long he has been in it, and how long when each puzzle was solved; it stays in this file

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
		if list == "puzzles":
			book(id).times[value] = book(id).secs
		save_game()
		marked.emit(id, list, value)

func set_event(id: StringName, key: String, value: Variant) -> void:
	book(id)["events"][key] = value
	save_game()

func reset() -> void:
	books = {}
	library = {"return_book": "", "return_pos": [], "areas": [], "wings": [], "found": [], "heard": {}}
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
	f.flush()
	var wrote := f.get_error()
	f.close()
	if wrote != OK:      # a full phone: what was saved before stays as it was
		push_error("save failed: %s" % wrote)
		return false
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(save_path))
	if err != OK:
		push_error("save rename failed: %s" % err)
		return false
	saved.emit()
	return true

func load_game() -> bool:
	reset()
	if not FileAccess.file_exists(save_path):
		# Windows takes the old save away before the new one gets its name: the game may have been shut between the two
		for end in [".tmp", ".bak"]:
			if not _read(save_path + end).is_empty():
				_copy(save_path + end, save_path)
				break
	if not FileAccess.file_exists(save_path):
		return false
	var parsed := _read(save_path)
	if parsed.is_empty():
		# keep the broken file for inspection, and go on from the last one that could be read
		_copy(save_path, save_path + ".broken")
		parsed = _read(save_path + ".bak")
		push_warning("save file unreadable, " + ("starting fresh" if parsed.is_empty() else "using the one before it"))
		if parsed.is_empty():
			return false
	else:
		_copy(save_path, save_path + ".bak")
	for id in parsed.books:
		books[id] = _new_book()
		_take(books[id], parsed.books[id])
	_take(library, parsed.get("library"))
	location = str(parsed.get("location", "library"))
	if parsed.get("abilities") is Array:
		abilities = parsed.abilities
	return true

## a save file's words, or nothing if it is not a whole save
func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary or not json.data.get("books") is Dictionary:
		return {}
	return json.data

func _copy(from: String, to: String) -> void:
	DirAccess.copy_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))

## lays saved entries over the fresh ones; an entry of the wrong kind is left out, so it cannot stop the game later
func _take(fresh: Dictionary, stored: Variant) -> void:
	if not stored is Dictionary:
		return
	for k in stored:
		if not fresh.has(k) or typeof(fresh[k]) == typeof(stored[k]):
			fresh[k] = stored[k]
