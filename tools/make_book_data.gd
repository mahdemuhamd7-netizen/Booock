extends SceneTree
## Writes the book data resources. Wing and book names are from the story file.
## Real books get their worlds one by one (BUILT); three test books have small test worlds.

const WINGS := [
	["الزمن", Color(0.92, 0.68, 0.36), ["الساعات المتوقفة", "أمس", "الغد"]],
	["الظلال", Color(0.56, 0.45, 0.78), ["الظل الحي", "الضوء الأخير", "المرايا السوداء"]],
	["الذاكرة", Color(0.86, 0.55, 0.5), ["الأسماء المفقودة", "المدينة النائمة", "الرسالة الأخيرة"]],
	["المادة", Color(0.42, 0.78, 0.74), ["المملكة الزجاجية", "المدينة الميكانيكية", "البحر المقلوب"]],
	["الأحلام", Color(0.6, 0.7, 0.95), ["الحديقة الأخيرة", "الطفل الذي ينسى النوم", "الأبواب السبعة"]],
	["الجناح المحذوف", Color(0.88, 0.87, 0.84), ["الكاتب المجهول", "الصفحة البيضاء", "بذرة الحبر"]],
]
## books whose worlds are built: id -> [scene, description]
const BUILT := {
	&"wing1_book1": ["res://worlds/books/stopped_clocks/stopped_clocks.tscn", "مدينة توقفت ساعاتها كلها قبل منتصف الليل بخمس دقائق."],
}
const TESTS := [
	["كتاب تجريبي ١", "عالم تجريبي فيه رافعة تفتح باب.", Color(0.5, 0.2, 0.14)],
	["كتاب تجريبي ٢", "عالم تجريبي فيه صفحات متناثرة للجمع.", Color(0.16, 0.32, 0.36)],
	["كتاب تجريبي ٣", "عالم تجريبي فيه ممر مخفي يتكشف.", Color(0.3, 0.22, 0.42)],
]

func _initialize() -> void:
	var cat := BookCatalogue.new()
	for w in WINGS.size():
		var wing := WingData.new()
		wing.id = w + 1
		wing.title = WINGS[w][0]
		wing.colour = WINGS[w][1]
		for b in 3:
			var book := BookData.new()
			book.id = StringName("wing%d_book%d" % [w + 1, b + 1])
			book.title = WINGS[w][2][b]
			book.wing_id = w + 1
			book.cover_colour = (WINGS[w][1] as Color).darkened(0.55)
			if BUILT.has(book.id):
				book.world_scene = BUILT[book.id][0]
				book.description = BUILT[book.id][1]
			ResourceSaver.save(book, "res://resources/books/wing_%d/%s.tres" % [w + 1, book.id])
			wing.books.append(load("res://resources/books/wing_%d/%s.tres" % [w + 1, book.id]))
		ResourceSaver.save(wing, "res://resources/books/wing_%d/wing.tres" % (w + 1))
		cat.wings.append(load("res://resources/books/wing_%d/wing.tres" % (w + 1)))
	for t in TESTS.size():
		var book := BookData.new()
		book.id = StringName("test_book_%d" % (t + 1))
		book.title = TESTS[t][0]
		book.description = TESTS[t][1]
		book.cover_colour = TESTS[t][2]
		book.unlocked_at_start = true
		book.world_scene = "res://worlds/books/test_book_%d/test_book_%d.tscn" % [t + 1, t + 1]
		ResourceSaver.save(book, "res://resources/books/test/%s.tres" % book.id)
		cat.test_books.append(load("res://resources/books/test/%s.tres" % book.id))
	cat.test_books.append(load("res://resources/books/test/severed_tale.tres"))
	print("catalogue: ", ResourceSaver.save(cat, "res://resources/books/catalogue.tres"))
	quit()
