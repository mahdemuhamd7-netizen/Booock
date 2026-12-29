class_name ShadowBackdrop
extends Node2D
## One still layer of the town that does not trust the light: a violet night with its moon covered, houses
## whose eyes are shut, and behind every tower its own shadow, taller than the tower. Drawn once.

@export var tint := Color(0.13, 0.1, 0.19)
@export var base := 640.0
@export var tallest := 300.0
@export var shade := 0.55          ## how dark the towers' shadows are on the sky
@export var length := 6000.0
@export var seed := 41
@export var sky := false
@export var front := false

func _draw() -> void:
	if sky:
		Painted.sky(self, preload("res://worlds/books/living_shadow/art/sky.webp"), Color(0.055, 0.036, 0.11))
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	if front:
		_front(rng)
		return
	var kinds := ["house_spire", "house_eyes", "house_veil", "lamp"].map(func(n): return Painted.of("res://worlds/books/living_shadow/art/%s.png", n))
	Painted.row(self, kinds, rng, base, tallest, length, tint, 110.0, _shadow)

## its own shadow behind it: the same house, half as tall again, leaning away
func _shadow(t: Texture2D, foot: Vector2, h: float) -> void:
	draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-0.42, 1.6), foot))
	Painted.stand(self, t, Vector2.ZERO, h, Color(0.03, 0.015, 0.07, shade))
	draw_set_transform_matrix(Transform2D.IDENTITY)

## the nearest layer: thorns of shadow standing up out of the dark, below the walking line
func _front(rng: RandomNumberGenerator) -> void:
	const INK := Color(0.03, 0.02, 0.055)
	var x := 260.0
	while x < length:
		for k in rng.randi_range(2, 4):
			var h := rng.randf_range(50.0, 130.0)
			var px := x + k * rng.randf_range(26.0, 40.0)
			draw_colored_polygon(PackedVector2Array([Vector2(px - 8, 1070), Vector2(px + 6, 790.0 - h * 0.6), Vector2(px + 22, 780.0 - h), Vector2(px + 16, 790.0 - h * 0.5), Vector2(px + 34, 1070)]), INK)
		x += rng.randf_range(600.0, 1100.0)
