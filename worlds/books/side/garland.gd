extends SideRoom
## A garland of dream flowers. A lever is one season: every flower of its shape turns into the one or two it draws, all
## at once. A garland too long for its string does not change. It is to come out like the one drawn over it
## (tools/find_garland.py).

const INK := Sleepers.INK
@export var start := ""
@export var wanted := ""
@export var most := 9
@export var seasons: PackedStringArray = []   ## each "2>01": which shape, and what it turns into
var row := ""
var _was := ""
var _grow := 1.0
var _long := 0.0
var _spots: Array[Interactable] = []

func _build() -> void:
	gaze = 90.0
	guide("garland", 120.0)
	row = wanted if is_solved() else start
	spot(Vector2(230, 0), "ابدأ من جديد", again, 36.0)
	for i in seasons.size():
		_spots.append(spot(Vector2(lever(i), 0), "غيّر الفصل", func(): season(i), 44.0))

func lever(i: int) -> float:
	return 420.0 + i * 160.0

func again() -> void:
	if not is_solved():
		Sound.play(&"shuffle", global_position + Vector2(640, -200))
		row = start
		_grow = 0.0

func season(i: int) -> void:
	if is_solved():
		return
	var to := row.replace(seasons[i][0], seasons[i].substr(2))
	if to.length() > most:
		_long = 1.0
		Sound.play(&"tap", global_position + Vector2(640, -200))
		return
	Sound.play(&"page", global_position + Vector2(640, -200), 0.08)
	row = to
	_grow = 0.0
	if row == wanted:
		solve()

func _tick(delta: float) -> void:
	_grow = minf(1.0, _grow + delta * 3.0)
	_long = maxf(0.0, _long - delta * 2.0)
	for s in _spots:
		s.enabled = not is_solved()

func _paint() -> void:
	_string(wanted, -440.0, 0.72, 1.0)
	_string(row, -300.0, 1.0, _grow)
	SoftGlow.paint(self, Vector2(640, -300), 320.0, Color(0.8, 1.0, 0.75, 0.25 * joined))
	for i in _spots.size():
		var p := _spots[i].position
		SoftGlow.paint(self, p + Vector2(0, -34), 58.0, Color(0.85, 1.0, 0.7, 0.6 if _spots[i].highlighted else 0.0))
		Painted.stand(self, Painted.of(LastGarden.ART, "bud"), p + Vector2(0, 2), 52.0)
		var o := p + Vector2(-66, -116)
		draw_rect(Rect2(o, Vector2(132, 46)), Color(Sleepers.PALE, 0.95))
		draw_rect(Rect2(o, Vector2(132, 46)), INK, false, 1.5)
		var to := seasons[i].substr(2)
		_flower(seasons[i][0], o + Vector2(24, 23), 15.0)
		draw_colored_polygon(PackedVector2Array([o + Vector2(47, 16), o + Vector2(60, 23), o + Vector2(47, 30)]), INK)
		for k in to.length():
			_flower(to[k], o + Vector2(79 + k * 34 + (0 if to.length() > 1 else 14), 23), 15.0)
	Painted.slab(self, Rect2(226, -46, 8, 46), Color(0.42, 0.56, 0.44))
	draw_arc(Vector2(230, -56), 9.0, 0.6, TAU, 16, Sleepers.PALE, 3.5, true)
	if pages > 0:
		sheet(Vector2(length - 110.0, -110))

func _string(of: String, y: float, k: float, grown: float) -> void:
	var wide := most * 74.0 * k
	var a := Vector2(640 - wide * 0.5 - 30, y - 34 * k)
	var line := PackedVector2Array()
	for i in 25:
		line.append(a + Vector2((wide + 60) * i / 24.0, 34 * k * sin(PI * i / 24.0) + 5.0 * _long * sin(_t * 50.0) * (1.0 if k == 1.0 else 0.0)))
	draw_polyline(line, INK, 8.0 * k, true)
	draw_polyline(line, Color(0.44, 0.7, 0.46), 4.5 * k, true)
	for i in most:                                # a knot for every flower it can hold
		draw_circle(Vector2(640 + (i - (most - 1) * 0.5) * 74.0 * k, y - 34 * k + 34 * k * sin(PI * (i * 74.0 * k + 30 + 37 * k) / (wide + 60))), 3.5 * k, Sleepers.PALE)
	for i in of.length():
		_flower(of[i], Vector2(640 + (i - (of.length() - 1) * 0.5) * 74.0 * k, y + 14 * k), 28.0 * k * (0.5 + 0.5 * grown))

## three flowers told apart by their shape as well as their colour: round petals, three points, a bell
func _flower(f: String, p: Vector2, r: float) -> void:
	var tint: Color = [Color(1.0, 0.72, 0.42), Color(0.56, 0.78, 0.98), Color(0.9, 0.5, 0.72)][int(f)]
	match f:
		"0":
			for k in 6:
				draw_circle(p + Vector2.from_angle(k * TAU / 6) * r * 0.58, r * 0.44, INK)
			for k in 6:
				draw_circle(p + Vector2.from_angle(k * TAU / 6) * r * 0.58, r * 0.36, tint)
		"1":
			var pts := PackedVector2Array()
			for k in 6:
				pts.append(p + Vector2.from_angle(k * TAU / 6 - PI / 2) * r * (1.1 if k % 2 == 0 else 0.46))
			draw_colored_polygon(pts, tint)
			pts.append(pts[0])
			draw_polyline(pts, INK, 2.5, true)
		"2":
			var pts := PackedVector2Array([p + Vector2(-0.3, -0.9) * r, p + Vector2(0.3, -0.9) * r, p + Vector2(0.55, 0.1) * r, p + Vector2(0.95, 0.8) * r, p + Vector2(0, 0.55) * r, p + Vector2(-0.95, 0.8) * r, p + Vector2(-0.55, 0.1) * r])
			draw_colored_polygon(pts, tint)
			pts.append(pts[0])
			draw_polyline(pts, INK, 2.5, true)
	draw_circle(p, r * 0.24, Color(1.0, 0.95, 0.7))
	draw_arc(p, r * 0.24, 0, TAU, 14, INK, 1.5, true)
