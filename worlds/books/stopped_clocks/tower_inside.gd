class_name TowerInside
extends Node2D
## The inside of the bell tower, from its locked door to the top: stone walls in courses, arches between
## the rooms, beams overhead, and narrow windows with the moon in them. It hides the city behind it.

@export var length := 3480.0
@export var rooms: Array[float] = [0.0, 840.0, 1640.0, 2440.0, 3240.0]     # where each room's wall stands
const STONE := Color(0.105, 0.085, 0.075)
const MORTAR := Color(0.15, 0.12, 0.1)
const WOOD := Color(0.16, 0.115, 0.085)
const MOON := Color(0.78, 0.86, 1.0)

func _ready() -> void:
	z_index = -20

func _draw() -> void:
	Textures.rect(self, Rect2(0, -400, length, 1000), STONE)
	# courses of stone, each row a little offset
	var row := 0
	var y := 40.0
	while y < 600.0:
		draw_line(Vector2(0, y), Vector2(length, y), MORTAR, 1.5)
		var x := 30.0 * (row % 2)
		while x < length:
			draw_line(Vector2(x, y - 46.0), Vector2(x, y), MORTAR, 1.5)
			x += 92.0
		y += 46.0
		row += 1
	# each room: a deep arch on the back wall, and a window with the moon in it
	for i in rooms.size() - 1:
		var a: float = rooms[i]
		var b: float = rooms[i + 1]
		var c := (a + b) * 0.5
		var arch := PackedVector2Array()
		for k in 17:
			arch.append(Vector2(c, 330) + Vector2.from_angle(PI + k * PI / 16.0) * Vector2((b - a) * 0.36, 170))
		arch.append(Vector2(c + (b - a) * 0.36, 600))
		arch.append(Vector2(c - (b - a) * 0.36, 600))
		draw_colored_polygon(arch, STONE.darkened(0.35))
		draw_polyline(arch.slice(0, 17), MORTAR.lightened(0.1), 3.0, true)
		var win := Vector2(a + 150.0, 180.0)
		SoftGlow.paint(self, win, 90.0, Color(MOON, 0.16))
		Textures.rect(self, Rect2(win - Vector2(14, 40), Vector2(28, 70)), Color(0.05, 0.06, 0.1))
		draw_circle(win + Vector2(0, -36), 14.0, Color(0.05, 0.06, 0.1))
		draw_circle(win + Vector2(4, -18), 7.0, Color(MOON, 0.8))
		draw_line(win + Vector2(0, -50), win + Vector2(0, 30), MORTAR, 3.0)
	# beams overhead, and the room walls above their doors
	for x in rooms:
		Textures.rect(self, Rect2(x - 22, -400, 44, 740), STONE.darkened(0.25))
		draw_line(Vector2(x - 22, -400), Vector2(x - 22, 340), MORTAR.lightened(0.15), 2.0)
	Textures.rect(self, Rect2(0, 70, length, 22), WOOD)
	draw_line(Vector2(0, 92), Vector2(length, 92), WOOD.lightened(0.25), 2.0)
	var bx := 60.0
	while bx < length:
		draw_colored_polygon(PackedVector2Array([Vector2(bx, 92), Vector2(bx + 10, 92), Vector2(bx + 40, 140), Vector2(bx + 30, 140)]), WOOD.darkened(0.2))
		bx += 240.0
