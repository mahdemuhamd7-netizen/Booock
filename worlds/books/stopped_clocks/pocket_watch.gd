class_name PocketWatch
extends Interactable
## A pocket watch left on the roof of the clock house. Taking it gives the Wanderer the stopping of time:
## for a few breaths everything that moves by the town's clocks holds still around him.

const GOLD := Color(0.97, 0.74, 0.44)
var _t := 0.0

func _ready() -> void:
	prompt = "خذ الساعة"
	reach = 46.0
	if AbilityManager.has(&"time_stop"):
		queue_free()

func use(by: Node) -> void:
	AbilityManager.grant(&"time_stop")
	Sound.play(&"reveal", global_position)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.flash(global_position + Vector2(0, -16), 120.0, Fx.GOLD, 0.6)
		fx.ring(global_position + Vector2(0, -16), 70.0)
	used.emit(by)
	queue_free()

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	var y := -16.0 + sin(_t * 2.2) * 2.0
	SoftGlow.paint(self, Vector2(0, y), 46.0 + (8.0 if highlighted else 0.0), Color(GOLD, 0.35))
	draw_line(Vector2(0, y - 12), Vector2(0, y - 20), GOLD, 2.0)
	draw_arc(Vector2(0, y - 22), 3.0, 0, TAU, 10, GOLD, 1.5)
	ClockFace.draw_on(self, Vector2(0, y), 11.0, GOLD, Color(0.08, 0.07, 0.06), 11.0, 55.0)
