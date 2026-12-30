class_name NextWay
extends Node2D
## Pages with a light on them fly from the stone index to the next book not yet finished, along the way a reader
## can take himself: up or down the stairs, in at the wing's door, to the book on its stand.

const L := preload("res://resources/library/library_layout.gd")
const APART := 115.0
const SPEED := 95.0
const MID := 4200.0

var book: BookData
var way := Curve2D.new()
var _t := 0.0

## The first book, in reading order, that is open and not finished; null when there is none.
static func next_book() -> BookData:
	for b in BookManager.catalogue_order():
		if not ProgressManager.book(b.id).completed:
			return b if BookManager.is_open(b) else null
	return null

func _ready() -> void:
	light_mask = 2
	book = next_book()
	if book == null:
		queue_free()
		return
	var wd: Array = L.WINGS[book.wing_id]
	var side: float = wd[1]
	var stand: Array = L.STANDS[BookManager.wing(book.wing_id).books.find(book)]
	var foot: float = L.storey_y(wd[0])
	way.add_point(Vector2(MID + side * 110.0, 560))
	match wd[0]:
		"upper":      # over the ledges, one after another
			for p in [[420.0, 480.0], [520.0, 335.0], [370.0, 275.0], [520.0, 215.0], [370.0, 155.0], [520.0, 90.0], [700.0, 10.0]]:
				way.add_point(Vector2(MID + side * p[0], p[1]))
		"lower":      # down the winding stair, at the left
			for p in [Vector2(3400, 560), Vector2(3170, 600), Vector2(3170, 1110)]:
				way.add_point(p)
		"deep":       # down the lift
			for p in [Vector2(5150, 560), Vector2(5300, 600), Vector2(5300, 1660)]:
				way.add_point(p)
	way.add_point(Vector2(wd[2], foot - 60.0))
	way.add_point(Vector2(wd[2] + side * maxf(120.0, stand[0] - 200.0), foot + stand[1] - 80.0))
	way.add_point(Vector2(wd[2] + side * stand[0], foot + stand[1] - 60.0))

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var long := way.get_baked_length()
	var seen := get_viewport_rect().grow(60.0)
	var to_view := get_global_transform_with_canvas()
	for i in int(long / APART):
		var s := fmod(i * APART + _t * SPEED, long)
		var p := way.sample_baked(s) + Vector2(0, sin(_t * 1.7 + i * 2.3) * 9.0)
		if not seen.has_point(to_view * p):
			continue
		var a := minf(1.0, minf(s, long - s) / 90.0)
		SoftGlow.paint(self, p, 46.0, Color(1.0, 0.82, 0.48, 0.62 * a))
		draw_set_transform(p, sin(_t * 1.3 + i) * 0.5, Vector2(0.35 + 0.65 * absf(cos(_t * 2.1 + i * 1.1)), 1.0))
		Painted.mid(self, Painted.city("note"), Vector2.ZERO, 25.0, Color(1.0, 0.95, 0.82, a))
		draw_set_transform(Vector2.ZERO)
