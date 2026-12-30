extends SideRoom
## Book 2's secret room. Boards on rails, each drawn by the dust from where it lies today to where it stood
## yesterday. He touches the one he stands on and it goes back to yesterday with him aboard; whichever stood
## there before comes home. Three marks must be passed in one climb, for a touch of the ground puts them out,
## and only then does the high ledge take him. Eight boards, twelve touches by easy jumps, and no way shorter
## than nine by hard ones (found and checked by a search over every state; the test plays it).

const BOARDS := [[0, 4, 2], [0, 5, 6], [1, 0, 3], [1, 6, 5], [2, 0, 2], [2, 4, 5], [3, 2, 1], [3, 6, 3]]   # row, today, yesterday
const MARKS := [[2, 2], [0, 6], [1, 2]]       # row, column
const TOP := [4, 0]
const X0 := 230.0
const COL := 140.0
const ROW := 85.0
const SIZE := Vector2(84, 12)
const SPEED := 230.0
const DUSK := Yesterday.DUSK
const TRACE := Yesterday.TRACE
var held := -1
var lit := [false, false, false]
var _bodies: Array[AnimatableBody2D] = []
var _touch: Interactable
var _on := -1

func _build() -> void:
	gaze = 40.0
	guide("rails", 130.0)
	for b in BOARDS:
		var body := AnimatableBody2D.new()
		body.sync_to_physics = false
		body.position = cell(b[0], b[1])
		add_child(body)
		box(body, Rect2(Vector2(-SIZE.x * 0.5, 0), SIZE), true)
		_bodies.append(body)
	var still := StaticBody2D.new()
	add_child(still)
	box(still, Rect2(cell(TOP[0], TOP[1]) - Vector2(SIZE.x * 0.5, 0), SIZE), true)
	_touch = spot(Vector2.ZERO, "رجّعه لأمس", func(): _send(), 60.0)
	if is_solved():
		lit = [true, true, true]

func cell(row: int, col: int) -> Vector2:
	return Vector2(X0 + col * COL, -(row + 1) * ROW)

## the board bearing him, or -1
func under() -> int:
	if not world.wanderer.is_on_floor():
		return -1
	for i in BOARDS.size():
		var d := at() - _bodies[i].position
		if absf(d.x) < SIZE.x * 0.5 + 10.0 and absf(d.y) < 6.0:
			return i
	return -1

func _send() -> void:
	if _on < 0 or _on == held:
		return
	held = _on
	Sound.play(&"reveal", world.wanderer.global_position, 0.06, -4.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(world.wanderer.global_position, 50.0, DUSK)

func _tick(delta: float) -> void:
	if AbilityManager.time_runs():
		for i in BOARDS.size():
			var b: Array = BOARDS[i]
			_bodies[i].position.x = move_toward(_bodies[i].position.x, cell(b[0], b[2] if i == held else b[1]).x, delta * SPEED)
	_on = under() if _inside else -1
	_touch.enabled = _on >= 0 and _on != held
	if _touch.enabled:
		_touch.position = at()
	if not _inside or is_solved():
		return
	if _on >= 0:
		for k in MARKS.size():
			if not lit[k] and BOARDS[_on][0] == MARKS[k][0] and absf(at().x - cell(0, MARKS[k][1]).x) < 34.0:
				lit[k] = true
				Sound.play(&"pickup", world.wanderer.global_position, 0.05)
	elif world.wanderer.is_on_floor():
		if absf(at().y) < 6.0 and true in lit:
			lit = [false, false, false]
			Sound.play(&"shuffle", world.wanderer.global_position, 0.05, -4.0)
		elif not false in lit and at().distance_to(cell(TOP[0], TOP[1])) < 60.0:
			solve()

func _paint() -> void:
	for i in BOARDS.size():            # the rails, and the trace of where each stood
		var b: Array = BOARDS[i]
		var y := Vector2(0, SIZE.y + 3)
		draw_line(cell(b[0], b[1]) + y, cell(b[0], b[2]) + y, Color(TRACE, 0.3), 2.0)
		draw_rect(Rect2(cell(b[0], b[2]) - Vector2(SIZE.x * 0.5, 0), SIZE), Color(TRACE, 0.35), false, 1.5)
		var o := _bodies[i].position
		if i == held:
			SoftGlow.paint(self, o + Vector2(0, 6), 70.0, Color(DUSK, 0.35))
		Textures.rect(self, Rect2(o - Vector2(SIZE.x * 0.5, 0), SIZE), WOOD.lightened(0.12), 0.4)
		draw_line(o - Vector2(SIZE.x * 0.5, 0), o + Vector2(SIZE.x * 0.5, 0), DUSK if i == held or i == _on else WOOD.lightened(0.35), 2.0)
		for e: float in [-28.0, 28.0]:
			draw_circle(o + Vector2(e, SIZE.y + 2), 4.0, Color(0.2, 0.17, 0.16))
	for k in MARKS.size():
		var c := cell(MARKS[k][0], MARKS[k][1]) + Vector2(0, -56)
		SoftGlow.paint(self, c, 46.0, Color(GOLD, 0.45 if lit[k] else 0.08))
		draw_arc(c, 13.0, 0, TAU, 20, GOLD if lit[k] else TRACE.darkened(0.3), 3.0)
		if lit[k]:
			draw_circle(c, 6.0, GOLD)
	var t := cell(TOP[0], TOP[1])
	Textures.rect(self, Rect2(t - Vector2(SIZE.x * 0.5, 0), SIZE), Color(0.4, 0.36, 0.36), 0.4)
	sheet(t + Vector2(0, -80))
