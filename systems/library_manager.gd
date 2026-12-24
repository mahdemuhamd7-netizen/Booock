extends Node
## Library Manager: the library as a place. Remembers where the Wanderer stood before entering a book
## so the library can put him back there.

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
