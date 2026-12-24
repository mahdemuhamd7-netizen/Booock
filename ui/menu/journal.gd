class_name Journal
extends Control
## The Wanderer's journal: every book of the open wings as it stands now, wing by wing from the right.
## Books behind a seal keep their names to themselves.

const COLUMN := 158.0
const ROW := 124.0
const HEAD := 40.0
const ABILITIES := {&"dash": "الاندفاع"}

func _init() -> void:
	custom_minimum_size = Vector2(COLUMN * 6.0, HEAD + ROW * 3.0)
	mouse_filter = MOUSE_FILTER_IGNORE

static func summary() -> String:
	var done := 0
	var all := 0
	for wing in BookManager.wings():
		for b in wing.books:
			all += 1
			done += int(ProgressManager.book(b.id).completed)
	var places := LibraryLayout.HIDDEN.keys().filter(LibraryManager.found).size()
	var able := ABILITIES.keys().filter(AbilityManager.has).map(func(id): return ABILITIES[id])
	return "الكتب المكتملة: %d من %d    الأماكن المخفية: %d من %d    القدرات: %s" % [
		done, all, places, LibraryLayout.HIDDEN.size(), "، ".join(able) if able else "لا شيء بعد"]

func _draw() -> void:
	var wings := BookManager.wings()
	for i in wings.size():
		var x := size.x - COLUMN * (i + 1)
		var open := LibraryManager.wing_open(wings[i].id)
		_words(wings[i].display_name(), Vector2(x, 26), 22, wings[i].colour if open else Color(Ink.PAPER, 0.4))
		for k in wings[i].books.size():
			var b: BookData = wings[i].books[k]
			var state := BookCover.state_of(b)
			var foot := HEAD + ROW * k + 72.0
			BookCover.draw(self, b, Vector2(x + COLUMN * 0.5, foot), 62.0, state, 0.0, 0.0)
			_words(b.title if open else "؟", Vector2(x, foot + 26), 17, Color(Ink.PAPER, 0.95 if open else 0.4))
			_words(BookCover.STATE_NAME[state], Vector2(x, foot + 44), 14, BookCover.STATE_COLOUR[state])

func _words(s: String, at: Vector2, fs: int, colour: Color) -> void:
	draw_string(Ink.bold(), at, s, HORIZONTAL_ALIGNMENT_CENTER, COLUMN, fs, colour, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_RTL)
