class_name CityLife
extends Node2D
## What time holds still in each quarter: birds in mid-flight, a fountain's water hung in the air,
## street clocks. Each moves only as far as its quarter is awake.

const BIRDS := [[Vector2(520, 250), 0], [Vector2(590, 215), 0], [Vector2(655, 262), 0], [Vector2(1330, 200), 0], [Vector2(2360, 170), 1], [Vector2(2430, 210), 1], [Vector2(2890, 190), 1],
	[Vector2(5760, 90), 2], [Vector2(5830, 130), 2], [Vector2(6500, 170), 3], [Vector2(6760, 140), 3], [Vector2(9700, 150), 7], [Vector2(9820, 110), 7], [Vector2(10630, 160), 7]]
const POSTS := [[330.0, 0], [1400.0, 0], [4675.0, 2], [6905.0, 3], [9420.0, 6]]       # street clocks: x, quarter
const FOUNTAIN := Vector2(2390, 600)
const TROUGH := Vector2(6412, 600)      # the water the first of the moment's townsfolk reaches down to

var _t: Array[float] = []         # each quarter's own time
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	_t.resize(StoppedClocks.QUARTERS.size())

func _process(delta: float) -> void:
	var moving := false
	for i in _t.size():
		_t[i] += delta * city.awake[i]
		moving = moving or city.awake[i] > 0.0
	if moving:
		queue_redraw()

func _draw() -> void:
	for b in BIRDS:
		var t: float = _t[b[1]]
		var at: Vector2 = b[0] + Vector2(fmod(t * 70.0, 900.0), sin(t * 1.3 + b[0].x) * 16.0)
		var flap := sin(t * 9.0 + b[0].x) * 7.0
		draw_polyline(PackedVector2Array([at + Vector2(-13, -5 - flap), at + Vector2(-5, -1), at, at + Vector2(5, -1), at + Vector2(13, -5 - flap)]), Color(0.05, 0.045, 0.06), 3.0, true)
	for p in POSTS:
		var x: float = p[0]
		var turns: float = _t[p[1]] / 60.0
		draw_rect(Rect2(x - 5, 430, 10, 170), Color(0.09, 0.07, 0.06))
		draw_rect(Rect2(x - 16, 588, 32, 12), Color(0.09, 0.07, 0.06))
		SoftGlow.paint(self, Vector2(x, 405), 80.0, Color(1.0, 0.75, 0.42, 0.12 + 0.2 * city.awake[p[1]]))
		CityBackdrop.clock(self, Vector2(x, 405), 32.0, 0.993 + turns / 12.0, 55.0 / 60.0 + turns, StoppedClocks.BRONZE, Color(0.12, 0.09, 0.07))
	# the trough: a stone box, its water as still as glass
	var t := TROUGH
	draw_rect(Rect2(t + Vector2(-26, -28), Vector2(56, 28)), Color(0.17, 0.13, 0.11))
	draw_rect(Rect2(t + Vector2(-22, -26), Vector2(48, 5)), Color(0.62, 0.78, 0.9, 0.55))
	draw_line(t + Vector2(-28, -28), t + Vector2(32, -28), StoppedClocks.BRONZE.darkened(0.45), 3.0)
	# the fountain: a bowl, and drops on their arcs
	var f := FOUNTAIN
	draw_colored_polygon(PackedVector2Array([f + Vector2(-70, -34), f + Vector2(70, -34), f + Vector2(48, 0), f + Vector2(-48, 0)]), Color(0.17, 0.13, 0.11))
	draw_line(f + Vector2(-74, -34), f + Vector2(74, -34), StoppedClocks.BRONZE.darkened(0.4), 4.0)
	draw_rect(Rect2(f + Vector2(-6, -88), Vector2(12, 54)), Color(0.17, 0.13, 0.11))
	for k in 26:
		var u := fposmod(k * 0.381 + _t[1] * 0.8, 1.0)
		var side := -1.0 if k % 2 else 1.0
		var reach := 26.0 + (k % 5) * 7.0
		draw_circle(f + Vector2(side * reach * u, -88.0 - 120.0 * u * (1.0 - u) + 54.0 * u * u), 2.6, Color(0.62, 0.78, 0.9, 0.85))
