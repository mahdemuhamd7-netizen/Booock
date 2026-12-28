extends MorrowPlace
## 3. The builder's yard. A ledge too high to reach, and three small things that can be left one way or the
## other today: the bricks spread or stacked, the ladder lying or leant on the scaffold, the shutter of the
## workshop open or shut. Each changes what the builder has done by tomorrow:
## - stacked bricks: by tomorrow he has built them into a low wall, a step up;
## - the ladder leant on the scaffold: by tomorrow he has laid its boards, a second step;
## - but with the shutter open, the night wind through the workshop blows the leant ladder down.
## The dawn window shows tomorrow for the choices as they stand, so each can be tried before crossing.

const WALL := Rect2(550, -90, 70, 90)
const BOARDS := Rect2(640, -180, 120, 12)
var bricks := false
var ladder := false
var shutter := true
var _wall: Array[CollisionShape2D] = []
var _boards: Array[CollisionShape2D] = []
var _b: Interactable
var _l: Interactable
var _s: Interactable

func _build() -> void:
	_wall = solids([WALL])
	_boards = solids([BOARDS], true)
	_b = choice(Vector2(400, 0), "كدّس الطابوق", func(): bricks = not bricks; _names(); Sound.play(&"step_wood", global_position + Vector2(400, -10), 0.1, -4.0))
	_l = choice(Vector2(690, 0), "اسند السلّم", func(): ladder = not ladder; _names(); Sound.play(&"lever", global_position + Vector2(690, -40), 0.1, -4.0))
	_s = choice(Vector2(780, 0), "سد الشباك", func(): shutter = not shutter; _names(); Sound.play(&"panel_close" if not shutter else &"panel_open", global_position + Vector2(800, -120), 0.05, -4.0))
	arch(Vector2(200, 0))

func _names() -> void:
	_b.prompt = "فرّق الطابوق" if bricks else "كدّس الطابوق"
	_l.prompt = "نزّل السلّم" if ladder else "اسند السلّم"
	_s.prompt = "افتح الشباك" if not shutter else "سد الشباك"

func built_wall() -> bool:
	return bricks

func built_boards() -> bool:
	return ladder and not shutter

func _turned(_ahead: bool) -> void:
	stand(_wall, is_solved() or (ahead() and built_wall()))
	stand(_boards, is_solved() or (ahead() and built_boards()))

func _tick(_delta: float) -> void:
	if not is_solved() and at().x > 812.0 and at().y < -190.0:
		solve()

func _solved() -> void:
	bricks = true
	ladder = true
	shutter = false
	_turned(ahead())

func hint_spot() -> Vector2:
	if not bricks:
		return global_position + Vector2(400, -30)
	if not ladder:
		return global_position + Vector2(690, -60)
	if shutter:
		return global_position + Vector2(790, -120)
	return global_position + Vector2(200, -60)

## the yard as it stands on a day: `t` true for tomorrow, as the choices have made it
func _yard(o: Vector2, s: float, t: bool) -> void:
	var wall_up := is_solved() or (t and built_wall())
	var boards_up := is_solved() or (t and built_boards())
	var fallen := t and ladder and shutter and not is_solved()
	# the scaffold's poles, always standing
	for px in [640.0, 760.0]:
		draw_rect(Rect2(o + Vector2(px - 3, -280) * s, Vector2(6, 280) * s), WOOD.darkened(0.25))
	draw_line(o + Vector2(640, -270) * s, o + Vector2(760, -200) * s, WOOD.darkened(0.3), 2.0 * s)
	if boards_up:
		draw_rect(Rect2(o + Vector2(BOARDS.position.x, BOARDS.position.y) * s, BOARDS.size * s), WOOD.lightened(0.05))
		for k in 4:
			draw_line(o + Vector2(BOARDS.position.x + k * 30, BOARDS.position.y) * s, o + Vector2(BOARDS.position.x + k * 30, BOARDS.end.y) * s, WOOD.darkened(0.3), 1.5 * s)
	# the bricks: spread over the yard, stacked, or tomorrow a wall
	var brick := Color(0.58, 0.32, 0.24)
	if wall_up:
		for row in 5:
			for c in 3:
				var off := 12.0 if row % 2 == 0 else 0.0
				var bx := WALL.position.x + c * 24.0 - off * 0.5
				if bx + 24.0 <= WALL.end.x + 1.0 and bx >= WALL.position.x - 1.0:
					draw_rect(Rect2(o + Vector2(bx, -18.0 - row * 18.0) * s, Vector2(22, 16) * s), brick.darkened(0.05 * (row % 2)))
	elif bricks:
		for row in 3:
			for c in 3 - row:
				draw_rect(Rect2(o + Vector2(380 + c * 22 + row * 11, -16 - row * 16) * s, Vector2(20, 14) * s), brick)
	else:
		for k in 9:
			draw_rect(Rect2(o + Vector2(330 + k * 23 + sin(k * 2.3) * 6.0, -12 - fmod(k * 5.0, 6.0)) * s, Vector2(20, 12) * s), brick.darkened(0.08 * (k % 3)))
	# the ladder: lying in the yard, leant on the scaffold, or blown down in the night
	var lc := WOOD.lightened(0.1)
	var a: Vector2
	var b: Vector2
	if ladder and not fallen:
		a = Vector2(600, 0)
		b = Vector2(650, -230)
	elif fallen:
		a = Vector2(560, -4)
		b = Vector2(790, -16)
	else:
		a = Vector2(600, -4)
		b = Vector2(830, -4)
	for side: float in [-6.0, 6.0]:
		var n := (b - a).orthogonal().normalized() * side
		draw_line(o + (a + n) * s, o + (b + n) * s, lc, 3.0 * s)
	for k in 8:
		var p := a.lerp(b, (k + 0.5) / 8.0)
		var n := (b - a).orthogonal().normalized() * 6.0
		draw_line(o + (p - n) * s, o + (p + n) * s, lc, 2.0 * s)
	# the workshop on the ledge, and its shutter
	var shut := not shutter
	var win := Rect2(o + Vector2(820, -150) * s, Vector2(40, 50) * s)
	draw_rect(win, Color(0.06, 0.05, 0.07))
	if shut:
		draw_rect(win, WOOD)
		draw_line(win.position + Vector2(win.size.x * 0.5, 0), win.position + Vector2(win.size.x * 0.5, win.size.y), WOOD.darkened(0.3), 2.0 * s)
	else:
		draw_colored_polygon(PackedVector2Array([win.position, win.position + Vector2(-20, 6) * s, win.position + Vector2(-20, 56) * s, Vector2(win.position.x, win.end.y)]), WOOD)
		# the night wind coming through the open shutter, out over the yard
		if not t:
			for k in 3:
				var y := -130.0 + k * 16.0
				var x0 := 800.0 - fposmod(_t * 160.0 + k * 70.0, 320.0)
				draw_line(o + Vector2(x0, y) * s, o + Vector2(x0 - 40, y + 4) * s, Color(0.7, 0.78, 0.95, 0.35), 1.5 * s)

func _draw() -> void:
	# the builder's house on the ledge
	Textures.rect(self, Rect2(800, -420, 400, 220), Color(0.24, 0.2, 0.22), 0.35)
	_yard(Vector2.ZERO, 1.0, ahead())
	# the dawn window: tomorrow's yard, as the choices stand now
	var win := window(Rect2(230, -330, 150, 100))
	_yard(Vector2(win.position.x - 40.0, win.end.y - 6.0), 0.16, true)
	if world.hinting(place):
		var spot := hint_spot() - global_position
		draw_arc(spot, 26.0, 0.0, TAU, 18, Color(DAWN, 0.7), 2.0, true)
