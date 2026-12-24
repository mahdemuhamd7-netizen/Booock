class_name PogoTarget
extends Area2D
## Something to bounce off with the downward slash: a hanging ink orb. Not an enemy; it just rings and sways.

@export var radius := 14.0
var _t := 0.0
var _ring := 0.0

func _ready() -> void:
	add_to_group("pogo")
	collision_layer = 8
	collision_mask = 0
	monitorable = true
	var c := CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = radius
	c.shape = s
	add_child(c)

func struck() -> void:
	_ring = 1.0

func _process(delta: float) -> void:
	_t += delta
	_ring = move_toward(_ring, 0.0, delta * 2.0)
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	var sway := sin(_t * 1.3) * 2.0
	draw_line(Vector2(0, -400), Vector2(sway, -radius), Color(0.2, 0.17, 0.14), 2.0)
	draw_circle(Vector2(sway, 0), radius + _ring * 6.0, Color(0.97, 0.74, 0.44, 0.15 + 0.3 * _ring))
	draw_circle(Vector2(sway, 0), radius, Color(0.08, 0.07, 0.06))
	draw_arc(Vector2(sway, 0), radius, 0, TAU, 24, Color(0.97, 0.74, 0.44, 0.8), 1.5, true)
