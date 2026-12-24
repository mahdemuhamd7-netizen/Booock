class_name TimeBridge
extends StaticBody2D
## A bridge that stopped while it was falling. Once `key` is solved its stones go back to where they were,
## and only then does it bear weight. `size` is the finished bridge, from its left end.

@export var key := "clock_gate"
@export var size := Vector2(300, 16)
const STONES := 10

var _done := 0.0
var _shape := CollisionShape2D.new()

func _ready() -> void:
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.position = size * 0.5
	_shape.one_way_collision = true       # someone standing under it is never caught in the stone
	add_child(_shape)
	_done = 1.0 if is_whole() else 0.0
	_shape.disabled = _done < 1.0

func is_whole() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", key)

func _physics_process(delta: float) -> void:
	if not is_whole() or _done >= 1.0:
		return
	if _done == 0.0:
		Sound.play(&"gate", global_position)
	_done = move_toward(_done, 1.0, delta * 0.8)
	if _done >= 1.0:
		_shape.set_deferred("disabled", false)
		Sound.play(&"lift_stop", global_position)
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if fx:
			fx.shake(3.0)
			fx.motes(global_position + Vector2(size.x * 0.5, 0), 18, Fx.GOLD, size.x * 0.4)
	queue_redraw()

func _draw() -> void:
	var w := size.x / STONES
	for k in STONES:
		var t := ease(clampf(_done * 1.6 - k * 0.06, 0.0, 1.0), -2.0)
		var off := Vector2(sin(k * 2.7) * 16.0, 34.0 + 62.0 * absf(sin(k * 1.9))) * (1.0 - t)
		draw_set_transform(Vector2((k + 0.5) * w, size.y * 0.5) + off, sin(k * 3.1) * 0.9 * (1.0 - t))
		draw_rect(Rect2(-w * 0.5, -size.y * 0.5, w - 1.5, size.y), Color(0.27, 0.2, 0.16))
		draw_line(Vector2(-w * 0.5, -size.y * 0.5), Vector2(w * 0.5 - 1.5, -size.y * 0.5), StoppedClocks.BRONZE.darkened(0.1 if t >= 1.0 else 0.45), 2.0)
	draw_set_transform(Vector2.ZERO)
