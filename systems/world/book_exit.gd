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
	# now and then a page lifts from the right and turns over to the left; faster while he stands at it
	var every := 1.4 if highlighted else 3.2
	var u := clampf(fmod(_t, every) / 0.8, 0.0, 1.0)
	if u < 1.0:
		var x := 26.0 * cos(u * PI)
		var rise := sin(u * PI) * 6.0
		var turning := PackedVector2Array([Vector2(0, -6), Vector2(x, -10 - rise), Vector2(x * 1.05, -70 - rise), Vector2(0, -66)])
		var shade := PAGE.darkened(0.06 + 0.12 * u)
		draw_colored_polygon(turning, shade * Color(1, 1, 1, a))
		draw_polyline(turning, GOLD.darkened(0.3) * Color(1, 1, 1, 0.5 * a), 1.0, true)
		if fmod(_t, every) < 0.05 and a > 0.5:
			var fx := get_tree().get_first_node_in_group("fx") as Fx
			if fx:
				fx.letters(global_position + Vector2(0, -50), 2, GOLD, 10.0)
