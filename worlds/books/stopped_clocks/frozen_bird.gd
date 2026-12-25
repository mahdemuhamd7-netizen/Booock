class_name FrozenBird
extends PogoTarget
## A bird caught in mid-flight over the rooftops, as the story has them: it does not fall and does not fly.
## A downward slash on it bounces the Wanderer higher, so a row of them is a way up.

const INK := Color(0.08, 0.07, 0.06)
const EDGE := Color(0.97, 0.74, 0.44)
@export var face := 1.0

func _draw() -> void:
	var f := face
	var lift := _ring * 4.0
	# body, head, and two wings held high, as if the beat that would bring them down never came
	draw_colored_polygon(PackedVector2Array([Vector2(-12 * f, 2), Vector2(10 * f, -2), Vector2(14 * f, 2), Vector2(4 * f, 6)]), INK)
	draw_circle(Vector2(12 * f, -2), 4.0, INK)
	draw_colored_polygon(PackedVector2Array([Vector2(16 * f, -3), Vector2(21 * f, -1), Vector2(16 * f, 0)]), EDGE.darkened(0.3))
	for w in [Vector2(-2, -22 - lift), Vector2(-8, -18 - lift)]:
		draw_colored_polygon(PackedVector2Array([Vector2(-2 * f, 0), Vector2(w.x * f, w.y), Vector2(6 * f, -2)]), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-12 * f, 2), Vector2(-20 * f, -2), Vector2(-18 * f, 6)]), INK)
	draw_arc(Vector2.ZERO, radius + 4.0, 0, TAU, 20, Color(EDGE, 0.15 + 0.5 * _ring), 1.5, true)
