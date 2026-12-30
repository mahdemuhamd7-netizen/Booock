class_name TomorrowBackdrop
extends YesterdayBackdrop
## The town of tomorrow at first light: a town still being built. Slender towers stand in their
## scaffolds, and above the finished storeys the ones to come are only posts and beams. The sky is the
## sky before sunrise, deep blue above, warming to gold at the hills, and the sun is coming up on the right,
## the way the book's cover shows it.

func _sky() -> Texture2D:
	return preload("res://worlds/books/tomorrow/art/sky.webp")

func _top() -> Color:
	return Color(0.15, 0.13, 0.27)

func _houses() -> Array:
	return ["house_high", "house_dome", "crane", "house_glass"].map(func(n): return Painted.of("res://worlds/books/tomorrow/art/%s.png", n))

## the nearest layer: posts with a rope from one to the next, and trestles, below the walking line
func _front(rng: RandomNumberGenerator) -> void:
	const INK := Color(0.03, 0.03, 0.06)
	var x := 200.0
	while x < length:
		if rng.randf() < 0.5:
			for k in 4:
				var px := x + k * 84.0
				draw_rect(Rect2(px, 684, 7, 390), INK)
				if k < 3:
					var rope := PackedVector2Array()
					for i in 9:
						rope.append(Vector2(px + 3 + i * 10.5, 692.0 + sin(i * PI / 8.0) * 22.0))
					draw_polyline(rope, INK, 3.0)
		else:
			draw_rect(Rect2(x, 690, 190, 10), INK)
			for side: float in [28.0, 162.0]:
				draw_line(Vector2(x + side, 696), Vector2(x + side - 50, 1070), INK, 8.0)
				draw_line(Vector2(x + side, 696), Vector2(x + side + 50, 1070), INK, 8.0)
		x += rng.randf_range(700.0, 1200.0)
