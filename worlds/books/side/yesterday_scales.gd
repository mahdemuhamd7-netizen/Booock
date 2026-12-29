extends SideRoom
## Book 2, beside the room of cracks. Five things and one pair of scales. Every one of them was heavier
## yesterday, and only one can stand as it did then. All five must lie on the pans, and the beam level: of
## the 192 ways to lay them that is one, and its mirror. Nothing tells the weights but the beam itself.

const TODAY := [8, 6, 5, 3, 7]
const THEN := [13, 8, 8, 6, 9]
const X0 := 250.0
const STEP := 140.0
const PIVOT := Vector2(600, -370)
const ARM := 230.0
const DUSK := Yesterday.DUSK
const TRACE := Yesterday.TRACE
const CLAY := Color(0.62, 0.38, 0.26)
enum { OFF, LEFT, RIGHT }
var side := [OFF, OFF, OFF, OFF, OFF]
var back := -1                        # the one standing as it did yesterday
var _spots: Array[Interactable] = []
var _strike := StrikeSpot.new()
var _lean := 0.0
var _level := 0.0

func _build() -> void:
	gaze = 70.0
	guide("scales", 130.0)
	for i in 5:
		_spots.append(spot(Vector2(X0 + i * STEP, 0), "ضعه في اليسرى", func(): _move(i)))
	if is_solved():
		side = [LEFT, RIGHT, LEFT, RIGHT, RIGHT]
		back = 2

func _move(i: int) -> void:
	side[i] = (side[i] + 1) % 3
	Sound.play(&"tap", _spots[i].global_position, 0.05)

func weight(i: int) -> int:
	return THEN[i] if i == back else TODAY[i]

## how much heavier the right pan is
func lean() -> int:
	var d := 0
	for i in 5:
		d += weight(i) * [0, -1, 1][side[i]]
	return d

func level() -> bool:
	return lean() == 0 and not OFF in side

func _tick(delta: float) -> void:
	for i in 5:
		_spots[i].enabled = not is_solved()
		_spots[i].prompt = ["ضعه في اليسرى", "ضعه في اليمنى", "أنزله"][side[i]]
	_lean = lerpf(_lean, clampf(lean() * 0.028, -0.4, 0.4), 1.0 - exp(-delta * 3.0))
	if is_solved() or not _inside:
		return
	var k := _strike.struck(world.wanderer, range(5).map(func(i): return global_position + Vector2(X0 + i * STEP, -30)), 26.0)
	if k >= 0:
		back = -1 if back == k else k
		Sound.play(&"reveal", _spots[k].global_position, 0.06, -4.0)
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if fx:
			fx.motes(_spots[k].global_position + Vector2(0, -50), 12, DUSK, 30.0)
	_level = _level + delta if level() else 0.0
	if _level > 1.0:
		solve()

## a thing standing at p: the jug fuller, the candle longer, the sack rounder, the basket heaped, the pile higher
func _thing(i: int, p: Vector2, a := 1.0) -> void:
	var old := i == back
	if old:
		SoftGlow.paint(self, p + Vector2(0, -20), 44.0, Color(DUSK, 0.4 * a))
	match i:
		0:
			Painted.cut(self, PackedVector2Array([p + Vector2(-11, 0), p + Vector2(11, 0), p + Vector2(17, -20), p + Vector2(8, -36), p + Vector2(-8, -36), p + Vector2(-17, -20)]), Color(CLAY, a))
			draw_line(p + Vector2(-12, -8 if not old else -28), p + Vector2(12, -8 if not old else -28), Color(0.5, 0.72, 1.0, a), 3.0)
		1:
			var h := 40.0 if old else 18.0
			Painted.slab(self, Rect2(p + Vector2(-13, -5), Vector2(26, 5)), Color(0.66, 0.5, 0.28, a))
			Painted.slab(self, Rect2(p + Vector2(-6, -5 - h), Vector2(12, h)), Color(0.92, 0.86, 0.72, a))
			draw_line(p + Vector2(0, -5 - h), p + Vector2(0, -11 - h), Color(0.2, 0.15, 0.12, a), 2.0)
		2:
			var r := 20.0 if old else 13.0
			draw_circle(p + Vector2(0, -r), r, Color(0.7, 0.58, 0.4, a))
			draw_line(p + Vector2(-6, -r * 2.0), p + Vector2(6, -r * 2.0), Color(0.4, 0.28, 0.18, a), 4.0)
		3:
			Painted.cut(self, PackedVector2Array([p + Vector2(-13, 0), p + Vector2(13, 0), p + Vector2(19, -16), p + Vector2(-19, -16)]), Color(0.5, 0.36, 0.22, a))
			for k in 5 if old else 1:
				draw_circle(p + Vector2(-12 + k * 6, -20 - (k % 2) * 6), 6.0, Color(0.74, 0.3, 0.22, a))
		4:
			for k in 5 if old else 3:
				Painted.slab(self, Rect2(p + Vector2(-17 + (k % 2) * 4, -8 - k * 9), Vector2(30, 8)), Color([Color(0.5, 0.2, 0.18), Color(0.24, 0.32, 0.42), Color(0.4, 0.34, 0.18)][k % 3], a))

func _paint() -> void:
	# the pillar, the beam and its mark of level
	Painted.beam(self, Rect2(PIVOT.x - 8, PIVOT.y, 16, -PIVOT.y), WOOD.darkened(0.25))
	Painted.cut(self, PackedVector2Array([Vector2(PIVOT.x - 40, 0), Vector2(PIVOT.x + 40, 0), Vector2(PIVOT.x + 12, -22), Vector2(PIVOT.x - 12, -22)]), WOOD)
	draw_arc(PIVOT, 60.0, PI * 1.25, PI * 1.75, 16, Color(0.78, 0.6, 0.32), 3.0)
	draw_line(PIVOT + Vector2(0, -52), PIVOT + Vector2(0, -70), GOLD, 4.0)
	var v := Vector2.from_angle(_lean)
	draw_line(PIVOT, PIVOT + v.orthogonal() * 50.0, GOLD if absf(_lean) < 0.01 else Color(0.78, 0.6, 0.32), 3.0)
	draw_line(PIVOT - v * ARM, PIVOT + v * ARM, Color(0.78, 0.6, 0.32), 9.0)
	draw_circle(PIVOT, 10.0, Color(0.6, 0.45, 0.24))
	for s: float in [-1.0, 1.0]:
		var hook := PIVOT + v * ARM * s
		var pan := hook + Vector2(0, 130)
		for e: float in [-95.0, 95.0]:
			draw_line(hook, pan + Vector2(e, 0), Color(0.5, 0.42, 0.3), 2.0)
		Painted.slab(self, Rect2(pan + Vector2(-105, 0), Vector2(210, 8)), Color(0.78, 0.6, 0.32))
		var on := range(5).filter(func(i): return side[i] == (LEFT if s < 0.0 else RIGHT))
		for k in on.size():
			_thing(on[k], pan + Vector2((k - (on.size() - 1) * 0.5) * 42.0, 0))
	# the stands, each keeping the trace of its own thing
	for i in 5:
		var p := Vector2(X0 + i * STEP, 0)
		Painted.beam(self, Rect2(p + Vector2(-26, -14), Vector2(52, 14)), WOOD)
		draw_line(p + Vector2(-26, -14), p + Vector2(26, -14), DUSK if i == back else TRACE.darkened(0.3), 2.0)
		if _spots[i].highlighted:
			SoftGlow.paint(self, p + Vector2(0, -30), 50.0, Color(TRACE, 0.25))
		_thing(i, p + Vector2(0, -14), 1.0 if side[i] == OFF else 0.22)
