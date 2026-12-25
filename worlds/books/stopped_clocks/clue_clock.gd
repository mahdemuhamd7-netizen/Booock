class_name ClueClock
extends Node2D
## An old street clock under a sign, stopped at its own hour: one third of the tower lock's code.

@export var sign := "moon"
@export var hour := 4

func _draw() -> void:
	var post := Color(0.13, 0.1, 0.085)
	draw_rect(Rect2(-4, -150, 8, 150), post)
	draw_rect(Rect2(-10, -8, 20, 8), post.lightened(0.06))
	var c := Vector2(0, -172)
	draw_circle(c, 26.0, StoppedClocks.BRONZE.darkened(0.45))
	draw_circle(c, 23.0, Color(0.09, 0.075, 0.065))
	for k in 12:
		var a := k * TAU / 12.0
		draw_line(c + Vector2(cos(a), sin(a)) * 20.0, c + Vector2(cos(a), sin(a)) * 16.0, StoppedClocks.BRONZE, 1.5)
	var ha := float(hour) / 12.0 * TAU - PI * 0.5
	draw_line(c, c + Vector2(cos(ha), sin(ha)) * 16.0, StoppedClocks.BRONZE.lightened(0.2), 3.0)
	draw_circle(c, 3.0, StoppedClocks.BRONZE)
	TowerLock.sign_at(self, sign, c + Vector2(0, -44), 11.0, StoppedClocks.BRONZE)
