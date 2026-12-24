class_name BookExit
extends Interactable
## The way out of a book: the open page the Wanderer arrived through. Standing at it and pressing interact
## goes back to the library. Worlds can block it during story moments with GameManager flag "exit_blocked".

const PAGE := Color(0.93, 0.89, 0.8)
const GOLD := Color(0.97, 0.74, 0.44)
var _t := 0.0

func _ready() -> void:
	prompt = "عودة للمكتبة"
	reach = 50.0

func use(by: Node) -> void:
	if WorldManager.can_return():
		WorldManager.return_to_library()
	used.emit(by)

func _process(delta: float) -> void:
	_t += delta
	enabled = not GameManager.has_flag("exit_blocked")
	if OnScreen.near(self, 600.0):
		queue_redraw()

func _draw() -> void:
	var a := 1.0 if enabled else 0.35
	var w := sin(_t * 1.5) * 2.0
	draw_circle(Vector2(0, -40), 40.0 + (8.0 if highlighted else 0.0), GOLD * Color(1, 1, 1, 0.07 * a))
	# an open page standing upright, edges curling
	var left := PackedVector2Array([Vector2(0, -6), Vector2(-26, -10 + w), Vector2(-28, -70 - w), Vector2(0, -66)])
	var right := PackedVector2Array([Vector2(0, -6), Vector2(26, -10 - w), Vector2(28, -70 + w), Vector2(0, -66)])
	draw_colored_polygon(left, PAGE.darkened(0.12) * Color(1, 1, 1, a))
	draw_colored_polygon(right, PAGE * Color(1, 1, 1, a))
	for k in 5:
		var y := -58.0 + k * 9.0
		draw_line(Vector2(-22, y), Vector2(-5, y + 1), Color(0.2, 0.17, 0.14, 0.5 * a), 1.0)
		draw_line(Vector2(5, y + 1), Vector2(22, y), Color(0.2, 0.17, 0.14, 0.5 * a), 1.0)
	draw_line(Vector2(0, -6), Vector2(0, -66), GOLD * Color(1, 1, 1, a), 1.5)
