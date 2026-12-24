class_name ClockWheel
extends Interactable
## A hand wheel that turns one hand of the court's clock by a mark each time. Its spokes are drawn like
## the hand it moves: short and thick for the hours, long and thin for the minutes.

@export_enum("hour", "minute") var moves := "hour"
@export var clock_path: NodePath
var _angle := 0.0
var _want := 0.0

func _ready() -> void:
	prompt = "الساعات" if moves == "hour" else "الدقائق"
	reach = 46.0

func use(by: Node) -> void:
	(get_node(clock_path) as ShadowClock).turn(moves)
	_want += TAU / 12.0
	used.emit(by)

func _process(delta: float) -> void:
	enabled = not (get_node(clock_path) as ShadowClock).is_solved()
	_angle = lerpf(_angle, _want, 1.0 - exp(-delta * 12.0))
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	var c := Vector2(0, -40)
	var rim := StoppedClocks.BRONZE if highlighted else StoppedClocks.BRONZE.darkened(0.35)
	draw_rect(Rect2(-5, -40, 10, 40), Color(0.11, 0.085, 0.07))
	if highlighted:
		SoftGlow.paint(self, c, 60.0, Color(1.0, 0.75, 0.42, 0.35))
	draw_circle(c, 22.0, Color(0.1, 0.075, 0.06))
	draw_circle(c, 22.0, rim, false, 4.0, true)
	for k in 4:
		draw_line(c, c + Vector2.from_angle(_angle + k * TAU / 4.0) * 20.0, rim.darkened(0.3), 2.0)
	var thick := moves == "hour"
	draw_line(c, c + Vector2.from_angle(_angle - PI * 0.5) * (12.0 if thick else 19.0), rim.lightened(0.35), 6.0 if thick else 3.0, true)
