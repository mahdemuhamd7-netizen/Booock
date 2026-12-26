class_name CityBackdrop
extends Node2D
## One still layer of the city: roofs, towers and lit windows, every clock on them at five to midnight.
## Drawn once; Parallax2D parents move the layers.

@export var tint := Color(0.13, 0.1, 0.1)
@export var base := 640.0
@export var tallest := 380.0
@export var length := 6500.0
@export var seed := 3
@export var sky := false

func _draw() -> void:
	if sky:
		var r := Rect2(-600, -500, length + 1200, 1600)
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([Color(0.05, 0.05, 0.1), Color(0.05, 0.05, 0.1), Color(0.34, 0.2, 0.13), Color(0.34, 0.2, 0.13)]))
		SoftGlow.paint(self, Vector2(760, 330), 330.0, Color(1.0, 0.7, 0.4, 0.35))
		draw_circle(Vector2(760, 330), 62.0, Color(0.98, 0.8, 0.55), true, -1.0, true)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var x := -300.0
	while x < length:
		var w := rng.randf_range(90.0, 190.0)
		var h := rng.randf_range(0.35, 1.0) * tallest
		var top := base - h
		Textures.rect(self, Rect2(x, top, w, h + 400.0), tint, 0.3)
		if rng.randf() < 0.5:
			draw_colored_polygon(PackedVector2Array([Vector2(x - 8, top), Vector2(x + w + 8, top), Vector2(x + w * 0.5, top - w * 0.55)]), tint)
		else:
			Textures.rect(self, Rect2(x - 6, top - 10, w + 12, 12), tint.lightened(0.05))
		if h > tallest * 0.65:
			clock(self, Vector2(x + w * 0.5, top + w * 0.38), w * 0.22, 11.0 / 12.0 + 55.0 / 720.0, 55.0 / 60.0, tint.lightened(0.22), tint.darkened(0.3))
		for wy in range(int(top + w * 0.75), int(base), 46):
			for wx in range(int(x + 16), int(x + w - 16), 30):
				if rng.randf() < 0.22:
					Textures.rect(self, Rect2(wx, wy, 9, 16), Color(0.95, 0.68, 0.36, 0.5))
		x += w + rng.randf_range(4.0, 46.0)

## A round clock; `hour` and `minute` are turns of each hand (0 to 1). A negative one leaves its hand out.
static func clock(on: CanvasItem, c: Vector2, r: float, hour: float, minute: float, rim: Color, face: Color) -> void:
	on.draw_circle(c, r, face)
	on.draw_circle(c, r, rim, false, maxf(2.0, r * 0.07), true)
	for k in 12:
		var d := Vector2.from_angle(k * TAU / 12.0)
		on.draw_line(c + d * r * 0.88, c + d * r * (0.68 if k % 3 == 0 else 0.78), rim, maxf(1.0, r * 0.035))
	if hour >= 0.0:
		on.draw_line(c, c + Vector2.from_angle(hour * TAU - PI * 0.5) * r * 0.45, rim.lightened(0.2), maxf(2.0, r * 0.085), true)
	if minute >= 0.0:
		on.draw_line(c, c + Vector2.from_angle(minute * TAU - PI * 0.5) * r * 0.66, rim.lightened(0.3), maxf(1.0, r * 0.04), true)
	on.draw_circle(c, r * 0.07, rim)
