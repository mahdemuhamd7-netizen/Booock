extends SideRoom
## A box out of the turned sea, stones and bubbles in it. Tipped to a side, every stone goes that way until something
## stops it, and every bubble the other way. They are to come to lie where the outlines are (tools/find_float_box.py).

const INK := Sleepers.INK
const WAYS := [Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT]
@export var wide := 5
@export var high := 5
@export var blocks: Array = []                ## walled cells, each [x, y]
@export var stones: Array = []
@export var bubbles: Array = []
@export var stones_to: Array = []
@export var bubbles_to: Array = []
var at_: Array = []                           ## where each lies, the stones first
var _seen: Array = []
var _walls := {}
var _tip := Vector2.ZERO
var _spots: Array[Interactable] = []

func _build() -> void:
	gaze = 90.0
	guide("float_box", 120.0)
	spot(Vector2(230, 0), "ابدأ من جديد", again, 36.0)
	for i in 4:
		_spots.append(spot(Vector2(470 + i * 130, 0), "أمل الصندوق", func(): tip(WAYS[i]), 44.0))
	for b: Array in blocks:
		_walls[Vector2i(b[0], b[1])] = true
	at_ = _cells(stones_to + bubbles_to) if is_solved() else _cells(stones + bubbles)
	_seen = at_.map(func(c): return Vector2(c))

func _cells(of: Array) -> Array:
	return of.map(func(q): return Vector2i(q[0], q[1]))

func again() -> void:
	if not is_solved():
		Sound.play(&"shuffle", global_position + Vector2(640, -200))
		at_ = _cells(stones + bubbles)

func tip(way: Vector2i) -> void:
	if is_solved():
		return
	_tip = Vector2(way)
	Sound.play(&"skid", global_position + Vector2(640, -200), 0.08)
	var moved := true
	while moved:                              # a cell at a time: the stones first, those in front before those behind
		moved = false
		for of: Array in [[0, stones.size(), way], [stones.size(), at_.size(), -way]]:
			var own := range(of[0], of[1])
			own.sort_custom(func(a, b): return (at_[a] * of[2]).x + (at_[a] * of[2]).y > (at_[b] * of[2]).x + (at_[b] * of[2]).y)
			for i: int in own:
				var q: Vector2i = at_[i] + of[2]
				if q.x >= 0 and q.y >= 0 and q.x < wide and q.y < high and not _walls.has(q) and not at_.has(q):
					at_[i] = q
					moved = true
	var n := stones.size()
	if _cells(stones_to).all(func(c): return c in at_.slice(0, n)) and _cells(bubbles_to).all(func(c): return c in at_.slice(n)):
		solve()

func _tick(delta: float) -> void:
	_tip = _tip.move_toward(Vector2.ZERO, delta * 2.2)
	for i in at_.size():
		_seen[i] = _seen[i].move_toward(Vector2(at_[i]), delta * 14.0)
	for i in _spots:
		i.enabled = not is_solved()

func _paint() -> void:
	var u := 340.0 / maxi(wide, high)
	var o := Vector2(665, -320) - Vector2(wide, high) * u * 0.5
	SoftGlow.paint(self, Vector2(665, -320), 280.0, Color(0.6, 0.95, 1.0, 0.16 + 0.3 * joined))
	draw_set_transform(Vector2(665, -320) + _tip * 12.0, _tip.x * 0.07, Vector2.ONE)
	o -= Vector2(665, -320)
	draw_rect(Rect2(o, Vector2(wide, high) * u).grow(16), INK)
	draw_rect(Rect2(o, Vector2(wide, high) * u).grow(13), Color(0.78, 0.55, 0.46))
	draw_rect(Rect2(o, Vector2(wide, high) * u), Color(0.13, 0.36, 0.46))
	for x in wide:
		for y in high:
			var r := Rect2(o + Vector2(x, y) * u, Vector2.ONE * u).grow(-1.5)
			if _walls.has(Vector2i(x, y)):
				Painted.slab(self, r, Color(0.88, 0.66, 0.58))
			else:
				draw_rect(r, Color(1, 1, 1, 0.05))
	for i in at_.size():                      # where they are to lie: a square for a stone, a ring for a bubble
		var c: Vector2i = _cells(stones_to + bubbles_to)[i]
		_kind(o + (Vector2(c) + Vector2.ONE * 0.5) * u, u * 0.42, i < stones.size(), true)
	for i in at_.size():
		_kind(o + (_seen[i] + Vector2.ONE * 0.5) * u, u * 0.34, i < stones.size(), false)
	draw_set_transform(Vector2.ZERO)
	for i in 4:
		var p := _spots[i].position
		SoftGlow.paint(self, p + Vector2(0, -34), 58.0, Color(1.0, 0.9, 0.66, 0.6 if _spots[i].highlighted else 0.0))
		Painted.stand(self, Painted.of(TurnedSea.ART, "tap"), p + Vector2(0, 2), 56.0)
		draw_rect(Rect2(p + Vector2(-20, -104), Vector2(40, 38)), Color(Sleepers.PALE, 0.95))
		draw_rect(Rect2(p + Vector2(-20, -104), Vector2(40, 38)), INK, false, 1.5)
		var to := Vector2(WAYS[i]) * 12.0
		var side := to.orthogonal()
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -85) + to, p + Vector2(0, -85) - to * 0.7 + side * 0.9, p + Vector2(0, -85) - to * 0.7 - side * 0.9]), INK)
	Painted.slab(self, Rect2(226, -46, 8, 46), Color(0.7, 0.52, 0.48))
	draw_arc(Vector2(230, -56), 9.0, 0.6, TAU, 16, Sleepers.PALE, 3.5, true)
	if pages > 0:
		sheet(Vector2(length - 110.0, -110))

func _kind(p: Vector2, r: float, stone: bool, outline: bool) -> void:
	if stone:
		var pts := PackedVector2Array()
		for k in 9:
			pts.append(p + Vector2.from_angle(k * TAU / 8 + 0.39) * r * (1.0 + 0.06 * sin(k * 5.0)))
		if outline:
			draw_polyline(pts, Color(1.0, 0.78, 0.5), 3.5, true)
		else:
			draw_colored_polygon(pts.slice(0, 8), Color(0.56, 0.44, 0.44))
			draw_colored_polygon(PackedVector2Array([pts[4], pts[5], pts[6], p]), Color(0.74, 0.6, 0.57))
			draw_polyline(pts, INK, 2.5, true)
	elif outline:
		draw_arc(p, r, 0, TAU, 28, Color(0.72, 0.97, 1.0), 3.5, true)
	else:
		draw_circle(p, r, Color(0.7, 0.95, 1.0, 0.45))
		draw_arc(p, r, 0, TAU, 28, FOAM, 2.5, true)
		draw_arc(p, r * 0.66, 3.4, 4.5, 8, Color.WHITE, 3.5, true)

const FOAM := SeaHarbour.FOAM
