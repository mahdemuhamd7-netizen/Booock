class_name BookWorld
extends Node2D
## Base for every book's world. Puts the Wanderer at the book's entry point, names the place in the HUD,
## and builds simple ground from `ground` rectangles. Each book's own scene adds its puzzles and secrets.

@export var book_id: StringName
@export var ground: Array[Rect2] = []
@export var ground_colour := Color(0.12, 0.1, 0.09)
@export var edge_colour := Color(0.97, 0.74, 0.44)
@export var sky_colour := Color(0.05, 0.045, 0.04)
@export var width := 2000.0
@export var air := ""   ## what floats in the air here (AreaAir); empty: the wing's own

@onready var wanderer: Wanderer = $Wanderer

func _ready() -> void:
	var data := BookManager.get_book(book_id)
	if WorldManager.current_book == null:
		WorldManager.adopt(data)
	var entry := get_node_or_null(String(data.entry_point)) as Node2D
	if entry:
		wanderer.global_position = entry.global_position
		wanderer.reset_physics_interpolation()
	$UI/HUD.show_title(data.title)
	AbilityManager.apply(wanderer, $UI/TouchControls)
	# a book sounds and breathes like the wing it stands in; the test shelf like the hall
	var place := "wing%d" % data.wing_id if data.wing_id > 0 else "hall"
	Sound.ambience(place)
	var drift := AreaAir.new()
	add_child(drift)
	drift.enter(air if air != "" else place)
	add_child(Grade.new())
	$UI/Fade.modulate.a = 0.0
	var cam := wanderer.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.limit_right = int(width)
		cam.zoom = Vector2.ONE * 1.25
		cam.reset_smoothing.call_deferred()
	for r in ground:
		var b := StaticBody2D.new()
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = r.size
		c.shape = s
		c.position = r.get_center()
		b.add_child(c)
		add_child(b)

func _draw() -> void:
	draw_rect(Rect2(-400, -600, width + 800, 2000), sky_colour)
	for r in ground:
		draw_rect(r, ground_colour)
		draw_line(r.position, Vector2(r.end.x, r.position.y), edge_colour.darkened(0.4), 2.0)
