class_name AreaAir
extends Node2D
## What floats in the air of each place: embers in the hall, cold dust in the archive, sand in the Time
## wing, ash that falls upward in the Deleted one. One small emitter rides with the camera, so the cost
## is the same however large the library is; a change of place starts a new one while the old thins out.
## It only fills the open part of the room in view, never the rock around it.

## colour, how many, seconds alive, direction, speed, gravity, size
const PLACES := {
	"hall": [Color(1.0, 0.7, 0.36, 1.0), 39, 7.0, Vector2(0.3, -1), 16.0, -3.0, 0.104],
	"archive": [Color(0.66, 0.78, 1.0, 1.0), 39, 9.0, Vector2(0.4, 1), 10.0, 3.0, 0.085],
	"deep": [Color(0.45, 0.5, 0.95, 1.0), 24, 8.0, Vector2(0, -1), 14.0, -4.0, 0.171],
	"wing1": [Color(1.0, 0.8, 0.42, 1.0), 66, 4.5, Vector2(0.05, 1), 30.0, 6.0, 0.061],
	"wing2": [Color(0.6, 0.38, 0.9, 0.34), 21, 9.0, Vector2(1, -0.2), 20.0, 0.0, 0.5],
	"wing3": [Color(1.0, 0.56, 0.46, 1.0), 36, 7.0, Vector2(-0.6, -1), 20.0, -2.0, 0.123],
	"wing4": [Color(0.45, 1.0, 0.76, 1.0), 33, 3.0, Vector2(0, -1), 60.0, 36.0, 0.067],
	"wing5": [Color(0.74, 0.84, 1.0, 1.0), 45, 6.0, Vector2(1, 0.3), 6.0, 0.0, 0.114],
	"wing6": [Color(0.86, 0.86, 0.88, 1.0), 60, 7.0, Vector2(0.2, -1), 22.0, -8.0, 0.085],
}

var place := ""
var room := Rect2()          # the open space of the place; empty: wherever the camera looks
var _now: CPUParticles2D

func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	add_to_group("air")

func _how_many() -> int:
	return int(PLACES[place][1] * (0.7 if room.has_area() else 1.0) * Fx.share())

## The quality has changed under it.
func thin() -> void:
	if _now and _now.amount != _how_many():
		_now.amount = _how_many()

func enter(id: String, open_space := Rect2()) -> void:
	if id == place or not PLACES.has(id):
		return
	place = id
	room = open_space
	if _now:
		var old := _now
		old.emitting = false
		get_tree().create_timer(old.lifetime).timeout.connect(old.queue_free)
	var c: Array = PLACES[id]
	_now = CPUParticles2D.new()
	_now.use_parent_material = true
	_now.light_mask = 0
	_now.local_coords = false
	_now.texture = SoftGlow.texture()
	_now.amount = _how_many()
	_now.lifetime = c[2]
	_now.preprocess = c[2] * 0.6
	_now.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_now.direction = c[3]
	_now.spread = 35.0
	_now.initial_velocity_min = c[4] * 0.4
	_now.initial_velocity_max = c[4]
	_now.gravity = Vector2(0, c[5])
	_now.scale_amount_min = c[6] * 0.5
	_now.scale_amount_max = c[6] * 1.4
	var col: Color = c[0]
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([Color(col, 0), col, Color(col, col.a * 0.45), col, Color(col, 0)])
	_now.color_ramp = g
	add_child(_now)
	_fit()

func _process(_delta: float) -> void:
	if _now:
		_fit()

## Lays the emitter over the part of the room the camera sees, held back from the side the motes drift
## toward by about as far as they go, so they fade before they reach the floor or the ceiling.
func _fit() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var size := get_viewport_rect().size / cam.zoom * 1.15
	var seen := Rect2(cam.get_screen_center_position() - size * 0.5, size)
	if room.has_area():
		var c: Array = PLACES[place]
		var fall: float = c[3].normalized().y * c[4] * 0.7 * c[2] + 0.5 * c[5] * c[2] * c[2]
		fall = clampf(fall, -room.size.y * 0.45, room.size.y * 0.45)
		var open := room
		if fall > 0.0:
			open = open.grow_side(SIDE_BOTTOM, -fall)
		else:
			open = open.grow_side(SIDE_TOP, fall)
		seen = seen.intersection(open)
	_now.emitting = seen.has_area()
	if seen.has_area():
		_now.position = to_local(seen.get_center())
		_now.emission_rect_extents = seen.size * 0.5
