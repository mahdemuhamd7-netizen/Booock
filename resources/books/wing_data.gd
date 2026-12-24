class_name WingData
extends Resource
## One wing of the library and its three books (story file, page 3 onwards).

@export var id := 1
@export var title := ""
@export var colour := Color(0.95, 0.72, 0.42)   ## the wing's one dominant colour
@export var books: Array[BookData] = []
