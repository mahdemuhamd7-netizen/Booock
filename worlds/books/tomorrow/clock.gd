extends MorrowPlace
## 6. The dawn clock. A water clock in a tower: what is poured into its basin today has lifted its float by
## tomorrow's dawn, and the float is a platform in the tower's shaft. The doorway to the walk beyond is
## high in the tower wall; the dawn window shows his own shape standing in it tomorrow, as the goal. Three
## jars can be poured, marked with one, two and four drops; the doorway is marked with three notches. Only
## the right water lifts the float to the doorway's sill. He stands on the float and goes through its own
## small arch, so tomorrow carries him up with it.

const SHAFT := Vector2(580, 680)
const STEP := 110.0
const NEED := 3
const JARS := [[300.0, 1], [380.0, 2], [460.0, 4]]
var poured := [false, false, false]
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

func _pour(i: int) -> void:
	poured[i] = not poured[i]
	_jars[i].prompt = "رجّع الماي" if poured[i] else "اسكب الجرة"
	Sound.play(&"drop", global_position + Vector2(JARS[i][0], -30), 0.05, -2.0)

func water() -> int:
	if is_solved():
		return NEED
	var n := 0
	for i in JARS.size():
		if poured[i]:
			n += JARS[i][1]
	return n

func float_top(ahead_now: bool) -> float:
	return -10.0 - (STEP * water() if ahead_now else 0.0)

func _turned(now: bool) -> void:
	var was := float_top(not now)
	var top := float_top(now)
	var l := at()
	var riding := l.x > SHAFT.x - 4.0 and l.x < SHAFT.y + 4.0 and absf(l.y - was) < 8.0
	_float.position.y = top
	if riding:
		var w := world.wanderer
		w.global_position = global_position + Vector2(l.x, top)
		w.velocity = Vector2.ZERO
		w.reset_physics_interpolation()

func _tick(delta: float) -> void:
	_lift = move_toward(_lift, -float_top(ahead()) / STEP, delta * 6.0)
	if not is_solved() and at().x > SHAFT.y + 70.0 and at().y < -330.0:
		solve()

func hint_spot() -> Vector2:
	if water() != NEED:
		return global_position + Vector2(380, -40)
	if not ahead():
		return global_position + Vector2((SHAFT.x + SHAFT.y) * 0.5, -60)
	return global_position + Vector2(SHAFT.y + 40, -380)

func _tower(o: Vector2, s: float, level: float, ghost: bool) -> void:
	var col := Color(0.26, 0.22, 0.26)
	draw_rect(Rect2(o + Vector2(SHAFT.x - 20, -760) * s, Vector2(20, 640) * s), col)
	draw_rect(Rect2(o + Vector2(SHAFT.y, -760) * s, Vector2(60, 320) * s), col)
	draw_rect(Rect2(o + Vector2(SHAFT.y, -340) * s, Vector2(60, 340) * s), col)
	draw_rect(Rect2(o + Vector2(SHAFT.x, -760) * s, Vector2(SHAFT.y - SHAFT.x, 760) * s), Color(0.08, 0.07, 0.1))
	# three notches by the doorway
	for k in NEED:
		draw_line(o + Vector2(SHAFT.y + 10 + k * 12, -330) * s, o + Vector2(SHAFT.y + 10 + k * 12, -316) * s, DAWN, 2.0 * maxf(s, 0.6))
	# the float, at its height
	var y := -10.0 - STEP * level
	draw_rect(Rect2(o + Vector2(SHAFT.x + 2, y) * s, Vector2(SHAFT.y - SHAFT.x - 4, 12) * s), WOOD.lightened(0.1))
	draw_rect(Rect2(o + Vector2(SHAFT.x + 4, y + 12) * s, Vector2(SHAFT.y - SHAFT.x - 8, -y - 12) * s), Color(0.24, 0.4, 0.58, 0.55))
	if ghost:
		# his own shape, standing in the doorway tomorrow
		figure(o + Vector2(SHAFT.y + 30, -340) * s, 60.0 * s, Color(DAWN.lightened(0.2), 0.9))

func _draw() -> void:
	_tower(Vector2.ZERO, 1.0, _lift, false)
	# the jars on their shelf, each marked with its drops
	draw_rect(Rect2(270, -8, 230, 8), WOOD.darkened(0.2))
	for i in JARS.size():
		var x: float = JARS[i][0]
		var c := Color(0.62, 0.42, 0.3)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 14, -8), Vector2(x + 14, -8), Vector2(x + 18, -36), Vector2(x + 8, -52), Vector2(x - 8, -52), Vector2(x - 18, -36)]), c.darkened(0.2) if poured[i] else c)
		for d in JARS[i][1]:
			draw_circle(Vector2(x - 9 + (d % 2) * 18, -60 - int(d / 2) * 9), 3.0, Color(0.5, 0.72, 1.0, 0.9))
		if poured[i]:
			draw_line(Vector2(x + 16, -36), Vector2(SHAFT.x - 10, -16), Color(0.5, 0.72, 1.0, 0.35), 2.0)
	# the dawn window: tomorrow's tower, with his shape in the doorway
	var w := window(Rect2(170, -360, 110, 130))
	_tower(Vector2(w.position.x - SHAFT.x * 0.14 + 14, w.end.y - 4), 0.14, float(water()), true)
	if world.hinting(place):
		draw_arc(hint_spot() - global_position, 26.0, 0.0, TAU, 18, Color(DAWN, 0.7), 2.0, true)
