class_name DashWall
extends Node2D
## A thin wall of stacked loose pages closing off a hidden room. Only a dash breaks through it; walking
## or slashing does nothing. Once broken it stays open.

@export var key := "top_reading_room"
@export var size := Vector2(30, 320)
var _shape: CollisionShape2D
var broken := false
var _t := 0.0

func _ready() -> void:
	var body := StaticBody2D.new()
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.position = Vector2(0, -size.y * 0.5)
	body.add_child(_shape)
	add_child(body)
	if LibraryManager.found(key):
		_open()

func _open() -> void:
	broken = true
	_shape.set_deferred("disabled", true)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_t += delta
	if broken:
		return
	var w := get_tree().get_first_node_in_group("wanderer") as Node2D
	if w and w.get("state") == Wanderer.State.DASH:
		var d := w.global_position - global_position
		if absf(d.x) < size.x * 0.5 + 16.0 and d.y < 4.0 and d.y > -size.y and signf(-d.x) == float(w.facing):
			LibraryManager.find(key)
			var fx := get_tree().get_first_node_in_group("fx") as Fx
			if fx:
				fx.scatter(global_position, size.y, 60)
				fx.letters(global_position + Vector2(0, -60), 14, Fx.PAPER, 60.0)
				fx.shake(6.0)
			Sound.play(&"pages_burst", global_position + Vector2(0, -40))
			Sound.play(&"secret", null, 0.0, -4.0)
			_open()
	if OnScreen.near(self, 700.0):
		queue_redraw()

func _draw() -> void:
	if broken:
		return
	var page := Color(0.82, 0.78, 0.7)
	for k in int(size.y / 10.0):
		var y := -size.y + k * 10.0
		var off := sin(k * 1.7 + _t * 0.6) * 3.0
		draw_rect(Rect2(Vector2(-size.x * 0.5 + off, y), Vector2(size.x, 8)), page.darkened(0.15 + 0.1 * (k % 3)))
