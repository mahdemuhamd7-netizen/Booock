extends Node2D
## A soft shadow on the ground under the Wanderer. It stays on the floor when he jumps, shrinking and
## fading the higher he goes, so his height over a ledge reads at a glance.

const REACH := 260.0
var _drop := 0.0          # how far below him the floor is, -1 when none is near
@onready var body: CharacterBody2D = get_parent()

func _ready() -> void:
	z_index = -1
	top_level = true

func _physics_process(_delta: float) -> void:
	var fall: int = body.get("fall") if body.get("fall") else 1
	var from := body.global_position + Vector2(0, -4 * fall)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, REACH * fall), body.collision_mask, [body.get_rid()])
	var hit := body.get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		_drop = -1.0
	else:
		_drop = (hit.position.y - body.global_position.y) * fall
		global_position = Vector2(body.global_position.x, hit.position.y)
	queue_redraw()

func _draw() -> void:
	if _drop < 0.0 or not body.visible:
		return
	var k := clampf(1.0 - _drop / REACH, 0.0, 1.0)
	for i in 3:
		var w := (15.0 - i * 4.0) * (0.55 + 0.45 * k)
		draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, w, Color(0, 0, 0, 0.14 * k))
	draw_set_transform(Vector2.ZERO)
