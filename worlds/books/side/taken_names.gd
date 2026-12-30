extends SideRoom
## Names that were taken out of the records. A touch brings a name on by one, from white to pale to plain and round to white,
## and with it those its cords lead to. All are to be plain at once (tools/find_names.py).

const INK := Color(0.13, 0.12, 0.17)
@export var ties: PackedStringArray = []        ## whom each name takes along, "02" for the first and the third
var states: Array[int] = []
var _spots: Array[Interactable] = []
var _ink: Array[float] = []

func _build() -> void:
	gaze = 90.0
	guide("taken_names", 120.0)
	spot(Vector2(230, 0), "ابدأ من جديد", again, 36.0)
	for i in ties.size():
		states.append(2 if is_solved() else 0)
		_ink.append(states[i])
		_spots.append(spot(Vector2(name_x(i), 0), "المس الاسم", func(): touch(i), 50.0))

func name_x(i: int) -> float:
	return 710.0 + (i - (ties.size() - 1) * 0.5) * 126.0

func again() -> void:
	if not is_solved():
		Sound.play(&"shuffle", global_position + Vector2(230, -40))
		states.fill(0)

func touch(i: int) -> void:
	if is_solved():
		return
	Sound.play(&"page", _spots[i].global_position, 0.1)
	for k in [i] + Array(ties[i].split("")).map(func(c): return int(c)):
		states[k] = (states[k] + 1) % 3
	if states.all(func(s): return s == 2):
		solve()

func _tick(delta: float) -> void:
	for i in states.size():
		_ink[i] = move_toward(_ink[i], states[i], delta * 6.0)
		_spots[i].enabled = not is_solved()

func _paint() -> void:
	SoftGlow.paint(self, Vector2(710, -210), 380.0, Color(1.0, 0.86, 0.5, 0.35 * joined))
	for i in ties.size():
		for c in ties[i]:
			_cord(i, int(c), _spots[i].highlighted)
	for i in ties.size():
		var p := Vector2(name_x(i), -170)
		if _spots[i].highlighted:
			SoftGlow.paint(self, p, 92.0, Color(0.95, 0.72, 0.25, 0.8))
		Painted.mid(self, Painted.of(WhitePage.ART, "plate"), p, 96.0)
		var a := _ink[i] * 0.5                         # nobody can read them: a hand's strokes, each name its own
		var line := PackedVector2Array()
		for k in 24:
			line.append(p + Vector2(-34 + 68.0 * k / 23.0, 11.0 * sin(k * (0.9 + i * 0.13) + i * 2.0) * (0.5 + 0.5 * cos(k * 0.5 + i))))
		draw_polyline(line, Color(INK, a * a), 3.5, true)
		draw_line(p + Vector2(-30, 24), p + Vector2(30 - 7 * (i % 3), 24), Color(INK, a * a), 2.0, true)
		for k in 2:                                    # how far it is, for whoever cannot tell pale from plain
			draw_circle(p + Vector2(-8 + 16 * k, 40), 4.5, INK if states[i] > k else Color(0.8, 0.8, 0.82))
	Painted.slab(self, Rect2(226, -46, 8, 46), Color(0.6, 0.58, 0.6))
	draw_arc(Vector2(230, -56), 9.0, 0.6, TAU, 16, INK, 3.5, true)
	if pages > 0:
		sheet(Vector2(length - 110.0, -110))

func _cord(from: int, to: int, lit: bool) -> void:
	var s := signf(to - from)
	var up := -1.0 if s > 0.0 else 1.0                  # to the right over them, to the left under
	var a := Vector2(name_x(from) + 16.0 * s, -170 + 52.0 * up)
	var b := Vector2(name_x(to) - 16.0 * s, -170 + 52.0 * up)
	var line := PackedVector2Array()
	for j in 21:
		line.append(a.lerp(b, j / 20.0) + Vector2(0, (14.0 + 15.0 * absi(to - from)) * up * sin(PI * j / 20.0)))
	var col := Color(0.8, 0.45, 0.1) if lit else Color(0.4, 0.42, 0.52, 0.55)
	draw_polyline(line, col, 4.0 if lit else 2.0, true)
	var way := (line[20] - line[18]).normalized()
	var side := way.orthogonal() * 6.0
	draw_colored_polygon(PackedVector2Array([b + way * 3.0, b - way * 11.0 + side, b - way * 11.0 - side]), col)
