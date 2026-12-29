class_name StoneWalker
extends Node2D
## The statue that walks only in the dark. Light on it stops it where it is; stopped on its stone, it holds the
## floor's iron gates open for as long as it is lit there.

const SPEED := 74.0
const ON := 26.0               ## how near the middle of its stone it must stand
var floor: LightFloor
var from := 0.0
var to := 0.0
var plate := 0.0
var way := 1.0
var still := false
var _walked := 0.0
var _down := 0.0

func _init(f: LightFloor, a: float, b: float, stone: float) -> void:
	floor = f
	from = a
	to = b
	plate = stone
	position = Vector2(a, 0)

func on_stone() -> bool:
	return absf(position.x - plate) <= ON

func holds() -> bool:
	return still and on_stone()

func lit() -> bool:
	return floor.lights(Vector2(plate if on_stone() else position.x, -40.0))

func _physics_process(delta: float) -> void:
	var now := floor.is_solved() or lit()
	if now != still:
		still = now
		Sound.play(&"land_hard" if now else &"shuffle", global_position, 0.05, -8.0)
		floor.settle()
	if still:
		return
	position.x += way * SPEED * delta
	_walked += SPEED * delta
	if position.x > to or position.x < from:
		position.x = clampf(position.x, from, to)
		way = -way

func _process(delta: float) -> void:
	_down = move_toward(_down, 1.0 if holds() else 0.0, delta * 6.0)
	if OnScreen.near(self, 900.0):
		queue_redraw()

func _draw() -> void:
	var p := plate - position.x
	if _down > 0.0:
		SoftGlow.paint(self, Vector2(p, -4), 80.0, Color(LastLight.FLAME, 0.5 * _down))
	Painted.slab(self, Rect2(p - 36, -7 + 4 * _down, 72, 7), Color(0.55, 0.4, 0.26))
	draw_line(Vector2(p - 36, -7 + 4 * _down), Vector2(p + 36, -7 + 4 * _down), Painted.GOLD, 2.0)
	var step := sin(_walked * 0.13)
	for k: float in [-1.0, 1.0]:
		Painted.stand(self, Painted.of(LastLight.ART, "foot"), Vector2(k * 15.0 + step * k * 7.0, 1.0 - maxf(0.0, step * k * way) * 7.0), 24.0)
	draw_set_transform(Vector2(0, -9.0 - absf(step) * 2.5), step * 0.035)
	Painted.stand(self, Painted.of(LastLight.ART, "statue"), Vector2.ZERO, 104.0, Color(1.3, 1.12, 0.95) if still else Color.WHITE)
	if not still:                  # in the dark something looks out of its lantern
		for x: float in [-6.0, 6.0]:
			draw_circle(Vector2(x + way * 3.0, -84), 2.6, LastLight.FOAM.lightened(0.3), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
