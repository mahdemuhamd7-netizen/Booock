class_name CityFront
extends Node2D
## The nearest layer, in front of the street and below it: railings, half-sunk gears and bollards in dark
## silhouette, passing faster than the street. Kept below the walking line so it never hides him.

@export var length := 18000.0
const INK := Color(0.035, 0.03, 0.03)

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var x := 200.0
	while x < length:
		match rng.randi() % 3:
			0:   # a length of railing
				var w := rng.randf_range(160.0, 260.0)
				draw_rect(Rect2(x, 652, w, 6), INK)
				var k := 0.0
				while k <= w:
					draw_rect(Rect2(x + k, 652, 4, 120), INK)
					draw_circle(Vector2(x + k + 2, 650), 4.0, INK)
					k += 22.0
			1:   # a great gear sunk in the cobbles
				var c := Vector2(x, 760)
				var r := rng.randf_range(70.0, 110.0)
				var pts := PackedVector2Array()
				for t in 28:
					pts.append(c + Vector2.from_angle(t * TAU / 28.0) * (r + (10.0 if t % 2 == 0 else 0.0)))
				draw_colored_polygon(pts, INK)
				draw_circle(c, r * 0.35, Color(0.08, 0.065, 0.055))
			_:   # two bollards and a chain between them
				draw_rect(Rect2(x, 640, 16, 140), INK)
				draw_rect(Rect2(x + 120, 640, 16, 140), INK)
				var prev := Vector2(x + 8, 650)
				for t in 13:
					var p := Vector2(x + 8 + t * 10.0, 650 + sin(t / 12.0 * PI) * 22.0)
					draw_line(prev, p, INK, 3.0)
					prev = p
		x += rng.randf_range(700.0, 1300.0)
