class_name HiddenWall
extends Node2D
## A wall that looks solid but hides a passage. It fades once the area `key` is discovered,
## and stays faded on later visits. It has no collision: walking into it is how you find it.

@export var key := "secret"
@export var size := Vector2(160, 200)
@export var colour := Color(0.2, 0.16, 0.24)
var _a := 1.0

func _ready() -> void:
	if ProgressManager.has(WorldManager.current_id(), "areas", key):
		_a = 0.18

func _process(delta: float) -> void:
	if ProgressManager.has(WorldManager.current_id(), "areas", key):
		_a = move_toward(_a, 0.18, delta * 1.5)
	if OnScreen.near(self, 900.0):
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2(0, -size.y), size), colour * Color(1, 1, 1, _a))
	for k in int(size.y / 22.0):
		var y := -size.y + k * 22.0
		draw_line(Vector2(0, y), Vector2(size.x, y), colour.darkened(0.3) * Color(1, 1, 1, _a), 2.0)
