class_name CityLife
extends Node2D
## What time holds still in each quarter: clockwork birds in mid-flight, a fountain's water hung in the air,
## street clocks. Each moves only as far as its quarter is awake.

const BIRDS := [[Vector2(520, 250), 0], [Vector2(590, 215), 0], [Vector2(655, 262), 0], [Vector2(1330, 200), 0], [Vector2(2360, 170), 1], [Vector2(2430, 210), 1], [Vector2(2890, 190), 1],
	[Vector2(5760, 90), 2], [Vector2(5830, 130), 2], [Vector2(6500, 170), 3], [Vector2(6760, 140), 3], [Vector2(9700, 150), 7], [Vector2(9820, 110), 7], [Vector2(10630, 160), 7]]
const POSTS := [[330.0, 0], [1400.0, 0], [4675.0, 2], [6888.0, 3], [8930.0, 6]]       # street clocks: x, quarter
const FOUNTAIN := Vector2(2390, 600)
const TROUGH := Vector2(6412, 600)
const LAMPS := [[250.0, 0], [1250.0, 0], [2600.0, 1], [6520.0, 3], [7000.0, 3], [8660.0, 6], [9580.0, 6]]   # x, quarter
## the street's furniture, each where a town would have it: benches round the squares, a
## fruit stall in the square where the townsfolk live their moment, sacks of sand by the
## chambers, mooring posts on the canal, bills pasted on the wall, a board of notices at the gate
const BENCHES := [Vector2(2540, 600), Vector2(8760, 600), Vector2(9640, 600)]
const STALL := Vector2(6740, 600)
const SACKS := [3140.0, 3175.0]
const MOORINGS := [7212.0, 7808.0]
const BILLS := [Vector2(8480, 460), Vector2(8480, 362), Vector2(8480, 266)]    # on the wall of ledges, between them
const NOTICES := Vector2(430, 600)
const LINES := [[Vector2(6180, 330), Vector2(6560, 300), 3], [Vector2(8700, 290), Vector2(9020, 320), 6]]   # washing hung between houses      # the water the first of the moment's townsfolk reaches down to

var _t: Array[float] = []         # each quarter's own time
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	_t.resize(StoppedClocks.QUARTERS.size())
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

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
		var down := sin(t * 9.0 + b[0].x) > 0.3
		Painted.mid(self, Painted.city("bird_down" if down else "bird_up"), at, 30.0, Color(0.62, 0.64, 0.75))
	for p in POSTS:
		var x: float = p[0]
		var turns: float = _t[p[1]] / 60.0
		SoftGlow.paint(self, Vector2(x, 405), 80.0, Color(1.0, 0.75, 0.42, 0.12 + 0.2 * city.awake[p[1]]))
		Painted.stand(self, Painted.city("street_clock"), Vector2(x, 603), 257.0)
		var am := (55.0 / 60.0 + turns) * TAU - PI * 0.5
		var ah := (0.993 + turns / 12.0) * TAU - PI * 0.5
		draw_line(Vector2(x, 405), Vector2(x, 405) + Vector2.from_angle(ah) * 15.0, Painted.INK, 3.0, true)
		draw_line(Vector2(x, 405), Vector2(x, 405) + Vector2.from_angle(am) * 24.0, Painted.INK, 2.0, true)
	# street lamps: an iron post and a lantern, its flame steady while the quarter is still
	for l in LAMPS:
		var x: float = l[0]
		var q: int = l[1]
		var flick: float = (sin(_t[q] * 7.0 + x) * 0.5 + sin(_t[q] * 13.0 + x * 0.3) * 0.5) * city.awake[q]
		var head := Vector2(x, 462)
		SoftGlow.paint(self, head, 110.0 + flick * 6.0, Color(1.0, 0.72, 0.4, 0.2 + 0.04 * flick))
		Painted.stand(self, Painted.city("lamp"), Vector2(x, 603), 170.0, Color(1, 1, 1).lerp(Color(1.12, 1.08, 1.0), flick * 0.5 + 0.5))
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
			var cloth := Color(1.0, 0.8, 0.68) if k % 2 else Color(0.72, 0.8, 0.95)
			var hung := Painted.city("cloth")
			draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(flap / 26.0, 1), p))
			draw_texture_rect_region(hung, Rect2(-14, -1, 28, 30), Rect2(Vector2(16, 22), hung.get_size() - Vector2(32, 24)), cloth)
			draw_set_transform(Vector2.ZERO)
	_street()
	# the trough, its water as still as glass
	Painted.stand(self, Painted.city("trough"), TROUGH + Vector2(2, 3), 40.0)
	# the fountain: a bowl, and drops on their arcs
	var f := FOUNTAIN
	Painted.stand(self, Painted.city("fountain"), f + Vector2(0, 4), 104.0)
	for k in 26:
		var u := fposmod(k * 0.381 + _t[1] * 0.8, 1.0)
		var side := -1.0 if k % 2 else 1.0
		var reach := 26.0 + (k % 5) * 7.0
		draw_circle(f + Vector2(side * reach * u, -88.0 - 120.0 * u * (1.0 - u) + 54.0 * u * u), 2.6, Color(0.62, 0.78, 0.9, 0.85))

func _street() -> void:
	for b in BENCHES:
		Painted.stand(self, Painted.city("bench"), b + Vector2(0, 2), 46.0)
	Painted.stand(self, Painted.city("stall"), STALL + Vector2(0, 2), 138.0)
	for x in SACKS:
		Painted.stand(self, Painted.city("sack"), Vector2(x, 603), 46.0)
		draw_circle(Vector2(x + 16, 598), 3.0, Color(0.8, 0.6, 0.34, 0.8))
		# a thin run of sand from the tear, once its quarter moves again
		for g in 3:
			var u := fposmod(_t[2] * 1.4 + g / 3.0, 1.0)
			draw_circle(Vector2(x + 13 + u * 2.0, 578 + u * 18.0), 1.1, Color(0.85, 0.65, 0.38, 0.8 * city.awake[2]))
	for x in MOORINGS:
		Painted.stand(self, Painted.city("post"), Vector2(x, 603), 34.0)
	for b in BILLS:   # posters for the clockmakers' fair, faded, each with a clock on it
		Painted.mid(self, Painted.city("note"), b, 56.0, Color(0.86, 0.82, 0.78))
		CityBackdrop.clock(self, b + Vector2(0, -4), 9.0, 0.993, 55.0 / 60.0, Color(0.3, 0.24, 0.18), Color(0.75, 0.68, 0.55))
		for k in 2:
			draw_line(b + Vector2(-10, 12 + k * 5), b + Vector2(10, 12 + k * 5), Color(0.3, 0.24, 0.18, 0.6), 1.0)
	Painted.stand(self, Painted.city("board"), NOTICES + Vector2(0, 3), 124.0, Color(0.8, 0.77, 0.74))
