extends Node
## Library Manager: the library as a place. Remembers where the Wanderer stood before entering a book
## so the library can put him back there.

signal place_found(key: String)

const LIBRARY_SCENE := "res://worlds/library_heart/library_heart.tscn"

func set_return(book_id: StringName, pos: Vector2) -> void:
	ProgressManager.library.return_book = String(book_id)
	ProgressManager.library.return_pos = [pos.x, pos.y]

## Where the Wanderer should appear in the library, or null for the normal start.
func return_position() -> Variant:
	var p: Array = ProgressManager.library.return_pos
	return Vector2(p[0], p[1]) if p.size() == 2 else null

func visit_area(area: String) -> void:
	if not area in ProgressManager.library.areas:
		ProgressManager.library.areas.append(area)
		ProgressManager.save_game()

## Wings open one after another: the first is open from the start, each next one once
## every book of the wing before it is finished. A broken seal stays broken.
func wing_complete(id: int) -> bool:
	var w := BookManager.wing(id)
	if w == null or w.books.is_empty():
		return false
	for b in w.books:
		if not ProgressManager.book(b.id).completed:
			return false
	return true

func wing_open(id: int) -> bool:
	if id == 6:                  # the deleted wing: only when the fifteen books before it are all finished
		return seal_broken(id) or range(1, 6).all(wing_complete)
	return id <= 1 or seal_broken(id) or wing_complete(id - 1)

func seal_broken(id: int) -> bool:
	return ("w%d" % id) in ProgressManager.library.get("wings", [])

func break_seal(id: int) -> void:
	if not seal_broken(id):
		ProgressManager.library.wings.append("w%d" % id)
		ProgressManager.save_game()

## Hidden places of the library, once found, stay found.
func found(key: String) -> bool:
	return key in ProgressManager.library.get("found", [])

func find(key: String) -> void:
	if not found(key):
		ProgressManager.library.found.append(key)
		ProgressManager.save_game()
		place_found.emit(key)
