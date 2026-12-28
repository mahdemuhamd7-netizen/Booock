class_name ClueClock
extends Node2D
## An old street clock under a sign, stopped at its own hour: one third of the tower lock's code.

@export var sign := "moon"
@export var hour := 4

func _draw() -> void:
	Painted.stand(self, Painted.city("street_clock"), Vector2(0, 3), 225.0)
	var c := Vector2(0, -171)
	var ha := float(hour) / 12.0 * TAU - PI * 0.5
	draw_line(c, c + Vector2(cos(ha), sin(ha)) * 16.0, Painted.INK, 4.0, true)
	draw_circle(c, 3.0, Painted.INK)
	TowerLock.sign_at(self, sign, c + Vector2(0, -68), 11.0, StoppedClocks.BRONZE)
