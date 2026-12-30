class_name CityBackdrop
extends Node2D
## One still layer of the city: the painted sky with its towers, or a row of houses with lit windows.
## Drawn once; the sky moves on its Parallax2D, the houses stand on the street.

const SKY_TOP := Color(0.13, 0.078, 0.072)

@export var tint := Color(0.13, 0.1, 0.1)
@export var base := 640.0
@export var tallest := 380.0
@export var length := 6500.0
@export var seed := 3
@export var sky := false

func _draw() -> void:
	if sky:
		# the painting, and its own night above it for the high places
		var t := Painted.of("res://worlds/books/stopped_clocks/art/%s.webp", "sky")
		draw_rect(Rect2(-600, -1200, length, 900), SKY_TOP)
		draw_texture_rect(t, Rect2(-120, -330, 2700, 2700 * t.get_height() / t.get_width()), false)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var kinds := [Painted.city("house_wide"), Painted.city("house_tall"), Painted.city("shop")]
	var x := 10.0
	var last := -1
	while x < length:
		var k := rng.randi_range(0, 2)
		if k == last:
			k = (k + 1) % 3
		last = k
		var t: Texture2D = kinds[k]
		var h: float = t.get_height() / 736.0 * tallest * rng.randf_range(0.88, 1.08)
		var w := t.get_width() * h / t.get_height()
		if has_street(self, x, x + w):       # nothing stands over a pit or the canal
			Painted.stand(self, t, Vector2(x + w * 0.5, base), h, tint, rng.randf() < 0.5)
		x += w + rng.randf_range(-6.0, 170.0)

## Whether the street runs unbroken from `a` to `b`.
static func has_street(of: Node, a: float, b: float) -> bool:
	for r: Rect2 in of.owner.ground:
		if r.position.y == 600.0 and r.size.y > 300.0 and r.position.x <= a and r.end.x >= b:
			return true
	return false

## A round clock; `hour` and `minute` are turns of each hand (0 to 1). A negative one leaves its hand out.
static func clock(on: CanvasItem, c: Vector2, r: float, hour: float, minute: float, rim: Color, face: Color) -> void:
	if r > 20.0:
		Painted.mid(on, Painted.city("face"), c, r * 2.0)
		if hour >= 0.0:
			on.draw_line(c, c + Vector2.from_angle(hour * TAU - PI * 0.5) * r * 0.45, Painted.INK, maxf(2.0, r * 0.085), true)
		if minute >= 0.0:
			on.draw_line(c, c + Vector2.from_angle(minute * TAU - PI * 0.5) * r * 0.66, Painted.INK, maxf(1.0, r * 0.04), true)
		on.draw_circle(c, r * 0.07, Painted.INK)
		return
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
