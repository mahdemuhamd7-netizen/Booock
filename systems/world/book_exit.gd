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
	SoftGlow.paint(self, Vector2(0, -40), 84.0 + (16.0 if highlighted else 0.0), Color(GOLD, 0.3 * a))
	Painted.stand(self, Painted.city("book"), Vector2(0, -4 + w * 0.5), 66.0, Color(0.9, 0.87, 0.84, a))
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
