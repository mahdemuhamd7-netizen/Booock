class_name ShadowBackdrop
extends Node2D
## One still layer of the town that does not trust the light: a violet night, blind needles of
## stone with no window in them, and behind every tower its own shadow, taller than the tower. Drawn once.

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
		var w := rng.randf_range(84.0, 150.0)
		var h := rng.randf_range(0.6, 1.3) * tallest
		# the shadow first: the same tower, half as tall again, leaning away
		var lean := h * 0.42
		var c := x + w * 0.5
		sk.poly(PackedVector2Array([Vector2(x + 8, base), Vector2(c - w * 0.42 + lean * 0.62, base - h), Vector2(c + lean, base - h * 1.75), Vector2(c + w * 0.42 + lean * 0.62, base - h), Vector2(x + w + 8, base)]), Color(0.02, 0.01, 0.05, shade))
		_tower(sk, x, w, h, rng)
		# low blind walls between, stepped down like a stair
		var gap := rng.randf_range(50.0, 190.0)
		for k in 3:
			var g := gap / 3.0
			sk.rect(Rect2(x + w + k * g, base - 70.0 + k * 18.0, g + 1.0, 470.0), tint.darkened(0.18))
			sk.rect(Rect2(x + w + k * g, base - 70.0 + k * 18.0, g + 1.0, 3.0), tint.lightened(0.05))
		x += w + gap
	sk.flush(self)

## a needle of black stone with no window in it: narrowing by steps to a point that bends like a thorn. A lamp
## may hang from it with its light covered; that thread of light is all the town allows itself.
func _tower(sk: Sketch, x: float, w: float, h: float, rng: RandomNumberGenerator) -> void:
	var c := x + w * 0.5
	var y := base + 400.0
	var half := w * 0.5
	var steps := rng.randi_range(1, 2)
	for k in steps:
		var top := base - h * (0.42 + 0.58 * k / steps)
		var up := half * 0.8
		sk.poly(PackedVector2Array([Vector2(c - half, y), Vector2(c - up, top), Vector2(c + up, top), Vector2(c + half, y)]), tint)
		sk.poly(PackedVector2Array([Vector2(c + half * 0.35, y), Vector2(c + up * 0.35, top), Vector2(c + up, top), Vector2(c + half, y)]), tint.darkened(0.28))
		sk.line(Vector2(c - half, y), Vector2(c - up, top), tint.lightened(0.2), 2.5)
		# a collar of thorns where it narrows
		sk.poly(PackedVector2Array([Vector2(c - up - 10, top - 8), Vector2(c - up + 2, top), Vector2(c + up - 2, top), Vector2(c + up + 10, top - 8), Vector2(c + up, top + 7), Vector2(c - up, top + 7)]), tint.darkened(0.35))
		y = top
		half = up * 0.72
	var bend := 1.0 if rng.randf() < 0.5 else -1.0
	var tip := Vector2(c + bend * half * 0.9, y - h * 0.4)
	sk.poly(PackedVector2Array([Vector2(c - half, y), tip, Vector2(c + half, y)]), tint.darkened(0.12))
	# long seams down the stone, closed eyes all the way up
	for k in rng.randi_range(1, 3):
		var sy := base - h * rng.randf_range(0.15, 0.8)
		sk.poly(PackedVector2Array([Vector2(c - 9, sy), Vector2(c, sy + 4), Vector2(c + 9, sy), Vector2(c, sy + 7)]), tint.darkened(0.6))
	if rng.randf() < 0.3:
		var a := Vector2(c - half - 14, base - h * 0.42)
		sk.line(a, a + Vector2(0, 30), tint.darkened(0.5), 1.5)
		sk.poly(PackedVector2Array([a + Vector2(-7, 44), a + Vector2(0, 28), a + Vector2(7, 44)]), tint.darkened(0.5))
		sk.rect(Rect2(a + Vector2(-5, 45), Vector2(10, 2)), Color(LivingShadow.LAMP, 0.8))

func _sky() -> void:
	var r := Rect2(-600, -500, length + 1200, 1600)
	var high := Color(0.05, 0.035, 0.1)
	var low := Color(0.27, 0.2, 0.38)
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, 600), Vector2(r.position.x, 600)]), PackedColorArray([high, high, low, low]))
	draw_rect(Rect2(r.position.x, 600, r.size.x, 600), Color(0.09, 0.07, 0.14))
	for k in 7:
		SoftGlow.paint(self, Vector2(-200.0 + k * 520.0, 470.0 + fmod(k * 71.0, 90.0)), 420.0, Color(0.5, 0.38, 0.72, 0.12))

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
