extends SideRoom
## Book 1's secret room. Five clocks on one shaft, their hands moving a quarter at a time. Only two can be
## struck; the others stand behind bars. A hand pushed past midnight strikes, and the stroke pushes the hands
## on either side a quarter on, which may strike in their turn. All five must stand at midnight together.
## From the start it takes eleven blows at the fewest, and only their number on each clock matters, not
## their order (tests/test_side_rooms.gd counts it).

const N := 5
const HIT := [0, 3]
const START := [1, 2, 2, 2, 2]         # 3 is midnight, 0 a quarter past it
const X0 := 330.0
const STEP := 165.0
const Y := -78.0
const R := 46.0
const BRASS := Color(0.92, 0.68, 0.36)
const IRON := Color(0.2, 0.19, 0.2)
var state: Array = START.duplicate()
var _shown: Array = START.duplicate()
var _strike := StrikeSpot.new()
var _wait := 0.0
var _rang := [0.0, 0.0, 0.0, 0.0, 0.0]
var _reset: Interactable

func _build() -> void:
	guide("five", 130.0)
	_reset = spot(Vector2(205, 0), "رجّع العقارب", func(): _again(), 30.0)
	if is_solved():
		state = [3, 3, 3, 3, 3]
		_shown = state.duplicate()

func place(i: int) -> Vector2:
	return Vector2(X0 + i * STEP, Y)

func _again() -> void:
	state = START.duplicate()
	Sound.play(&"lever", global_position + Vector2(205, -40))

## the first hand pushed past midnight that has not struck yet, or -1
static func due(s: Array) -> int:
	for i in N:
		if s[i] >= 4:
			return i
	return -1

## its stroke: past midnight, and both neighbours a quarter on
static func stroke(s: Array, i: int) -> void:
	s[i] -= 4
	for j in [i - 1, i + 1]:
		if j >= 0 and j < N:
			s[j] += 1

func _tick(delta: float) -> void:
	_reset.enabled = not is_solved()
	for i in N:
		_rang[i] = move_toward(_rang[i], 0.0, delta * 2.5)
		# the hand goes on round: what it shows only ever follows the turn it was given
		var want := float(state[i])
		if _shown[i] > want + 0.01:
			_shown[i] -= 4.0
		_shown[i] = move_toward(_shown[i], want, delta * 5.0)
	if is_solved() or not _inside:
		return
	var i := due(state)
	if i >= 0:
		if AbilityManager.time_runs():
			_wait += delta
			if _wait > 0.3:
				_wait = 0.0
				stroke(state, i)
				_rang[i] = 1.0
				Sound.play(["bell_a", "bell_b", "bell_c", "bell_d", "bell_e"][i], global_position + place(i), 0.0, -4.0)
		return
	var k := _strike.struck(world.wanderer, HIT.map(func(h): return global_position + place(h)), R * 0.7)
	if k >= 0:
		state[HIT[k]] += 1
		_wait = 0.0
		Sound.play(&"tap", global_position + place(HIT[k]), 0.05)
	if state.all(func(s): return s == 3):
		solve()

func _paint() -> void:
	draw_line(place(0), place(N - 1), IRON.lightened(0.1), 9.0)
	for i in N - 1:            # the hammers between them
		var m := (place(i) + place(i + 1)) * 0.5
		var kick: float = 7.0 * (_rang[i] - _rang[i + 1])
		draw_line(m + Vector2(0, -26), m + Vector2(kick, 6), BRASS.darkened(0.4), 3.0)
		draw_circle(m + Vector2(kick, 8), 7.0, BRASS.darkened(0.2))
	for i in N:
		var c := place(i)
		var ok: bool = state[i] == 3
		draw_line(c + Vector2(0, R), Vector2(c.x, 0), IRON, 7.0)
		SoftGlow.paint(self, c, 90.0, Color(BRASS, 0.08 + 0.4 * _rang[i] + (0.14 if ok else 0.0)))
		draw_circle(c, R, BRASS.darkened(0.5))
		draw_circle(c, R - 6.0, Color(0.09, 0.08, 0.1))
		draw_arc(c, R - 4.0, 0, TAU, 36, BRASS if i in HIT else BRASS.darkened(0.35), 3.0)
		for k in 4:
			var v := Vector2.from_angle(k * PI * 0.5 - PI * 0.5)
			draw_line(c + v * (24.0 if k == 0 else 31.0), c + v * 38.0, BRASS, 5.0 if k == 0 else 2.0)
		var h := Vector2.from_angle((_shown[i] + 1.0) * PI * 0.5 - PI * 0.5)
		draw_line(c - h * 7.0, c + h * 31.0, BRASS.lightened(0.4), 4.0)
		draw_circle(c, 5.0, BRASS)
		if not i in HIT:
			for k in 4:
				draw_line(c + Vector2(-27 + k * 18, -R - 4), c + Vector2(-27 + k * 18, R + 4), IRON.lightened(0.12), 3.0)
	# the chain that sets the hands back
	draw_line(Vector2(205, -640), Vector2(205, -62), IRON.lightened(0.15), 2.0)
	draw_arc(Vector2(205, -54), 9.0, 0, TAU, 16, BRASS if _reset.highlighted else BRASS.darkened(0.3), 4.0)
	sheet(Vector2(1170, -110))
