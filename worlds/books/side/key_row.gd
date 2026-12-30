extends SideRoom
## A row of keys, each in its own lock. A key turns only while its lock is shut, and while the lock it hangs behind is open.
## It opens its lock, and shuts those it is tied to. All are to be open at once (tools/find_key_row.py).

const INK := Sleepers.INK
@export var needs: PackedInt32Array = []       ## the lock each key hangs behind, or -1
@export var shuts: PackedStringArray = []      ## the locks each key shuts, "02" for the first and the third
var open: Array[bool] = []
var _spots: Array[Interactable] = []
var _turn: Array[float] = []
var _no := -1
var _no_t := 0.0

func _build() -> void:
	gaze = 90.0
	guide("key_row", 120.0)
	spot(Vector2(230, 0), "ابدأ من جديد", again, 36.0)
	for i in needs.size():
		open.append(is_solved())
		_turn.append(1.0 if is_solved() else 0.0)
		_spots.append(spot(Vector2(lock_x(i), 0), "أدر المفتاح", func(): turn(i), 50.0))

func lock_x(i: int) -> float:
	return 700.0 + (i - (needs.size() - 1) * 0.5) * 124.0

func again() -> void:
	if not is_solved():
		Sound.play(&"shuffle", global_position + Vector2(640, -200))
		open.fill(false)

func turn(i: int) -> void:
	if is_solved():
		return
	if open[i] or (needs[i] >= 0 and not open[needs[i]]):
		_no = i
		_no_t = 1.0
		Sound.play(&"tap", _spots[i].global_position)
		return
	Sound.play(&"gate", _spots[i].global_position, 0.12, -6.0)
	open[i] = true
	for k in shuts[i]:
		open[int(k)] = false
	if false not in open:
		solve()

func _tick(delta: float) -> void:
	_no_t = maxf(0.0, _no_t - delta * 3.0)
	for i in _turn.size():
		_turn[i] = move_toward(_turn[i], 1.0 if open[i] else 0.0, delta * 4.0)
		_spots[i].enabled = not is_solved()

func _paint() -> void:
	SoftGlow.paint(self, Vector2(700, -200), 380.0, Color(1.0, 0.8, 0.5, 0.12 + 0.3 * joined))
	for i in needs.size():                      # over the locks a chain to the one it hangs behind, under them ties to those it shuts
		var lit := _spots[i].highlighted
		if needs[i] >= 0:
			_tie(i, needs[i], -250.0, -1.0, Color(0.98, 0.83, 0.5) if open[needs[i]] else Color(0.62, 0.5, 0.42), lit)
		for k in shuts[i]:
			_tie(i, int(k), -150.0, 1.0, Color(0.9, 0.36, 0.3), lit)
	for i in needs.size():
		var p := Vector2(lock_x(i) + (4.0 * sin(_t * 55.0) * _no_t if _no == i else 0.0), -200)
		if _spots[i].highlighted:
			SoftGlow.paint(self, p, 80.0, Color(1.0, 0.86, 0.6, 0.6))
		Painted.mid(self, Painted.of(SevenDoors.ART, "bolt_open" if open[i] else "bolt_shut"), p, 92.0)
		draw_set_transform(p + Vector2(0, 8), _turn[i] * PI * 0.5)
		Painted.mid(self, Painted.of(SevenDoors.ART, "key"), Vector2(0, 0), 44.0)
		draw_set_transform(Vector2.ZERO)
		Painted.stand(self, Painted.of(SevenDoors.ART, "plinth"), Vector2(lock_x(i), 2), 20.0)
	Painted.slab(self, Rect2(226, -46, 8, 46), Color(0.5, 0.33, 0.26))
	draw_arc(Vector2(230, -56), 9.0, 0.6, TAU, 16, Sleepers.PALE, 3.5, true)
	if pages > 0:
		sheet(Vector2(length - 110.0, -110))

## an arc from one lock to another with an arrowhead at its end; the ones of the key he stands at are bright
func _tie(from: int, to: int, y: float, down: float, col: Color, lit: bool) -> void:
	var s := signf(to - from)
	var a := Vector2(lock_x(from) + 14.0 * s, y)
	var b := Vector2(lock_x(to) - 14.0 * s, y)
	var h := (20.0 + 17.0 * absi(to - from)) * down
	var line := PackedVector2Array()
	for j in 21:
		line.append(a.lerp(b, j / 20.0) + Vector2(0, h * sin(PI * j / 20.0)))
	draw_polyline(line, Color(INK, 0.9), 7.0 if lit else 4.0, true)
	draw_polyline(line, Color(col, 1.0 if lit else 0.45), 4.0 if lit else 2.0, true)
	var way := (line[20] - line[18]).normalized()
	var side := way.orthogonal() * 6.0
	draw_colored_polygon(PackedVector2Array([b + way * 3.0, b - way * 11.0 + side, b - way * 11.0 - side]), Color(col, 1.0 if lit else 0.6))
