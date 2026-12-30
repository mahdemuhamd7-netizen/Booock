extends SideRoom
## A strip of paper hung along a wall, folded at any of its creases, the shorter side over the longer (the right one
## when they are equal). In one room PUNCHES holes must leave the asked squares pierced; in the other the strip is
## folded down to one square and the squares must lie in the asked order (tools/find_strip.py).

const CELL := 90.0
const LEFT := 230.0
const HIGH := 96.0            ## how high over the ground the strip hangs
const TINY := 24.0
const CREAM := Color(0.98, 0.91, 0.76)
const INK := Sleepers.INK
@export var squares := 9
@export var holes := ""                       ## the squares to be pierced: o, or .
@export var punches := 2
@export var pile: Array = []                  ## or the order asked for, from the top down
var strip: Array = []                         ## by place: its layers, from the wall outwards
var place := 0                                ## where on the wall the strip's first square is
var pierced := {}
var left := 0
var _over := 0.0
var _turn := 0.0                              ## the fold being made: 1 at its start
var _moved := []                              ## [crease, was it the right side, its layers]
var _creases: Array[Interactable] = []
var _middles: Array[Interactable] = []

func _build() -> void:
	gaze = 90.0
	guide("strip_pile" if holes == "" else "strip_holes", 120.0)
	spot(Vector2(178, 0), "ابدأ من جديد", again, 26.0)
	for i in range(1, squares):
		_creases.append(spot(Vector2(LEFT + i * CELL, 0), "اطوِ من هنا", func(): fold(i - place), 22.0))
	if holes != "":
		for i in squares:
			_middles.append(spot(Vector2(LEFT + (i + 0.5) * CELL, 0), "اثقب هنا", func(): punch(i - place), 22.0))
	flat()

func flat() -> void:
	strip = range(squares).map(func(i): return [i])
	place = 0
	pierced = {}
	left = punches
	_over = 0.0
	_turn = 0.0

func again() -> void:
	if not is_solved():
		Sound.play(&"page", global_position + Vector2(LEFT, -HIGH))
		flat()

func fold(i: int) -> void:
	if is_solved() or _over > 0.0 or _turn > 0.0 or i < 1 or i >= strip.size():
		return
	var a := strip.slice(0, i)
	var b := strip.slice(i)
	var right := b.size() <= a.size()
	var goes := b if right else a
	var stays := a if right else b
	_moved = [i + place, right, goes.duplicate(true)]
	for j in goes.size():
		var layers: Array = goes[j if right else goes.size() - 1 - j].duplicate()
		layers.reverse()
		stays[stays.size() - 1 - j if right else j].append_array(layers)
	strip = stays
	if not right:
		place += i
	_turn = 1.0
	Sound.play(&"page", global_position + Vector2(LEFT + (i + place) * CELL, -HIGH), 0.1)
	if holes == "" and strip.size() == 1:
		var found: Array = strip[0].duplicate()
		found.reverse()
		_judge(found == pile)

func punch(i: int) -> void:
	if is_solved() or _over > 0.0 or _turn > 0.0 or left <= 0 or i < 0 or i >= strip.size():
		return
	for s: int in strip[i]:
		pierced[s] = true
	left -= 1
	Sound.play(&"seal_crack", global_position + Vector2(LEFT + (i + place + 0.5) * CELL, -HIGH))
	if left == 0:
		_judge(range(squares).all(func(s): return pierced.has(s) == (holes[s] == "o")))

func _judge(right: bool) -> void:
	if right:
		solve()
	else:
		_over = 2.2

func _tick(delta: float) -> void:
	_turn = move_toward(_turn, 0.0, delta * 3.0)
	var idle := not is_solved() and _over <= 0.0
	for k in _creases.size():
		_creases[k].enabled = idle and k + 1 > place and k + 1 < place + strip.size()
	for k in _middles.size():
		_middles[k].enabled = idle and k >= place and k < place + strip.size()
	if _over > 0.0:
		_over -= delta
		if _over <= 0.0:
			Sound.play(&"shuffle", global_position + Vector2(640, -200))
			flat()

func _paint() -> void:
	draw_line(Vector2(LEFT - 30, -HIGH - CELL - 10), Vector2(LEFT + squares * CELL + 30, -HIGH - CELL - 10), Color(0.8, 0.6, 0.38), 3.0)
	var shown := is_solved() or (_over > 0.0 and holes != "")          # judged, it is spread out again to be seen
	var now: Array = range(squares).map(func(i): return [i]) if shown and holes != "" else strip
	var from := 0 if shown and holes != "" else place
	for i in now.size():
		_square(Vector2(LEFT + (from + i) * CELL, -HIGH - CELL), 1.0, now[i])
		_layers(Vector2(LEFT + (from + i + 0.5) * CELL, -HIGH - CELL - 20), now[i])
	if _turn > 0.0 and not shown:            # the side that is coming over
		var x: float = LEFT + _moved[0] * CELL
		var goes: Array = _moved[2]
		for j in goes.size():
			var k := cos((1.0 - _turn) * PI)
			var off: float = (j if _moved[1] else j - goes.size()) * CELL * k
			_square(Vector2(x + off, -HIGH - CELL), k, goes[j] if k > 0.0 else [goes[j][0]])
	for i in _creases.size():                 # where the hand would fold
		if _creases[i].highlighted:
			var x := LEFT + (i + 1) * CELL
			for d in 8:
				draw_line(Vector2(x, -HIGH - CELL - 6 + d * 13), Vector2(x, -HIGH - CELL + 2 + d * 13), Color(0.86, 0.3, 0.24), 3.5)
	for i in _middles.size():
		if _middles[i].highlighted:
			draw_arc(Vector2(LEFT + (i + 0.5) * CELL, -HIGH - CELL * 0.5), 17.0, 0, TAU, 24, Color(0.86, 0.3, 0.24), 3.5, true)
	if holes != "":
		var o := Vector2(640 - squares * 22, -420)
		for i in squares:                    # what is asked
			draw_rect(Rect2(o + Vector2(i * 44, 0), Vector2(44, 44)), CREAM)
			draw_rect(Rect2(o + Vector2(i * 44, 0), Vector2(44, 44)), INK, false, 2.0)
			if holes[i] == "o":
				_hole(o + Vector2(i * 44 + 22, 22), 9.0)
		for k in punches:                    # and how many holes are left to make
			draw_circle(o + Vector2(squares * 22 + (k - (punches - 1) * 0.5) * 30, 66), 9.0, Color(0.86, 0.3, 0.24) if k < left else Color(1, 1, 1, 0.12))
	else:
		_layers(Vector2(1120, -130), pile, true, 1.2)
	Painted.slab(self, Rect2(174, -46, 8, 46), Color(0.6, 0.38, 0.32))
	draw_arc(Vector2(178, -56), 9.0, 0.6, TAU, 16, CREAM, 3.5, true)
	if pages > 0:
		sheet(Vector2(length - 90.0, -110))

func _square(p: Vector2, k: float, layers: Array) -> void:
	var top: int = layers[-1]
	var r := Rect2(p, Vector2(CELL * k, CELL)).abs()
	draw_rect(Rect2(r.position + Vector2(5, 6), r.size), Color(0, 0, 0, 0.22))
	var tone := CREAM.darkened(0.05 * (top % 2) + 0.25 * (1.0 - absf(k)))
	draw_rect(r, tone)
	draw_rect(r, INK, false, 2.0)
	if absf(k) > 0.5:
		if holes == "":
			_number(r.get_center(), top, 30)
		if layers.any(func(s): return pierced.has(s)) and pierced.has(top):
			_hole(r.get_center(), 15.0)

func _hole(p: Vector2, r: float) -> void:
	draw_circle(p, r, Color(0.12, 0.07, 0.1))
	draw_arc(p, r, 0, TAU, 28, INK, 2.0, true)

func _number(p: Vector2, i: int, size: int) -> void:
	var hue := Color.from_hsv(fposmod(0.02 + i * 0.125, 1.0), 0.62, 0.62)
	var font := ThemeDB.fallback_font
	draw_circle(p, size * 0.72, hue)
	draw_arc(p, size * 0.72, 0, TAU, 28, INK, 1.8, true)
	draw_string(font, p + Vector2(-size, size * 0.34), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, size * 2, size, CREAM)

## what lies on one place, drawn apart: the wall's side below, the nearest on top
func _layers(foot: Vector2, layers: Array, from_top := false, k := 1.0) -> void:
	if layers.size() < 2 and holes != "":
		return
	var n := layers.size()
	for j in n:
		var s: int = layers[n - 1 - j if from_top else j]
		var r := Rect2(foot + Vector2(-30 * k, -(j + 1) * TINY * k), Vector2(60, TINY - 4) * k)
		draw_rect(r, CREAM)
		draw_rect(r, INK, false, 1.5)
		if holes == "":
			_number(r.get_center(), s, int(12 * k))
		elif pierced.has(s):
			_hole(r.get_center(), 6.0)
