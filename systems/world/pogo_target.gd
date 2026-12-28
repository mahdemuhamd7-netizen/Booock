class_name PogoTarget
extends Area2D
## Something to bounce off with the downward slash: a watch on a long chain. Not an enemy; it just rings and sways.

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
	var tall := radius * 4.7                       # its round case comes out as big as what he strikes
	draw_line(Vector2(0, -400), Vector2(sway, -tall * 0.6), Painted.INK, 4.0)
	draw_line(Vector2(0, -400), Vector2(sway, -tall * 0.6), Color(0.45, 0.33, 0.2), 1.5)
	SoftGlow.paint(self, Vector2(sway, 0), radius * 2.6, Color(0.97, 0.74, 0.44, 0.2 + 0.5 * _ring))
	Painted.mid(self, Painted.city("watch"), Vector2(sway, -tall * 0.11), tall)
