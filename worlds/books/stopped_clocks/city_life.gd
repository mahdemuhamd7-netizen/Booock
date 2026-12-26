class_name CityLife
extends Node2D
## What time holds still in each quarter: birds in mid-flight, a fountain's water hung in the air,
## street clocks. Each moves only as far as its quarter is awake.

const BIRDS := [[Vector2(520, 250), 0], [Vector2(590, 215), 0], [Vector2(655, 262), 0], [Vector2(1330, 200), 0], [Vector2(2360, 170), 1], [Vector2(2430, 210), 1], [Vector2(2890, 190), 1],
	[Vector2(5760, 90), 2], [Vector2(5830, 130), 2], [Vector2(6500, 170), 3], [Vector2(6760, 140), 3], [Vector2(9700, 150), 7], [Vector2(9820, 110), 7], [Vector2(10630, 160), 7]]
const POSTS := [[330.0, 0], [1400.0, 0], [4675.0, 2], [6888.0, 3], [8930.0, 6]]       # street clocks: x, quarter
const FOUNTAIN := Vector2(2390, 600)
const TROUGH := Vector2(6412, 600)
const LAMPS := [[180.0, 0], [1250.0, 0], [2600.0, 1], [6520.0, 3], [7000.0, 3], [8660.0, 6], [9580.0, 6]]   # x, quarter
const LINES := [[Vector2(6180, 330), Vector2(6560, 300), 3], [Vector2(8700, 290), Vector2(9020, 320), 6]]   # washing hung between houses      # the water the first of the moment's townsfolk reaches down to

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
	# street lamps: an iron post and a lantern, its flame steady while the quarter is still
	for l in LAMPS:
		var x: float = l[0]
		var q: int = l[1]
		var flick: float = (sin(_t[q] * 7.0 + x) * 0.5 + sin(_t[q] * 13.0 + x * 0.3) * 0.5) * city.awake[q]
		var head := Vector2(x, 462)
		SoftGlow.paint(self, head, 110.0 + flick * 6.0, Color(1.0, 0.72, 0.4, 0.2 + 0.04 * flick))
		draw_rect(Rect2(x - 3, 470, 6, 130), Color(0.07, 0.06, 0.055))
		draw_rect(Rect2(x - 9, 592, 18, 8), Color(0.07, 0.06, 0.055))
		draw_line(Vector2(x, 470), Vector2(x + 14, 456), Color(0.07, 0.06, 0.055), 3.0)
		draw_colored_polygon(PackedVector2Array([head + Vector2(-9, -12), head + Vector2(9, -12), head + Vector2(6, 10), head + Vector2(-6, 10)]), Color(1.0, 0.8, 0.5, 0.85 + 0.1 * flick))
		draw_polyline(PackedVector2Array([head + Vector2(-11, -12), head + Vector2(11, -12), head + Vector2(0, -22), head + Vector2(-11, -12)]), Color(0.07, 0.06, 0.055), 3.0)
		draw_line(head + Vector2(-7, 10), head + Vector2(7, 10), Color(0.07, 0.06, 0.055), 3.0)
	# washing on lines between the houses, caught mid-flap
	for ln in LINES:
		var a: Vector2 = ln[0]
		var b: Vector2 = ln[1]
		var t: float = _t[ln[2]]
		var pts := PackedVector2Array()
		for k in 21:
			var u := k / 20.0
			pts.append(a.lerp(b, u) + Vector2(0, sin(u * PI) * 28.0))
		draw_polyline(pts, Color(0.06, 0.05, 0.05), 1.5, true)
		for k in [3, 6, 9, 12, 15, 18]:
			var p: Vector2 = pts[k]
			var flap := sin(t * 3.0 + k) * 4.0
			var cloth := Color(0.55, 0.45, 0.38) if k % 2 else Color(0.38, 0.42, 0.5)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 0), p + Vector2(9, 0), p + Vector2(10 + flap, 26), p + Vector2(-8 + flap, 24)]), cloth.darkened(0.45))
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
