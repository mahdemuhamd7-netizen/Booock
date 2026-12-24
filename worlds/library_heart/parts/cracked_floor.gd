class_name CrackedFloor
extends Node2D
## A stretch of cracked floor in the hall. It holds when walked on; a downward slash breaks it open for
## good, and the way drops straight into the archive below. One of the library's hidden places.

@export var key := "fallen_floor"
@export var size := Vector2(100, 40)
var _body: StaticBody2D
var _shape: CollisionShape2D
var _hit: HitArea
var broken := false

class HitArea extends Area2D:
	var floor_node: Node
	func struck() -> void:
		floor_node.struck()

func _ready() -> void:
	_body = StaticBody2D.new()
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.position = size * 0.5
	_body.add_child(_shape)
	add_child(_body)
	_hit = HitArea.new()
	_hit.floor_node = self
	_hit.collision_layer = 8
	_hit.collision_mask = 0
	_hit.add_to_group("pogo")
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(size.x, 50)   # reaches a little above the floor, where a falling slash meets it
	hs.shape = hr
	hs.position = Vector2(size.x * 0.5, -15)
	_hit.add_child(hs)
	add_child(_hit)
	if LibraryManager.found(key):
		_open()

## called by the Wanderer's downward slash through the hit area
func struck() -> void:
	if broken:
		return
	LibraryManager.find(key)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.land(global_position + Vector2(size.x * 0.5, 0), 900.0)
		fx.shards(Rect2(global_position, size), 34, Color(0.36, 0.31, 0.26), Vector2(0, -60))
		fx.ring(global_position + Vector2(size.x * 0.5, 0), 110.0, Fx.DUST, true)
		fx.shake(9.0)
	Sound.play(&"floor_break", global_position)
	Sound.play(&"secret", null, 0.0, -4.0)
	_open()

func _open() -> void:
	broken = true
	_shape.set_deferred("disabled", true)
	_hit.remove_from_group("pogo")
	queue_redraw()

func _draw() -> void:
	var stone := Color(0.19, 0.165, 0.14)
	if broken:
		# broken edges either side of the hole
		draw_rect(Rect2(Vector2(-4, 0), Vector2(8, 12)), stone.darkened(0.2))
		draw_rect(Rect2(Vector2(size.x - 4, 0), Vector2(8, 12)), stone.darkened(0.2))
		return
	draw_rect(Rect2(Vector2.ZERO, size), stone.darkened(0.4))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 5)), stone)
	var c := Color(0, 0, 0, 0.6)
	draw_polyline(PackedVector2Array([Vector2(8, 2), Vector2(30, 10), Vector2(44, 4), Vector2(66, 14), Vector2(92, 3)]), c, 2.0)
	draw_line(Vector2(44, 4), Vector2(50, 22), c, 1.5)
