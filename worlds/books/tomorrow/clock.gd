extends MorrowPlace
## 6. The dawn clock. A water clock in a tower: what is poured into its basin today has lifted its float by
## tomorrow's dawn, and the float is a platform in the tower's shaft. The doorway to the walk beyond is
## high in the tower wall; the dawn window shows his own shape standing in it tomorrow, as the goal. Three
## jars can be poured, marked with one, two and four drops; the doorway is marked with three notches. The
## tower holds no more than that: at the third notch a spout lets the rest over into a small basin on the
## wall, and a jar can be poured straight into it too. The small basin is cracked and loses a drop by dawn,
## and its own float holds the bar of the doorway: only at its second mark does the bar clear the way. He stands on the float and goes through its own
## small arch, so tomorrow carries him up with it.

const SHAFT := Vector2(580, 680)
const STEP := 110.0
const NEED := 3
const JARS := [[300.0, 1], [380.0, 2], [460.0, 4]]
const MARK := 2                        # the small basin's level that clears the doorway
const BASIN := Rect2(486, -236, 64, 96)
enum { KEPT, TOWER, SMALL }
var poured := [KEPT, KEPT, KEPT]
var _bar: Array[CollisionShape2D] = []
var _basin := 0.0                      # its drawn level
var _float := StaticBody2D.new()    # static: moved at once between the days, it gives him no push
var _jars: Array[Interactable] = []
var _lift := 0.0      # the float's drawn height, in steps

func _build() -> void:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(SHAFT.y - SHAFT.x, 12)
	cs.shape = sh
	cs.position = Vector2(0, 6)
	_float.add_child(cs)
	_float.position = Vector2((SHAFT.x + SHAFT.y) * 0.5, -10)
	add_child(_float)
	var a := DawnArch.new()
	a.position = Vector2(0, 0)
	a.reach = 50.0
	_float.add_child(a)
	for i in JARS.size():
		var k := i
		_jars.append(choice(Vector2(JARS[i][0], 0), "اسكب الجرة", func(): _pour(k), 36.0))
	arch(Vector2(150, 0))
	_bar = solids([Rect2(702, -440, 14, 100)])

func _pour(i: int) -> void:
	poured[i] = (poured[i] + 1) % 3
	_jars[i].prompt = ["اسكب الجرة", "بالحوض الصغير", "رجّع الماي"][poured[i]]
	Sound.play(&"ink", global_position + Vector2(JARS[i][0], -30), 0.05, -2.0)

func _sum(into: int) -> int:
	var n := 0
	for i in JARS.size():
		if poured[i] == into:
			n += JARS[i][1]
	return n

## the tower's water by dawn, in notches
func water() -> int:
	return NEED if is_solved() else mini(_sum(TOWER), NEED)

## and the small basin's: what was poured in it, what the tower let over, less the drop it loses
func small() -> int:
	return MARK if is_solved() else maxi(_sum(SMALL) + maxi(_sum(TOWER) - NEED, 0) - 1, 0)

func float_top(ahead_now: bool) -> float:
	return -10.0 - (STEP * water() if ahead_now else 0.0)

func _turned(now: bool) -> void:
	var was := float_top(not now)
	var top := float_top(now)
	var l := at()
	var riding := l.x > SHAFT.x - 4.0 and l.x < SHAFT.y + 4.0 and absf(l.y - was) < 8.0
	_float.position.y = top
	stand(_bar, not is_solved() and not (now and small() == MARK))
	if riding:
		var w := world.wanderer
		w.global_position = global_position + Vector2(l.x, top)
		w.velocity = Vector2.ZERO
		w.reset_physics_interpolation()

func _tick(delta: float) -> void:
	_lift = move_toward(_lift, -float_top(ahead()) / STEP, delta * 6.0)
	_basin = move_toward(_basin, float(small()) if ahead() else 0.0, delta * 5.0)
	if not is_solved() and at().x > SHAFT.y + 70.0 and at().y < -330.0:
		solve()

func _tower(o: Vector2, s: float, level: float, ghost: bool) -> void:
	var col := Color(0.26, 0.22, 0.26)
	Painted.slab(self, Rect2(o + Vector2(SHAFT.x - 20, -760) * s, Vector2(20, 640) * s), col)
	Painted.slab(self, Rect2(o + Vector2(SHAFT.y, -760) * s, Vector2(60, 320) * s), col)
	Painted.slab(self, Rect2(o + Vector2(SHAFT.y, -340) * s, Vector2(60, 340) * s), col)
	Painted.slab(self, Rect2(o + Vector2(SHAFT.x, -760) * s, Vector2(SHAFT.y - SHAFT.x, 760) * s), Color(0.08, 0.07, 0.1))
	# three notches by the doorway
	for k in NEED:
		draw_line(o + Vector2(SHAFT.y + 10 + k * 12, -330) * s, o + Vector2(SHAFT.y + 10 + k * 12, -316) * s, DAWN, 2.0 * maxf(s, 0.6))
	# the float, at its height
	var y := -10.0 - STEP * level
	Painted.beam(self, Rect2(o + Vector2(SHAFT.x + 2, y) * s, Vector2(SHAFT.y - SHAFT.x - 4, 12) * s), WOOD.lightened(0.1))
	Painted.slab(self, Rect2(o + Vector2(SHAFT.x + 4, y + 12) * s, Vector2(SHAFT.y - SHAFT.x - 8, -y - 12) * s), Color(0.24, 0.4, 0.58, 0.55))
	if ghost:
		# his own shape, standing in the doorway tomorrow
		figure(o + Vector2(SHAFT.y + 30, -340) * s, 60.0 * s, Color(DAWN.lightened(0.2), 0.9))

## the small basin on the wall under the tower's spout: its marks, its crack, and the chain to the doorway's bar
func _small_basin() -> void:
	var water_col := Color(0.24, 0.4, 0.58, 0.75)
	var b := BASIN
	var u := b.size.y / 5.0
	# its shelf, borne on the tower's side
	Painted.beam(self, Rect2(b.position.x - 8, b.end.y + 3, SHAFT.x - 12 - b.position.x, 7), WOOD)
	draw_line(Vector2(b.position.x + 6, b.end.y + 10), Vector2(SHAFT.x - 18, b.end.y + 62), WOOD.darkened(0.2), 5.0)
	Painted.slab(self, b, Color(0.08, 0.07, 0.1))
	var lv := minf(_basin, 5.0)
	Painted.slab(self, Rect2(b.position.x, b.end.y - lv * u, b.size.x, lv * u), water_col)
	for k in range(1, 5):
		var good: bool = k == MARK
		draw_line(Vector2(b.end.x - (26.0 if good else 12.0), b.end.y - k * u), Vector2(b.end.x, b.end.y - k * u), DAWN if good else STONE.lightened(0.2), 3.0 if good else 1.5)
	draw_polyline(PackedVector2Array([b.position, Vector2(b.position.x, b.end.y), b.end, Vector2(b.end.x, b.position.y)]), STONE.lightened(0.05), 6.0)
	# the crack, and the drop always leaving it
	draw_polyline(PackedVector2Array([Vector2(b.position.x + 14, b.end.y - 10), Vector2(b.position.x + 19, b.end.y - 3), Vector2(b.position.x + 15, b.end.y + 4)]), Color(0.05, 0.05, 0.07), 2.5)
	draw_circle(Vector2(b.position.x + 15, b.end.y + 4 + fposmod(_t * 90.0, -b.end.y - 8.0)), 2.6, Color(0.5, 0.72, 1.0, 0.8))
	# the tower's spout at the third notch, above it
	var sp := Vector2(SHAFT.x - 20, -10.0 - STEP * NEED)
	draw_line(sp, sp + Vector2(-34, 10), STONE.lightened(0.15), 7.0)
	if ahead() and not is_solved() and _sum(TOWER) > NEED:
		draw_line(sp + Vector2(-34, 12), Vector2(sp.x - 36, b.position.y + 10), Color(0.5, 0.72, 1.0, 0.6), 4.0)
	# its float, the chain over the tower, and the bar in the doorway
	var fy := b.end.y - lv * u
	Painted.beam(self, Rect2(b.position.x + 8, fy - 6, b.size.x - 34, 8), WOOD.lightened(0.15))
	draw_line(Vector2(b.position.x + 20, fy - 6), Vector2(b.position.x + 20, -470), Color(0.5, 0.45, 0.4), 1.5)
	draw_line(Vector2(b.position.x + 20, -470), Vector2(709, -470), Color(0.5, 0.45, 0.4), 1.5)
	var clear := is_solved() or absf(_basin - MARK) < 0.1
	# at its mark the gap in the bar stands in the doorway; higher or lower, wood does
	var off := (_basin - MARK) * 60.0
	if not clear:
		Painted.beam(self, Rect2(702, -440, 14, 100), WOOD.darkened(0.1))
		for k in 3:
			draw_line(Vector2(702, -430 + fposmod(k * 34.0 - off, 90.0)), Vector2(716, -424 + fposmod(k * 34.0 - off, 90.0)), DAWN.darkened(0.4), 2.0)
	else:
		Painted.beam(self, Rect2(702, -446, 14, 10), WOOD)

func _draw() -> void:
	_tower(Vector2.ZERO, 1.0, _lift, false)
	_small_basin()
	# the jars on their shelf, each marked with its drops
	Painted.beam(self, Rect2(270, -8, 230, 8), WOOD.darkened(0.2))
	for i in JARS.size():
		var x: float = JARS[i][0]
		var c := Color(0.62, 0.42, 0.3)
		Painted.cut(self, PackedVector2Array([Vector2(x - 14, -8), Vector2(x + 14, -8), Vector2(x + 18, -36), Vector2(x + 8, -52), Vector2(x - 8, -52), Vector2(x - 18, -36)]), c.darkened(0.2) if poured[i] != KEPT else c)
		for d in JARS[i][1]:
			draw_circle(Vector2(x - 9 + (d % 2) * 18, -60 - int(d / 2) * 9), 3.0, Color(0.5, 0.72, 1.0, 0.9))
		if poured[i] == TOWER:
			draw_line(Vector2(x + 16, -36), Vector2(SHAFT.x - 10, -16), Color(0.5, 0.72, 1.0, 0.45), 2.5)
		elif poured[i] == SMALL:
			draw_line(Vector2(x + 8, -52), Vector2(BASIN.get_center().x, BASIN.position.y), Color(0.5, 0.72, 1.0, 0.45), 2.5)
	# the dawn window: tomorrow's tower, with his shape in the doorway
	var w := window(Rect2(170, -360, 110, 130))
	_tower(Vector2(w.position.x - SHAFT.x * 0.14 + 14, w.end.y - 4), 0.14, float(water()), true)
