class_name GrayPerson
extends Node2D
## A placeholder for one of the library's people, standing where they will live: a plain hooded shape in
## their colour with their name over it. No lines are given to them until their scenes are written.

@export var title := ""
@export var colour := Color(0.6, 0.6, 0.6)
@export var reserved := false   # a place kept, with no role yet (the Last Knight)
var _font: Font
var _t := 0.0

func _ready() -> void:
	_font = load("res://resources/fonts/Amiri-Regular.ttf")

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	var a := 0.45 if reserved else 1.0
	var bob := sin(_t * 1.4) * 1.0
	var body := PackedVector2Array([Vector2(-16, 0), Vector2(-12, -48 + bob), Vector2(-7, -66 + bob), Vector2(7, -66 + bob), Vector2(12, -48 + bob), Vector2(16, 0)])
	draw_colored_polygon(body, colour.darkened(0.5) * Color(1, 1, 1, a))
	draw_polyline(body, colour * Color(1, 1, 1, a), 2.0)
	draw_circle(Vector2(0, -56 + bob), 6.0, Color(0.02, 0.02, 0.02, a))
	if reserved:
		for k in 6:
			draw_line(Vector2(-16 + k * 6, 0), Vector2(-14 + k * 6, -2), colour, 1.0)
	var w := _font.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, 18).x
	draw_string(_font, Vector2(-w * 0.5, -84), title, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, colour * Color(1, 1, 1, 0.9 * a))
