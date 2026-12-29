class_name YesterdayBackdrop
extends Node2D
## One still layer of the town of yesterday: the sun low over the roofs (the book's own sign), and the clay
## town, its domes and wind towers and lattice windows, with someone still up behind them. Painted by
## tools/draw_art.py and laid once; Parallax2D parents move the layers.

const ART := "res://worlds/books/yesterday/art/%s.png"

@export var tint := Color(0.16, 0.1, 0.11)
@export var base := 640.0
@export var tallest := 320.0
@export var length := 6000.0
@export var seed := 5
@export var sky := false
@export var front := false

func _draw() -> void:
	if sky:
		Painted.sky(self, _sky(), _top())
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	if front:
		_front(rng)
		return
	Painted.row(self, _houses(), rng, base, tallest, length, tint, 90.0)

func _sky() -> Texture2D:
	return preload("res://worlds/books/yesterday/art/sky.webp")

func _top() -> Color:
	return Color(0.13, 0.065, 0.085)

func _houses() -> Array:
	return ["house_dome", "house_wind", "house_shop"].map(func(n): return Painted.of(ART, n))

## the nearest layer: clay jars left standing, a stretch of low broken wall, all below the walking line
func _front(rng: RandomNumberGenerator) -> void:
	const INK := Color(0.04, 0.025, 0.03)
	var x := 200.0
	while x < length:
		if rng.randf() < 0.55:
			for k in rng.randi_range(2, 3):
				var s := rng.randf_range(0.8, 1.25)
				var c := Vector2(x + k * 62.0, 772.0 - 46.0 * s)
				var p := PackedVector2Array()
				for v: Vector2 in [Vector2(-9, -46), Vector2(9, -46), Vector2(8, -34), Vector2(24, -14), Vector2(26, 6), Vector2(12, 46), Vector2(-12, 46), Vector2(-26, 6), Vector2(-24, -14), Vector2(-8, -34)]:
					p.append(c + v * s)
				draw_colored_polygon(p, INK)
				draw_rect(Rect2(x - 44, 770, 218, 300), INK)
				draw_rect(Rect2(c + Vector2(-13, -50) * s, Vector2(26, 6) * s), INK)
		else:
			var p := PackedVector2Array([Vector2(x, 1070)])
			for k in 8:
				p.append(Vector2(x + k * 34.0, 706.0 + rng.randf_range(-16.0, 26.0) + absf(k - 3.5) * 12.0))
			p.append(Vector2(x + 238, 1070))
			draw_colored_polygon(p, INK)
		x += rng.randf_range(700.0, 1200.0)
