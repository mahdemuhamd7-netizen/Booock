class_name BookCatalogue
extends Resource
## Every book in the game. To add a book: make a BookData resource and add it here; no code changes.

@export var wings: Array[WingData] = []
@export var test_books: Array[BookData] = []

func all_books() -> Array[BookData]:
	var out: Array[BookData] = []
	for w in wings:
		out.append_array(w.books)
	out.append_array(test_books)
	return out
