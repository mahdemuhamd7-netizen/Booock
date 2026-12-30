class_name CityFront
extends Node2D
## The nearest layer, in front of the street and below it: railings and half-sunk gears in
## the dark, passing faster than the street. Kept below the walking line so it never hides him.

@export var length := 18000.0
const DARK := Color(0.2, 0.15, 0.14)

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var x := 200.0
	while x < length:
		if not CityBackdrop.has_street(self, x - 130.0, x + 130.0):
			x += 200.0
			continue
		if rng.randi() % 2 == 0:
			Painted.stand(self, Painted.city("balcony"), Vector2(x, 718), 74.0, DARK)
		else:
			Painted.mid(self, Painted.city("gear"), Vector2(x, 760), rng.randf_range(150.0, 220.0), DARK)
		x += rng.randf_range(700.0, 1300.0)
