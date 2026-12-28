class_name ShadowBackdrop
extends Node2D
## One still layer of the town that does not trust the light: a violet night, shuttered houses with hardly a
## lit crack, and behind every house its own shadow, taller than the house. Drawn once.

@export var tint := Color(0.13, 0.1, 0.19)
@export var base := 640.0
@export var tallest := 300.0
@export var length := 6000.0
@export var seed := 41
@export var sky := false
@export var front := false

func _draw() -> void:
	if sky:
		_sky()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	if front:
		_front(rng)
		return
	var sk := Sketch.new()
	var x := -300.0
	while x < length:
		var w := rng.randf_range(110.0, 200.0)
		var h := rng.randf_range(0.4, 0.9) * tallest
		var top := base - h
		# the shadow first: the same roof, half as tall again, leaning away
		var lean := w * rng.randf_range(0.25, 0.5)
		var peak := base - h * 1.75
		sk.poly(PackedVector2Array([Vector2(x + 14, base), Vector2(x + lean, peak + w * 0.4), Vector2(x + lean + w * 0.5, peak), Vector2(x + lean + w, peak + w * 0.4), Vector2(x + w + 14, base)]), Color(0.02, 0.01, 0.05, 0.6))
		Textures.rect(self, Rect2(x, top, w, h + 400.0), tint, 0.3, sk)
		Facade.wall(sk, Rect2(x, top, w, h), base, tint, rng)
		Facade.roof(sk, x - 10, x + w + 10, top, top - w * 0.42, tint.darkened(0.2))
		for wy in range(int(top + 30), int(base) - 40, 54):
			for wx in range(int(x + 18), int(x + w - 24), 36):
				# shutters, closed; through one in a few, a thread of light somebody forgot
				sk.rect(Rect2(wx, wy, 16, 22), tint.darkened(0.45))
				sk.line(Vector2(wx + 8, wy), Vector2(wx + 8, wy + 22), tint.darkened(0.7), 1.5)
				if rng.randf() < 0.12:
					sk.line(Vector2(wx + 8, wy + 2), Vector2(wx + 8, wy + 20), Color(LivingShadow.LAMP, 0.7), 1.5)
		x += w + rng.randf_range(20.0, 90.0)
	sk.flush(self)

func _sky() -> void:
	var r := Rect2(-600, -500, length + 1200, 1600)
	var high := Color(0.05, 0.035, 0.1)
	var low := Color(0.27, 0.2, 0.38)
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, 600), Vector2(r.position.x, 600)]), PackedColorArray([high, high, low, low]))
	draw_rect(Rect2(r.position.x, 600, r.size.x, 600), Color(0.09, 0.07, 0.14))
	for k in 7:
		SoftGlow.paint(self, Vector2(-200.0 + k * 520.0, 470.0 + fmod(k * 71.0, 90.0)), 420.0, Color(0.5, 0.38, 0.72, 0.12))

## the nearest layer: lamp posts without a flame, a railing, below the walking line
func _front(rng: RandomNumberGenerator) -> void:
	const INK := Color(0.03, 0.02, 0.055)
	var x := 260.0
	while x < length:
		if rng.randf() < 0.5:
			draw_rect(Rect2(x, 662, 8, 130), INK)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 8, 662), Vector2(x + 16, 662), Vector2(x + 10, 640), Vector2(x - 2, 640)]), INK)
		else:
			var w := rng.randf_range(120.0, 220.0)
			draw_rect(Rect2(x, 664, w, 5), INK)
			var k := 0.0
			while k <= w:
				draw_rect(Rect2(x + k, 664, 4, 110), INK)
				k += 22.0
		x += rng.randf_range(800.0, 1300.0)
