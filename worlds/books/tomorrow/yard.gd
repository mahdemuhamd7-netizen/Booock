extends MorrowPlace
## 3. The builder's yard. Two tomorrows, one after the other. A ledge too high to reach, and three small things that can be left one way or the
## other today: the bricks spread or stacked, the ladder lying or leant on the scaffold, the shutter of the
## workshop open or shut. Each changes what the builder has done by tomorrow:
## - stacked bricks: by tomorrow he has built them into a low wall, a step up; heaped at the ladder's foot
##   they are a lower step, and hold the ladder;
## - the ladder leant on the scaffold: by tomorrow he has laid its boards, a second step;
## - but with the shutter open, the night wind through the workshop blows the leant ladder down, unless something holds
##   its foot.
## On the ledge a second arch leads one day further. The workshop's door is freshly plastered: only air from
## the open shutter dries it by then. So the shutter that saves the ladder tomorrow spoils the day after.
## The dawn window shows tomorrow for the choices as they stand, so each can be tried before crossing.

const WALL := Rect2(550, -90, 70, 90)
const HEAP := Rect2(584, -64, 52, 64)
const BOARDS := Rect2(640, -160, 120, 12)
const DOOR_X := 960.0
enum { SPREAD, STACKED, HELD }
var bricks := SPREAD
var second := false           # the day after tomorrow
var ladder := false
var shutter := true
var _wall: Array[CollisionShape2D] = []
var _heap: Array[CollisionShape2D] = []
var _door: Array[CollisionShape2D] = []
var _further: DawnArch
var _boards: Array[CollisionShape2D] = []
var _b: Interactable
var _l: Interactable
var _s: Interactable

func _build() -> void:
	_wall = solids([WALL])
	_heap = solids([HEAP])
	_door = solids([Rect2(DOOR_X, -400, 30, 200)])
	_boards = solids([BOARDS], true)
	_b = choice(Vector2(400, 0), "كدّس الطابوق", func(): bricks = (bricks + 1) % 3; _names(); Sound.play(&"step_wood", global_position + Vector2(400, -10), 0.1, -4.0))
	_l = choice(Vector2(690, 0), "اسند السلّم", func(): ladder = not ladder; _names(); Sound.play(&"lever", global_position + Vector2(690, -40), 0.1, -4.0))
	_s = choice(Vector2(780, 0), "سد الشباك", func(): shutter = not shutter; _names(); Sound.play(&"panel_close" if not shutter else &"panel_open", global_position + Vector2(800, -120), 0.05, -4.0))
	arch(Vector2(200, 0))
	_further = arch(Vector2(880, -200))
	_further.to = func(): second = not second; _go_on()
	_further.words = "اعبر لليوم اللي بعده"

func _names() -> void:
	_b.prompt = ["كدّس الطابوق", "حطه عند السلّم", "فرّق الطابوق"][bricks]
	_l.prompt = "نزّل السلّم" if ladder else "اسند السلّم"
	_s.prompt = "افتح الشباك" if not shutter else "سد الشباك"

func built_wall() -> bool:
	return bricks == STACKED

func built_boards() -> bool:
	return ladder and (not shutter or bricks == HELD)

func door_dry() -> bool:
	return second and shutter

func _go_on() -> void:
	_further.words = "ارجع يوم" if second else "اعبر لليوم اللي بعده"
	Sound.play(&"reveal", world.wanderer.global_position, 0.05, -2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(world.wanderer.global_position + Vector2(0, -40), 120.0, DAWN)
	stand(_door, not is_solved() and not door_dry())

func _turned(now: bool) -> void:
	if not now:
		second = false
		_further.words = "اعبر لليوم اللي بعده"
	_further.enabled = now
	stand(_heap, is_solved() or (now and bricks == HELD))
	stand(_door, not is_solved() and not door_dry())
	stand(_wall, ahead() and built_wall() and not is_solved())
	stand(_boards, is_solved() or (ahead() and built_boards()))

func _tick(_delta: float) -> void:
	if not is_solved() and at().x > DOOR_X + 45.0 and at().y < -190.0:
		solve()

func _solved() -> void:
	bricks = HELD
	ladder = true
	shutter = true
	_turned(ahead())

## the yard as it stands on a day: `t` true for tomorrow, as the choices have made it
func _yard(o: Vector2, s: float, t: bool) -> void:
	var wall_up := t and built_wall() and not is_solved()
	var boards_up := is_solved() or (t and built_boards())
	var fallen := t and ladder and shutter and bricks != HELD and not is_solved()
	# the scaffold's poles, always standing
	for px in [640.0, 760.0]:
		Painted.beam(self, Rect2(o + Vector2(px - 3, -280) * s, Vector2(6, 280) * s), WOOD.darkened(0.25))
	draw_line(o + Vector2(640, -270) * s, o + Vector2(760, -200) * s, WOOD.darkened(0.3), 2.0 * s)
	if boards_up:
		Painted.beam(self, Rect2(o + Vector2(BOARDS.position.x, BOARDS.position.y) * s, BOARDS.size * s), WOOD.lightened(0.05))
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
					Painted.slab(self, Rect2(o + Vector2(bx, -18.0 - row * 18.0) * s, Vector2(22, 16) * s), brick.darkened(0.05 * (row % 2)))
	elif bricks != SPREAD:
		var heap_x := 380.0 if bricks == STACKED else 576.0
		for row in 4 if bricks == HELD else 3:
			for c in 3 - row / 2 if bricks == HELD else 3 - row:
				Painted.slab(self, Rect2(o + Vector2(heap_x + c * 22 + row * (6 if bricks == HELD else 11), -16 - row * 16) * s, Vector2(20, 14) * s), brick)
	else:
		for k in 9:
			Painted.slab(self, Rect2(o + Vector2(330 + k * 23 + sin(k * 2.3) * 6.0, -12 - fmod(k * 5.0, 6.0)) * s, Vector2(20, 12) * s), brick.darkened(0.08 * (k % 3)))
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
	Painted.slab(self, win, Color(0.06, 0.05, 0.07))
	if shut:
		Painted.beam(self, win, WOOD)
		draw_line(win.position + Vector2(win.size.x * 0.5, 0), win.position + Vector2(win.size.x * 0.5, win.size.y), WOOD.darkened(0.3), 2.0 * s)
	else:
		Painted.cut(self, PackedVector2Array([win.position, win.position + Vector2(-20, 6) * s, win.position + Vector2(-20, 56) * s, Vector2(win.position.x, win.end.y)]), WOOD)
		# the night wind coming through the open shutter, out over the yard
		if not t:
			for k in 3:
				var y := -130.0 + k * 16.0
				var x0 := 800.0 - fposmod(_t * 160.0 + k * 70.0, 320.0)
				draw_line(o + Vector2(x0, y) * s, o + Vector2(x0 - 40, y + 4) * s, Color(0.7, 0.78, 0.95, 0.35), 1.5 * s)

func _draw() -> void:
	# the builder's house on the ledge
	Strata.wall(self, Rect2(800, -420, 400, 220), Color(0.24, 0.2, 0.22), Strata.Kind.TIMBER)
	_yard(Vector2.ZERO, 1.0, ahead() or is_solved())
	# the workshop's door: fresh plaster, dry only by the day after, and only if the air could come in
	if not is_solved() and not door_dry():
		Painted.slab(self, Rect2(DOOR_X, -400, 30, 200), Color(0.62, 0.58, 0.54))
		for k in 5:
			var y := -390.0 + fposmod(k * 41.0 + _t * 14.0, 180.0)
			draw_line(Vector2(DOOR_X + 5 + k * 5, y), Vector2(DOOR_X + 5 + k * 5, y + 12), Color(0.78, 0.84, 0.92, 0.7), 2.0)
	else:
		Painted.slab(self, Rect2(DOOR_X, -400, 30, 40), Color(0.72, 0.66, 0.56))
	if second:
		for k in 2:
			draw_arc(Vector2(880, -390 - k * 9), 12.0, PI, TAU, 12, DAWN, 2.0)
	# the dawn window: tomorrow's yard, as the choices stand now
	var win := window(Rect2(230, -330, 150, 100))
	_yard(Vector2(win.position.x - 40.0, win.end.y - 6.0), 0.16, true)
