extends SideRoom
## A drum of plates that goes round `times` times, and a pen that does what each plate says as it passes: a step, two
## steps, a turn, or the pen lifted and set down. Every plate is used, and one order of them draws what is asked for
## (tools/find_drum.py).

const INK := Sleepers.INK
const PALE := Sleepers.PALE
const FIRST := 330.0
const UNIT := 34.0
@export var plates := ""                      ## as they lie at first
@export var answer := ""
@export var times := 4
var order := ""
var held := -1                                ## the plate he has taken out, to change with another
var lines := {}
var _asked := {}
var _pen := [Vector2i.ZERO, 0, true]          ## where it is, the way it looks, and is it down
var _beat := -1.0                             ## how far the drum has gone, in plates; -1 and it stands
var _spots: Array[Interactable] = []

func _build() -> void:
	gaze = 90.0
	order = plates
	guide("drum_pen" if "U" in plates else "drum", 110.0)
	spot(Vector2(220, 0), "دوّر الطبلة", run, 40.0)
	for i in plates.length():
		_spots.append(spot(Vector2(slot(i), 0), "بدّل الصفيحة", func(): swap(i), 40.0))
	_asked = drawn(answer, times * answer.length())[0]
	if is_solved():
		order = answer
		lines = _asked

func slot(i: int) -> float:
	return FIRST + i * 102.0

## what is drawn after so many plates have passed, and the pen as they leave it
func drawn(by: String, many: int) -> Array:
	var p := Vector2i.ZERO
	var way := 0
	var down := true
	var all := {}
	for k in many:
		match by[k % by.length()]:
			"L": way = (way + 3) % 4
			"R": way = (way + 1) % 4
			"U": down = not down
			var c:
				for j in 2 if c == "D" else 1:
					var q: Vector2i = p + [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][way]
					if down:
						all[[mini(p.x, q.x), mini(p.y, q.y), maxi(p.x, q.x), maxi(p.y, q.y)]] = true
					p = q
	return [all, p, way, down]

func swap(i: int) -> void:
	if is_solved() or _beat >= 0.0:
		return
	Sound.play(&"tap", _spots[i].global_position, 0.05)
	if held < 0:
		held = i
		return
	var a := order[held]
	order[held] = order[i]
	order[i] = a
	held = -1

func run() -> void:
	if is_solved() or _beat >= 0.0:
		return
	held = -1
	_beat = 0.0
	Sound.play(&"lever", global_position + Vector2(220, 0))

func _tick(delta: float) -> void:
	for i in _spots:
		i.enabled = not is_solved()
	if _beat < 0.0:
		return
	var was := int(_beat)
	_beat += delta * 7.0
	var now := mini(int(_beat), times * order.length())
	var d := drawn(order, now)
	lines = d[0]
	_pen = [d[1], d[2], d[3]]
	if now > was:
		Sound.play(&"quill", global_position + Vector2(640, -200), 0.1)
	if now == times * order.length():
		_beat = -1.0
		if lines.size() == _asked.size() and lines.has_all(_asked.keys()):
			solve()

func _paint() -> void:
	_sheet(Vector2(560, -330), UNIT, lines, true)
	_sheet(Vector2(980, -330), UNIT * 0.62, _asked, false)
	SoftGlow.paint(self, Vector2(560, -330), 260.0, Color(1.0, 0.85, 0.5, 0.16 * joined))
	for k in times:                               # how many times it goes round
		draw_arc(Vector2(764, -430 + k * 24), 8.0, 0.5, TAU, 16, Color(PALE, 1.0 if _beat >= 0.0 and int(_beat) / order.length() == k else 0.5), 3.0, true)
	draw_texture_rect(Painted.of(MechanicalCity.ART, "gear"), Rect2(160, -150, 120, 120), false)
	Painted.stand(self, Painted.of(MechanicalCity.ART, "handle"), Vector2(220, 2), 66.0)
	for i in order.length():
		var p := Vector2(slot(i), 0)
		var up := 26.0 if held == i else 0.0
		var now := _beat >= 0.0 and int(_beat) % order.length() == i
		SoftGlow.paint(self, p + Vector2(0, -50), 62.0, Color(1.0, 0.85, 0.5, 0.7 if now or _spots[i].highlighted else 0.0))
		Painted.slab(self, Rect2(p.x - 30, -16, 60, 16), Color(0.4, 0.32, 0.26))
		Painted.slab(self, Rect2(p.x - 32, -84 - up, 64, 66), Color(0.8, 0.6, 0.34) if now else Color(0.62, 0.48, 0.32))
		for s: Vector2 in [Vector2(-26, -78), Vector2(26, -78), Vector2(-26, -24), Vector2(26, -24)]:
			draw_circle(p + s - Vector2(0, up), 2.5, INK)
		_says(order[i], p + Vector2(0, -51 - up))
	if pages > 0:
		sheet(Vector2(length - 110.0, -110))

func _head(p: Vector2, to: Vector2) -> void:
	var n := to.orthogonal()
	draw_colored_polygon(PackedVector2Array([p + to, p - to * 0.6 + n, p - to * 0.6 - n]), INK)

func _says(what: String, p: Vector2) -> void:
	match what:
		"F":
			draw_line(p + Vector2(0, 16), p + Vector2(0, -4), INK, 4.0)
			_head(p + Vector2(0, -8), Vector2(0, -8))
		"D":
			draw_line(p + Vector2(0, 20), p + Vector2(0, -8), INK, 4.0)
			_head(p + Vector2(0, -14), Vector2(0, -8))
			_head(p + Vector2(0, 2), Vector2(0, -8))
		"L", "R":
			var s := 1.0 if what == "R" else -1.0
			draw_polyline(PackedVector2Array([p + Vector2(-s * 10, 16), p + Vector2(-s * 10, -4), p + Vector2(-s * 4, -10), p + Vector2(s * 4, -10)]), INK, 4.0, true)
			_head(p + Vector2(s * 9, -10), Vector2(s * 8, 0))
		"U":                                      # the pen, and the line it leaves and does not
			draw_line(p + Vector2(-4, 4), p + Vector2(10, -16), INK, 6.0)
			_head(p + Vector2(-6, 7), Vector2(-4, 6))
			for x in [-20, -8, 4, 16]:
				draw_line(p + Vector2(x, 19), p + Vector2(x + 7, 19), INK, 3.0)

func _sheet(c: Vector2, u: float, what: Dictionary, pen: bool) -> void:
	var r := Rect2(c - Vector2.ONE * u * 4.6, Vector2.ONE * u * 9.2)
	draw_rect(r.grow(8), INK)
	draw_rect(r.grow(5), Color(0.6, 0.45, 0.28))
	draw_rect(r, Color(0.95, 0.9, 0.78))
	var lo := Vector2i(99, 99)                    # the asked drawing in the middle, and the other on the same dots
	var hi := -lo
	for l: Array in _asked:
		lo = Vector2i(mini(lo.x, l[0]), mini(lo.y, l[1]))
		hi = Vector2i(maxi(hi.x, l[2]), maxi(hi.y, l[3]))
	var o := c - Vector2(lo + hi) * 0.5 * u
	for x in range(-9, 10):
		for y in range(-9, 10):
			var q := o + Vector2(x, y) * u
			if r.has_point(q):
				draw_circle(q, 1.6, Color(0.5, 0.4, 0.3, 0.5))
	for l: Array in what:
		var a := o + Vector2(l[0], l[1]) * u
		var b := o + Vector2(l[2], l[3]) * u
		if r.has_point(a) and r.has_point(b):
			draw_line(a, b, Color(0.17, 0.14, 0.24), 5.0 if pen else 4.0)
			draw_circle(a, 2.5, Color(0.17, 0.14, 0.24))
			draw_circle(b, 2.5, Color(0.17, 0.14, 0.24))
	draw_arc(o, 6.0, 0, TAU, 16, Color(0.75, 0.25, 0.2), 2.5, true)      # where the pen begins, looking up
	if pen and _beat >= 0.0:
		var q := o + Vector2(_pen[0]) * u
		if r.has_point(q):
			draw_circle(q, 7.0, Color(0.8, 0.3, 0.2) if _pen[2] else Color(0.8, 0.3, 0.2, 0.4))
			_head(q, Vector2(0, -9).rotated(_pen[1] * PI / 2))
