class_name YesterdayLife
extends Node2D
## What keeps yesterday's town from standing still: faint shapes of people walking the routes they walked
## yesterday, and fading as they go; birds crossing the sunset; street lamps with flames that waver; dust
## coming down in the low light; and the Wanderer's own long shadow, thrown east by the setting sun.
## Each thing stands where the town would have it, in the open streets only.

const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const IRON := Color(0.07, 0.06, 0.055)
## [from, to, speed]: where someone walked yesterday, out in the street
const WALKS := [[120.0, 840.0, 38.0], [2760.0, 3220.0, 30.0], [3420.0, 4380.0, 34.0], [1600.0, 1860.0, 26.0]]
## street lamps: by the way in, at the house's corner, at the market's gate
const LAMPS := [760.0, 2290.0, 3370.0]
const STREETS := [Vector2(-200, 1300), Vector2(1560, 1900), Vector2(2700, 3270), Vector2(3320, 4440)]
const FLOOR := 600.0

var _t := 0.0
@onready var world: Yesterday = get_parent()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _outdoors(x: float) -> bool:
	for s in STREETS:
		if x >= s.x and x <= s.y:
			return true
	return false

func _draw() -> void:
	var cam := get_viewport().get_camera_2d()
	var cx := cam.get_screen_center_position().x if cam else 0.0
	# the Wanderer's long dusk shadow, out in the open where the low sun reaches
	var w := world.wanderer
	if w.is_on_floor() and _outdoors(w.global_position.x) and absf(w.global_position.y - FLOOR) < 4.0:
		var f := w.global_position
		Painted.cut(self, PackedVector2Array([f + Vector2(-8, 0), f + Vector2(8, 0), f + Vector2(96, -2), f + Vector2(88, -6)]), Color(0.04, 0.02, 0.04, 0.35))
	# yesterday's people, walking the way they walked
	for i in WALKS.size():
		var a: float = WALKS[i][0]
		var b: float = WALKS[i][1]
		if absf((a + b) * 0.5 - cx) > 1400.0:
			continue
		var span := b - a
		var d: float = fposmod(_t * WALKS[i][2] + i * 137.0, span * 2.0)
		var x := a + (d if d < span else span * 2.0 - d)
		var dir := 1.0 if d < span else -1.0
		var u := (d if d < span else d - span) / span
		var alpha := sin(u * PI) * 0.32      # they fade in, walk, and fade out at the ends of the way
		_figure(Vector2(x, FLOOR), dir, alpha, i)
	# street lamps, their flames never quite still
	for x in LAMPS:
		if absf(x - cx) > 900.0:
			continue
		Painted.slab(self, Rect2(x - 2, FLOOR - 150, 4, 150), IRON)
		Painted.slab(self, Rect2(x - 6, FLOOR - 6, 12, 6), IRON)
		draw_line(Vector2(x, FLOOR - 150), Vector2(x + 14, FLOOR - 158), IRON, 2.0)
		var c := Vector2(x + 14, FLOOR - 146)
		Painted.cut(self, PackedVector2Array([c + Vector2(-8, -10), c + Vector2(8, -10), c + Vector2(6, 10), c + Vector2(-6, 10)]), Color(0.12, 0.09, 0.07))
		var fl := sin(_t * 8.0 + x) * 0.5 + sin(_t * 13.0 + x * 0.3) * 0.5
		draw_circle(c, 4.0 + fl * 0.8, Color(1.0, 0.72, 0.38))
		SoftGlow.paint(self, c, 70.0 + fl * 6.0, Color(1.0, 0.62, 0.34, 0.2 + 0.04 * fl))
		SoftGlow.paint(self, Vector2(x, FLOOR - 2), 60.0, Color(1.0, 0.62, 0.34, 0.07))
	# birds crossing the sunset, slow, high over the streets
	for k in 5:
		# far off, so they slide past slower than the street (as the far town does, at 0.3 of the camera)
		var bx := Fx.around(_t * 22.0 + k * 410.0 + cx * 0.7, cx, 1200.0)
		var by := 140.0 + sin(k * 2.3) * 40.0 + sin(_t * 0.7 + k) * 6.0
		var flap := sin(_t * 6.0 + k * 1.3) * 4.0
		draw_polyline(PackedVector2Array([Vector2(bx - 8, by - flap), Vector2(bx, by), Vector2(bx + 8, by - flap)]), Color(0.12, 0.06, 0.08, 0.8), 1.6)
	# dust hanging and settling in the low light
	for k in 18:
		# held in the world, not on the screen: each mote has its place in the street and the view passes it
		var dx := Fx.around(k * 173.0 + _t * 6.0, cx, 800.0)
		var dy := fposmod(k * 61.0 + _t * 9.0, 420.0) + 160.0
		draw_circle(Vector2(dx, dy), 1.1, Color(1.0, 0.8, 0.6, (0.18 + 0.1 * sin(_t + k)) * clampf((800.0 - absf(dx - cx)) / 200.0, 0.0, 1.0)))

## a pale walking shape: hood, shoulders, the swing of a long coat, drawn in yesterday's trace
func _figure(p: Vector2, dir: float, alpha: float, k: int) -> void:
	if alpha <= 0.01:
		return
	var step := sin(_t * 5.0 + k) * 5.0
	var col := Color(TRACE, alpha)
	draw_line(p + Vector2(-3 * dir, -26), p + Vector2((-3 + step) * dir * 0.6, 0), col, 4.0)
	draw_line(p + Vector2(3 * dir, -26), p + Vector2((3 - step) * dir * 0.6, 0), col, 4.0)
	Painted.cut(self, PackedVector2Array([p + Vector2(-10, -26), p + Vector2(10, -26), p + Vector2(7, -60), p + Vector2(-7, -60)]), col)
	draw_circle(p + Vector2(2 * dir, -68), 8.0, col)
	SoftGlow.paint(self, p + Vector2(0, -40), 36.0, Color(DUSK, alpha * 0.3))
