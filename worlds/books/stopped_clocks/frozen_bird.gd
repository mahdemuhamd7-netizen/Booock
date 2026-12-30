class_name FrozenBird
extends PogoTarget
## A clockwork bird caught in mid-flight over the rooftops, as the story has them: it does not fall and does not fly.
## A downward slash on it bounces the Wanderer higher, so a row of them is a way up.

@export var face := 1.0

func _draw() -> void:
	SoftGlow.paint(self, Vector2.ZERO, 34.0, Color(0.97, 0.74, 0.44, 0.14 + 0.5 * _ring))
	Painted.mid(self, Painted.city("bird_up"), Vector2(0, -_ring * 4.0), 46.0, Color.WHITE, face < 0.0)
