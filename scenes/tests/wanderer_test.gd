extends Node2D
## Test room for the Wanderer: long floor, a wall, a ledge. Used by tests/test_wanderer.gd.

const FLOOR_Y := 600.0
const WALL_X := 1500.0

func _ready() -> void:
	_box(Rect2(-500, FLOOR_Y, 2600, 200))
	_box(Rect2(WALL_X, FLOOR_Y - 300, 60, 300))
	_box(Rect2(900, FLOOR_Y - 95, 160, 12))

func _box(r: Rect2) -> void:
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	b.add_child(c)
	add_child(b)

func _draw() -> void:
	draw_rect(Rect2(-500, FLOOR_Y, 2600, 200), Color(0.2, 0.18, 0.16))
	draw_rect(Rect2(WALL_X, FLOOR_Y - 300, 60, 300), Color(0.25, 0.22, 0.2))
	draw_rect(Rect2(900, FLOOR_Y - 95, 160, 12), Color(0.3, 0.25, 0.2))
