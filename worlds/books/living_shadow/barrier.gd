class_name Barrier
extends StaticBody2D
## Something solid that can give way: a door, bars, a shadow lying across a gap, a bridge that comes up. It may
## stand for both, for the Wanderer alone, or for his shadow alone. It never closes on anyone standing in it.

enum Look { DOOR, BARS, SHADOW, BRIDGE, SHADOW_DOOR, SHY }
var box := Rect2()
var look := Look.DOOR
var open := false
var one_way := false               ## he may push back through it leftward, so no room can shut him in
var through := false               ## a shelf: leapt onto from below
var moved := 0.0                   # how far gone it is, in the drawing
var _shape := CollisionShape2D.new()
var _t := 0.0

func _init(r := Rect2(), l := Look.DOOR, layer := 1) -> void:
	box = r
	look = l
	collision_layer = layer
	collision_mask = 0

func _ready() -> void:
	var s := RectangleShape2D.new()
	s.size = box.size
	_shape.shape = s
	_shape.position = box.get_center()
	_shape.one_way_collision = through
	add_child(_shape)
	moved = 1.0 if open else 0.0
	_shape.disabled = open

func world() -> LivingShadow:
	return get_tree().get_first_node_in_group("living_shadow") as LivingShadow

func _holds(b: CharacterBody2D) -> bool:
	return Rect2(global_position + box.position, box.size).intersects(Rect2(b.global_position + Vector2(-10, -44), Vector2(20, 43)))

func gone() -> bool:
	return _shape.disabled

func _physics_process(_delta: float) -> void:
	var w := world()
	var want := open
	if one_way and not want:
		var d := w.wanderer.global_position - global_position
		want = d.x > box.end.x and d.x < box.end.x + 26.0 and absf(d.y - box.end.y) < 120.0 and Input.get_axis("move_left", "move_right") < 0.0
	if not want and _shape.disabled:
		want = (collision_layer & w.wanderer.collision_mask and _holds(w.wanderer)) or (collision_layer & w.shade.collision_mask and w.shade.alive and _holds(w.shade))
	if want != _shape.disabled:
		_shape.disabled = want
		if look in [Look.DOOR, Look.BARS, Look.SHADOW_DOOR, Look.SHY]:
			Sound.play(&"gate", global_position + box.get_center(), 0.05, -8.0)

func _process(delta: float) -> void:
	_t += delta
	moved = move_toward(moved, 1.0 if _shape.disabled else 0.0, delta * 5.0)
	if OnScreen.near(self, 900.0, box.get_center()):
		queue_redraw()

func _draw() -> void:
	var up := box.size.y * moved
	match look:
		Look.DOOR:
			var r := Rect2(box.position, Vector2(box.size.x, maxf(6.0, box.size.y - up)))
			draw_rect(r, Color(0.26, 0.2, 0.2))
			draw_rect(r, Color(0.45, 0.36, 0.32), false, 2.0)
			var y := r.position.y + 14.0
			while y < r.end.y - 8.0:
				draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0.12, 0.09, 0.1), 2.0)
				y += 24.0
		Look.BARS:
			var n := maxi(2, int(maxf(box.size.x, box.size.y) / 14.0))
			var col := Color(0.62, 0.52, 0.4, 1.0)
			if box.size.x > box.size.y:
				draw_rect(Rect2(box.position, Vector2(box.size.x, 3)), col)
				for k in n + 1:
					draw_rect(Rect2(box.position.x + k * (box.size.x - 3.0) / n, box.position.y, 3, box.size.y), col.darkened(0.2))
			else:
				for k in 3:
					draw_rect(Rect2(box.position.x + k * (box.size.x - 3.0) / 2.0, box.position.y, 3, maxf(6.0, box.size.y - up)), col)
				var y := box.position.y + 10.0
				while y < box.end.y - up:
					draw_line(Vector2(box.position.x, y), Vector2(box.end.x, y), col.darkened(0.25), 2.0)
					y += 34.0
		Look.SHADOW:
			_dark(box, 1.0 - moved)
		Look.SHADOW_DOOR:
			_dark(Rect2(box.position, Vector2(box.size.x, maxf(5.0, box.size.y - up))), 1.0)
		Look.SHY:
			# a door with one eye, which it opens only in the dark
			var r := Rect2(box.position, Vector2(box.size.x, maxf(6.0, box.size.y - up)))
			draw_rect(r, Color(0.2, 0.14, 0.27))
			draw_rect(r, LivingShadow.SHADE.darkened(0.3), false, 2.0)
			var e := Vector2(box.get_center().x, box.position.y - 14.0)
			draw_circle(e, 13.0, Color(0.09, 0.07, 0.13))
			if moved > 0.5:
				draw_circle(e, 8.0, LivingShadow.SHADE.lightened(0.3), true, -1.0, true)
				draw_circle(e, 3.5, Color(0.05, 0.03, 0.1))
			else:
				draw_arc(e + Vector2(0, -3), 8.0, 0.3, PI - 0.3, 10, LivingShadow.SHADE, 2.5)
		Look.BRIDGE:
			var a := 1.0 - moved
			var r := Rect2(box.position + Vector2(0, 60.0 * moved), box.size)
			draw_rect(r, Color(0.4, 0.3, 0.24, a))
			draw_line(r.position, Vector2(r.end.x, r.position.y), Color(LivingShadow.LAMP, a), 2.0)
			var x := r.position.x + 22.0
			while x < r.end.x:
				draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0.14, 0.1, 0.1, a), 2.0)
				x += 22.0

## a solid shadow: black, with an edge that breathes
func _dark(r: Rect2, a: float) -> void:
	draw_rect(r, Color(0.05, 0.03, 0.1, 0.95 * a))
	draw_rect(r, Color(LivingShadow.SHADE, a * (0.6 + 0.2 * sin(_t * 2.0))), false, 2.0)
