extends Node
## Book Manager: knows every book and wing from the catalogue resource.

const CATALOGUE := "res://resources/books/catalogue.tres"
var catalogue: BookCatalogue
var _by_id := {}

func _ready() -> void:
	catalogue = load(CATALOGUE)
	for b in catalogue.all_books():
		_by_id[b.id] = b

func get_book(id: StringName) -> BookData:
	return _by_id.get(id)

func wings() -> Array[WingData]:
	return catalogue.wings

func wing(id: int) -> WingData:
	for w in catalogue.wings:
		if w.id == id:
			return w
	return null

func can_enter(id: StringName) -> bool:
	var b := get_book(id)
	return b != null and b.has_world() and ProgressManager.is_unlocked(b)
