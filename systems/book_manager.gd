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

## the eighteen, from the first book of the first wing to the last of the sixth
func catalogue_order() -> Array:
	var out := []
	for w in catalogue.wings:
		out.append_array(w.books)
	return out

func wing(id: int) -> WingData:
	for w in catalogue.wings:
		if w.id == id:
			return w
	return null

## A wing's books open with their wing; the test shelf's books go by their own flag.
func is_open(b: BookData) -> bool:
	return b != null and (ProgressManager.is_unlocked(b) or (b.wing_id > 0 and LibraryManager.wing_open(b.wing_id)))

func can_enter(id: StringName) -> bool:
	var b := get_book(id)
	return b != null and b.has_world() and is_open(b)
