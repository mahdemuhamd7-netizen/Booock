extends CanvasLayer
## All eighteen books, at their real sizes, in each of their four states, for review:
## -- --book-gallery (saves /tmp/book_gallery.png and quits).

var _t := 0.0

class Sheet extends Control:
	var t := 0.0
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.065, 0.055))
		var font := load("res://resources/fonts/Amiri-Bold.ttf") as Font
		var states := [BookCover.State.LOCKED, BookCover.State.AVAILABLE, BookCover.State.IN_PROGRESS, BookCover.State.COMPLETED]
		var names := ["مقفول", "متاح", "بالطريق", "مكتمل"]
		var books: Array = []
		for w in BookManager.wings():
			for b in w.books:
				books.append(b)
		for row in 4:
			var y := 150.0 + row * 160.0
			draw_string(font, Vector2(1200, y - 40), names[row], HORIZONTAL_ALIGNMENT_RIGHT, 70, 20, Color(0.9, 0.85, 0.75))
			for i in books.size():
				var b: BookData = books[i]
				var x := 40.0 + i * 64.0
				BookCover.draw(self, b, Vector2(x, y), BookCover.height_of(b) * 0.9, states[row], 0.0, t)
		# one opening, as when the Wanderer comes near
		draw_string(font, Vector2(20, 700), "لما تقرب: الغلاف ينفتح شوية", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.9, 0.85, 0.75))
		for k in 4:
			var b: BookData = books[17 - k * 5]
			BookCover.draw(self, b, Vector2(420 + k * 90.0, 712), 80.0, BookCover.State.AVAILABLE, k / 3.0, t)

func _ready() -> void:
	layer = 50
	var s := Sheet.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(s)
	_snap.call_deferred()

func _snap() -> void:
	for i in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/book_gallery.png")
	get_tree().quit()
