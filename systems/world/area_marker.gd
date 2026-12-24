class_name AreaMarker
extends Area2D
## Marks part of a book as discovered when the Wanderer walks in. Saved for this book.

signal discovered(key: String)

@export var key := "area"
@export var size := Vector2(200, 160)

func _ready() -> void:
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = size
	c.shape = s
	c.position = Vector2(0, -size.y * 0.5)
	add_child(c)
	body_entered.connect(func(b: Node):
		if b is Wanderer and not found():
			ProgressManager.mark(WorldManager.current_id(), "areas", key)
			discovered.emit(key))

func found() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "areas", key)
