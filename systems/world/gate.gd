class_name Gate
extends StaticBody2D
## A gate that rises once the puzzle with `key` is solved in this book, and stays open on later visits.

@export var key := "lever"
@export var size := Vector2(24, 140)
@export var colour := Color(0.25, 0.2, 0.17)
var _open := 0.0
var _shape: CollisionShape2D

func _ready() -> void:
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.position = Vector2(0, -size.y * 0.5)
	add_child(_shape)
	if is_open():
		_open = 1.0
		_shape.disabled = true

func is_open() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", key)

func _physics_process(delta: float) -> void:
	if is_open() and _open < 1.0:
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if _open == 0.0:
			Sound.play(&"gate", global_position)
			if fx:
				fx.shake(4.0)
		if fx:   # grit falling as it grinds up
			fx.shards(Rect2(global_position + Vector2(-size.x * 0.5, -size.y), Vector2(size.x, 4)), 1, colour.lightened(0.2), Vector2(0, 20))
		_open = move_toward(_open, 1.0, delta * 1.6)
		_shape.set_deferred("disabled", true)
	if OnScreen.near(self, 700.0):
		queue_redraw()

func _draw() -> void:
	var h := size.y * (1.0 - _open)
	if h > 1.0:
		draw_rect(Rect2(Vector2(-size.x * 0.5, -size.y), Vector2(size.x, h)), colour)
		for k in int(h / 18.0):
			draw_line(Vector2(-size.x * 0.5, -size.y + k * 18.0 + 9.0), Vector2(size.x * 0.5, -size.y + k * 18.0 + 9.0), colour.lightened(0.15), 1.5)
