class_name Pickup
extends Area2D
## Something to collect (a page, a key). Once taken it is saved for this book and does not come back.

signal collected(key: String)

@export var key := "page"
var _t := 0.0

func _ready() -> void:
	if ProgressManager.has(WorldManager.current_id(), "items", key):
		queue_free()
		return
	var c := CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = 16.0
	c.shape = s
	add_child(c)
	body_entered.connect(_on_body)

func _on_body(b: Node) -> void:
	if b is Wanderer:
		ProgressManager.mark(WorldManager.current_id(), "items", key)
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if fx:
			fx.flash(global_position, 110.0, Fx.GOLD, 0.5)
			fx.ring(global_position, 60.0)
			fx.motes(global_position, 12)
			fx.letters(global_position, 7)
		Sound.play(&"pickup", global_position)
		collected.emit(key)
		queue_free()

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	var y := sin(_t * 2.5) * 3.0
	SoftGlow.paint(self, Vector2(0, y), 44.0 + sin(_t * 3.0) * 4.0, Color(0.97, 0.74, 0.44, 0.45))
	var a := _t * 0.8
	var x := Vector2(cos(a), sin(a) * 0.3) * 7.0
	var p := Vector2(0, y)
	draw_colored_polygon(PackedVector2Array([p - x + Vector2(0, -9), p + x + Vector2(0, -9), p + x + Vector2(0, 9), p - x + Vector2(0, 9)]), Color(0.93, 0.89, 0.8))
