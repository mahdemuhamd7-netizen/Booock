class_name GreatClock
extends Node2D
## The face of the tower's great clock, seen from inside its chamber. It stands at five to twelve like
## every clock in the town. When the bells have rung in order its minute hand moves on by a little and
## stops again short of twelve.

const BRASS := Color(0.62, 0.52, 0.36)
const FROST := Color(0.72, 0.84, 0.95)
@export var radius := 170.0
@export var key := "bells"
var minute := 55.0

func _ready() -> void:
	if ProgressManager.has(WorldManager.current_id(), "puzzles", key):
		minute = 57.0

func nudge() -> void:
	create_tween().tween_property(self, "minute", 57.0, 2.5).set_trans(Tween.TRANS_SINE)

func _process(_delta: float) -> void:
	if minute > 55.0 and minute < 57.0 and OnScreen.near(self, 800.0):
		queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius + 30.0, Color(FROST, 0.04))
	draw_circle(Vector2.ZERO, radius + 14.0, Color(0.1, 0.1, 0.13))
	# seen from behind: the numerals' glass is lit by the moon outside
	draw_circle(Vector2.ZERO, radius, Color(0.16, 0.2, 0.27))
	for k in 12:
		var a := k * TAU / 12.0
		var d := Vector2(cos(a), sin(a))
		draw_line(Vector2.ZERO, d * radius, Color(0.08, 0.08, 0.1), 3.0)
		draw_circle(d * radius * 0.86, 7.0 if k % 3 == 0 else 4.0, Color(FROST, 0.55))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, BRASS, 6.0)
	draw_arc(Vector2.ZERO, radius * 0.7, 0.0, TAU, 48, BRASS.darkened(0.4), 3.0)
	# mirrored hands, as seen from inside
	var am := -(minute / 60.0 * TAU) - PI * 0.5
	var ah := -((11.0 + minute / 60.0) / 12.0 * TAU) - PI * 0.5
	draw_line(Vector2.ZERO, Vector2(cos(ah), sin(ah)) * radius * 0.5, Color(0.06, 0.06, 0.07), 12.0)
	draw_line(Vector2.ZERO, Vector2(cos(am), sin(am)) * radius * 0.8, Color(0.06, 0.06, 0.07), 7.0)
	draw_circle(Vector2.ZERO, 16.0, BRASS.darkened(0.2))
	draw_circle(Vector2.ZERO, 6.0, BRASS.lightened(0.2))
