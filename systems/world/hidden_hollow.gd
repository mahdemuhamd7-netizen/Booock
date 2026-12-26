class_name HiddenHollow
extends Node2D
## A hollow under the floor that the street hides. From above it is only earth like the rest, with one board
## or grate a little unlike its neighbours. Held still and looking down, the Wanderer's gaze takes the
## camera down and the earth over the hollow thins away, so he sees what is under him. That board lets him
## drop through (down and jump), and a step inside lets him jump back up through it.

@export var room := Rect2(0, 14, 360, 166)      ## the hollow, from this node (its top is the floor line + 14)
@export var hatch := Rect2(40, 0, 60, 14)        ## the board he drops through
@export var ground := Color(0.15, 0.105, 0.09)   ## the floor's own colour, for the earth over it
@export_enum("cellar", "cistern") var style := "cellar"

const LIGHT := Color(0.97, 0.74, 0.44)
var seen := 0.0          ## 0 hidden, 1 open to the eye
var _t := 0.0

func _ready() -> void:
	z_index = 1
	var body := StaticBody2D.new()
	add_child(body)
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = hatch.size
	c.shape = s
	c.position = hatch.get_center()
	c.one_way_collision = true
	body.add_child(c)

func _process(delta: float) -> void:
	_t += delta
	var w := get_tree().get_first_node_in_group("wanderer") as Wanderer
	var want := 0.0
	if w:
		var local := w.global_position - global_position
		var over := local.x > room.position.x - 300.0 and local.x < room.end.x + 300.0
		if over:
			want = clampf(w.look_px / Wanderer.LOOK_DOWN_PX, 0.0, 1.0)
		if local.y > room.position.y + 4.0 and room.grow(20.0).has_point(local):
			want = 1.0
	seen = move_toward(seen, want, delta * 2.5)
	if OnScreen.near(self, 700.0, room.get_center()):
		queue_redraw()

func _draw() -> void:
	var r := room
	# inside: dark earth walls, roots coming through the ceiling, and what the place keeps
	draw_rect(r, Color(0.05, 0.04, 0.04))
	Textures.rect(self, r, Color(0.09, 0.07, 0.06), 0.45)
	for k in 7:
		var x := r.position.x + 20.0 + k * (r.size.x - 40.0) / 6.0
		var len := 14.0 + fmod(k * 13.0, 22.0)
		draw_line(Vector2(x, r.position.y), Vector2(x + sin(k * 2.0) * 4.0, r.position.y + len), Color(0.2, 0.15, 0.11), 1.5)
	match style:
		"cellar":
			# a shelf of old jars and a trunk: what a house keeps below
			draw_rect(Rect2(r.end.x - 150, r.position.y + 50, 120, 6), Color(0.28, 0.2, 0.14))
			for k in 5:
				var j := Vector2(r.end.x - 140 + k * 22, r.position.y + 50)
				draw_rect(Rect2(j + Vector2(0, -14 - (k % 2) * 4), Vector2(14, 14 + (k % 2) * 4)), [Color(0.5, 0.3, 0.2), Color(0.3, 0.4, 0.45), Color(0.55, 0.45, 0.3)][k % 3])
			var tr := Rect2(r.end.x - 120, r.end.y - 34, 64, 34)
			draw_rect(tr, Color(0.3, 0.2, 0.13))
			draw_rect(Rect2(tr.position, Vector2(tr.size.x, 8)), Color(0.36, 0.25, 0.17))
			draw_rect(Rect2(tr.get_center() - Vector2(4, 8), Vector2(8, 8)), Color(0.7, 0.56, 0.32))
		"cistern":
			# the city's cistern: its water still, and a drop held in the air above it, as time is
			var wy := r.end.y - 30.0
			draw_rect(Rect2(r.position.x, wy, r.size.x, 30), Color(0.12, 0.2, 0.26))
			draw_line(Vector2(r.position.x, wy), Vector2(r.end.x, wy), Color(0.6, 0.75, 0.85, 0.6), 1.5)
			for k in 3:
				var d := Vector2(r.position.x + 120 + k * 70, r.position.y + 40 + k * 20)
				draw_circle(d, 3.0, Color(0.7, 0.85, 0.95, 0.8))
				draw_circle(d + Vector2(-1, -1), 1.0, Color(1, 1, 1, 0.8))
	SoftGlow.paint(self, hatch.get_center() + Vector2(0, 30), 90.0, Color(LIGHT, 0.12))
	# the earth over it: the same as the rest of the floor until he looks
	if seen < 1.0:
		var cover := Rect2(r.position - Vector2(0, 0), r.size)
		draw_rect(cover, Color(ground, 1.0 - seen))
		Textures.rect(self, cover, Color(ground, 1.0 - seen), 0.6)
	# the board that is not like the others: a seam, a nail head, a little light coming up through it
	draw_rect(hatch, ground.lightened(0.06))
	for k in 3:
		var x := hatch.position.x + 6.0 + k * (hatch.size.x - 12.0) / 2.0
		draw_line(Vector2(x, hatch.position.y + 2), Vector2(x, hatch.end.y - 2), ground.darkened(0.35), 1.0)
	draw_line(hatch.position, Vector2(hatch.end.x, hatch.position.y), LIGHT.darkened(0.45), 2.0)
	draw_circle(hatch.position + Vector2(5, 5), 1.2, Color(0.5, 0.45, 0.4))
	draw_line(Vector2(hatch.position.x + 2, hatch.end.y), Vector2(hatch.end.x - 2, hatch.end.y), Color(LIGHT, 0.12 + 0.06 * sin(_t * 2.0) + 0.3 * seen), 1.5)
