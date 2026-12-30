class_name Journal
extends Control
## The Wanderer's journal: every book of the open wings as it stands now, wing by wing in reading order (from the right in Arabic).
## Books behind a seal keep their names to themselves.

const COLUMN := 184.0
const ROW := 128.0
const HEAD := 34.0
const BAR := 30.0
const ABILITIES := {&"time_stop": "إيقاف الزمن", &"dash": "الاندفاع"}

func _init() -> void:
	custom_minimum_size = Vector2(COLUMN * 6.0, HEAD + ROW * 3.0 + BAR)
	mouse_filter = MOUSE_FILTER_IGNORE

static func finished() -> int:
	var done := 0
	for wing in BookManager.wings():
		for b in wing.books:
			done += int(ProgressManager.book(b.id).completed)
	return done

static func summary() -> String:
	var places := LibraryLayout.HIDDEN.keys().filter(LibraryManager.found).size()
	var able := ABILITIES.keys().filter(AbilityManager.has).map(func(id): return ABILITIES[id])
	return TranslationServer.translate("الكتب المكتملة: %d من %d    الأماكن المخفية: %d من %d    القدرات: %s") % [
		finished(), 18, places, LibraryLayout.HIDDEN.size(), TranslationServer.translate("، ").join(able.map(TranslationServer.translate)) if able else TranslationServer.translate("لا شيء بعد")]

func _draw() -> void:
	var wings := BookManager.wings()
	for i in wings.size():
		var x := size.x - COLUMN * (i + 1) if Lang.arabic() else COLUMN * i   # wing by wing in reading order
		var open := LibraryManager.wing_open(wings[i].id)
		_words(wings[i].display_name(), Vector2(x, 22), 24, wings[i].colour if open else Color(Ink.PAPER, 0.6))
		for k in wings[i].books.size():
			var b: BookData = wings[i].books[k]
			var state := BookCover.state_of(b)
			var foot := HEAD + ROW * k + 74.0
			BookCover.draw(self, b, Vector2(x + COLUMN * 0.5, foot), 62.0, state, 0.0, 0.0)
			_words(b.title if open else "؟", Vector2(x, foot + 25), 21, Color(Ink.PAPER, 0.95 if open else 0.5))
			var mins := int(ProgressManager.book(b.id).secs / 60.0)
			_words(BookCover.STATE_NAME[state] if mins == 0 else tr(BookCover.STATE_NAME[state]) + "  ·  " + tr("%d د") % mins, Vector2(x, foot + 45), 17, BookCover.STATE_COLOUR[state])

			# the journey as one line: a stroke for each book, lit once it is finished
			var w := size.x * 0.7 / 18.0
			var n := i * 3 + k
			var at := size.x * 0.15 + w * (17 - n if Lang.arabic() else n)
			var done: bool = state == BookCover.State.COMPLETED
			draw_line(Vector2(at + 3.0, size.y - 12.0), Vector2(at + w - 3.0, size.y - 12.0), wings[i].colour.lightened(0.25) if done else Color(Ink.PAPER, 0.18), 7.0 if done else 4.0)

func _words(s: String, at: Vector2, fs: int, colour: Color) -> void:
	s = tr(s)
	draw_string(Ink.bold(), at, s, HORIZONTAL_ALIGNMENT_CENTER, COLUMN, Lang.fit(Ink.bold(), s, fs, COLUMN - 8.0), colour, TextServer.JUSTIFICATION_NONE, Lang.direction())
