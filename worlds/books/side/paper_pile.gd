extends SideRoom
## Sheets that were never written, with only ink on them. Laid one on another they are to give the drawing on the wall.
## Each sheet laid turns those still on the shelf by a quarter (tools/find_paper_pile.py).

const INKS := {"a": Color(0.16, 0.4, 0.68), "b": Color(0.72, 0.26, 0.2), "c": Color(0.13, 0.12, 0.17)}
@export var sheets: PackedStringArray = []        ## four by four, row after row
@export var goal := ""
var laid: Array[int] = []
var _spots: Array[Interactable] = []
var _off: Interactable
var _turn := 1.0

func _build() -> void:
	gaze = 90.0
	guide("paper_pile", 120.0)
	_off = spot(Vector2(235, 0), "ارفع الصفحة العليا", lift, 40.0)
	for i in sheets.size():
		_spots.append(spot(Vector2(shelf_x(i), 0), "ضع الصفحة", func(): lay(i), 48.0))
	if is_solved():
		laid.assign(range(sheets.size()))

func shelf_x(i: int) -> float:
	return 720.0 + (i - (sheets.size() - 1) * 0.5) * 118.0

func lay(i: int) -> void:
	if i in laid or is_solved():
		return
	laid.append(i)
	_turn = 0.0
	Sound.play(&"page", _spots[i].global_position, 0.1)
	if laid.size() == sheets.size() and pile() == goal:
		solve()

func lift() -> void:
	if laid.is_empty() or is_solved():
		return
	laid.pop_back()
	_turn = 0.0
	Sound.play(&"page", _off.global_position, 0.1)

## a sheet after so many quarter turns to the right
func turned(s: String, quarters: int) -> String:
	for q in quarters % 4:
		var o := ""
		for r in 4:
			for c in 4:
				o += s[(3 - c) * 4 + r]
		s = o
	return s

func pile() -> String:
	var out := "................"
	for k in laid.size():
		var s := turned(sheets[laid[k]], k)
		for q in 16:
			if s[q] != ".":
				out[q] = s[q]
	return out

func _tick(delta: float) -> void:
	_turn = minf(1.0, _turn + delta * 4.0)
	_off.enabled = not laid.is_empty() and not is_solved()
	for i in _spots.size():
		_spots[i].enabled = not i in laid and not is_solved()

func _paint() -> void:
	SoftGlow.paint(self, Vector2(905, -300), 230.0, Color(1.0, 0.9, 0.6, 0.15 + 0.45 * joined))
	_sheet(goal, Vector2(535, -300), 38.0, 0.0)
	draw_rect(Rect2(535 - 88, -388, 176, 176), Color(0.72, 0.55, 0.25), false, 6.0)
	_sheet(goal if is_solved() else pile(), Vector2(905, -300), 38.0, 0.0)
	for i in sheets.size():
		var p := Vector2(shelf_x(i), -92)
		Painted.slab(self, Rect2(p.x - 46, -50, 92, 8), Color(0.8, 0.78, 0.74))
		if _spots[i].highlighted:
			SoftGlow.paint(self, p, 80.0, Color(0.95, 0.72, 0.25, 0.8))
		if not i in laid:
			_sheet(turned(sheets[i], laid.size()), p, 18.0, (_turn - 1.0) * PI * 0.5)
	SoftGlow.paint(self, Vector2(235, -40), 60.0, Color(0.95, 0.72, 0.25, 0.7 if _off.highlighted else 0.1))
	Painted.slab(self, Rect2(231, -46, 8, 46), Color(0.5, 0.45, 0.42))
	draw_colored_polygon(PackedVector2Array([Vector2(235, -76), Vector2(252, -50), Vector2(218, -50)]), LawRoom.INK)
	if pages > 0:
		sheet(Vector2(length - 110.0, -110))

func _sheet(s: String, c: Vector2, k: float, lean: float) -> void:
	draw_set_transform(c, lean)
	draw_rect(Rect2(Vector2(-2, -2) * k - Vector2(5, 5), Vector2(4, 4) * k + Vector2(10, 10)), Color(0.98, 0.97, 0.93))
	draw_rect(Rect2(Vector2(-2, -2) * k - Vector2(5, 5), Vector2(4, 4) * k + Vector2(10, 10)), LawRoom.INK, false, 2.0)
	for q in 16:
		if s[q] == ".":
			continue
		var r := Rect2(Vector2(q % 4 - 2, floori(q / 4.0) - 2) * k, Vector2(k, k)).grow(-0.5)
		draw_rect(r, INKS[s[q]])
		if s[q] == "a":                      # each ink has its own hatching too
			draw_line(r.position, r.end, Color(1, 1, 1, 0.55), k * 0.1, true)
		elif s[q] == "b":
			draw_circle(r.get_center(), k * 0.17, Color(1, 1, 1, 0.6))
	draw_set_transform(Vector2.ZERO)
