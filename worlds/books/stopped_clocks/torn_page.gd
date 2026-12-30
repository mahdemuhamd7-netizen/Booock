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
	Painted.post(self, Vector2(-5, -46), 46.0, 10.0)
	Painted.plank(self, Rect2(-26, -50, 52, 10))
	var y := sin(_t * 1.6) * 1.5
	draw_circle(Vector2(0, -60 + y), 34.0 + (6.0 if highlighted else 0.0), Color(FROST, 0.07))
	draw_set_transform(Vector2(0, -50 + y), sin(_t * 2.1) * (0.06 if highlighted else 0.03))
	Painted.stand(self, Painted.city("page"), Vector2.ZERO, 40.0)
	draw_set_transform(Vector2.ZERO)
