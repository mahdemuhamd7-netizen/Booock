class_name TornPage
extends Interactable
## The torn page in the clock's chamber. Reading it finishes the book.

signal read
const PAGE := Color(0.88, 0.86, 0.8)
const FROST := Color(0.72, 0.84, 0.95)
var _t := 0.0

func _ready() -> void:
	prompt = "اقرا الصفحة"
	reach = 50.0

func use(by: Node) -> void:
	read.emit()
	used.emit(by)

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	# a reading stand with a page lying open on it, its lower edge torn away
	draw_line(Vector2(0, 0), Vector2(0, -40), Color(0.15, 0.12, 0.1), 4.0)
	draw_line(Vector2(-12, 0), Vector2(12, 0), Color(0.15, 0.12, 0.1), 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-26, -40), Vector2(26, -40), Vector2(20, -52), Vector2(-20, -52)]), Color(0.18, 0.14, 0.11))
	var y := sin(_t * 1.6) * 1.5
	draw_circle(Vector2(0, -60 + y), 34.0 + (6.0 if highlighted else 0.0), Color(FROST, 0.07))
	# a draught from the tower's windows lifts its torn edge a little
	var f := func(k: float) -> float: return sin(_t * 4.2 + k * 1.7) * (2.4 if highlighted else 1.2)
	var page := PackedVector2Array([Vector2(-18, -50 + y), Vector2(18, -50 + y), Vector2(16, -76 + y + f.call(0.0)), Vector2(8, -72 + y + f.call(1.0)), Vector2(2, -78 + y + f.call(2.0)), Vector2(-6, -73 + y + f.call(3.0)), Vector2(-16, -77 + y + f.call(4.0))])
	draw_colored_polygon(page, PAGE)
	for k in 3:
		draw_line(Vector2(-13, -56 - k * 5 + y), Vector2(13, -56 - k * 5 + y), Color(0.25, 0.22, 0.2, 0.6), 1.0)
