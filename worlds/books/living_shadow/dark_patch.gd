class_name DarkPatch
extends Node2D
## A stretch of street the light does not reach. Whoever is not a shadow is taken back out of it. The lamp
## hanging over it burns only while something holds it lit.

var lit := false
var area := Rect2()          # in the world
var _box := Rect2()
var _bright := 0.0
var _t := 0.0

func _init(r := Rect2()) -> void:
	_box = r

func _ready() -> void:
	area = Rect2(global_position + _box.position, _box.size)
	(get_tree().get_first_node_in_group("living_shadow") as LivingShadow).darks.append(self)
	z_index = 2

func _process(delta: float) -> void:
	_t += delta
	_bright = move_toward(_bright, 1.0 if lit else 0.0, delta * 6.0)
	if OnScreen.near(self, 900.0, _box.get_center()):
		queue_redraw()

func _draw() -> void:
	var a := 1.0 - _bright
	var c := Vector2(_box.get_center().x, _box.position.y + 70.0)
	draw_line(Vector2(c.x, _box.position.y - 300.0), c, Color(0.13, 0.11, 0.17), 2.0)
	Painted.cut(self, PackedVector2Array([c + Vector2(-16, 12), c + Vector2(16, 12), c + Vector2(6, -6), c + Vector2(-6, -6)]), Color(0.2, 0.17, 0.25))
	if _bright > 0.0:
		SoftGlow.paint(self, c + Vector2(0, 16), 260.0, Color(LivingShadow.LAMP, 0.3 * _bright))
		draw_circle(c + Vector2(0, 14), 6.0, Color(LivingShadow.LAMP.lightened(0.3), _bright))
		Painted.cut(self, PackedVector2Array([c + Vector2(-12, 14), c + Vector2(12, 14), Vector2(_box.end.x, _box.end.y), Vector2(_box.position.x, _box.end.y)]), Color(LivingShadow.LAMP, 0.09 * _bright))
	if a <= 0.0:
		return
	# the dark itself, thickest at the ground, its edges soft and never quite still
	const BLACK := Color(0.015, 0.008, 0.035)
	var l := _box.position.x
	var r := _box.end.x
	var top := _box.position.y + 90.0
	var soft := 34.0
	var side := Color(BLACK, 0.0)
	var full := Color(BLACK, 0.93 * a)
	draw_polygon(PackedVector2Array([Vector2(l, top), Vector2(r, top), Vector2(r, top + 70), Vector2(l, top + 70)]), PackedColorArray([side, side, full, full]))
	Painted.slab(self, Rect2(l, top + 70, r - l, _box.end.y - top - 70), full)
	for e: Array in [[l, -soft], [r, soft]]:
		draw_polygon(PackedVector2Array([Vector2(e[0], top + 40), Vector2(e[0] + e[1], top + 100), Vector2(e[0] + e[1], _box.end.y), Vector2(e[0], _box.end.y)]), PackedColorArray([side, side, side, full]))
	var x := l
	var k := 0
	while x < r:
		SoftGlow.paint(self, Vector2(x + 20, top + 60 + sin(_t * 0.9 + k * 1.7) * 14.0), 64.0, Color(BLACK, 0.8 * a))
		x += 40.0
		k += 1
