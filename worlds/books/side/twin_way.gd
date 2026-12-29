extends SideRoom
## Book 6's secret room: his reflection stands where he does not. Under the glass it goes left as he goes right,
## and stops where something stops it, or him. Each opens the other's gates by standing on their plates, and both
## must stand on their stones at once: eight turns back at the fewest (tools/find_twin_way.cpp).

const HALF := 35.0               ## the finder's places are half a cell apart
const FROM := 260.0
const ENDS := 28
const GATES := [[23, 26, 19], [20, 16, 6]]           ## his, and its
const PLATES := [[3, 5, 14], [14, 10, 8]]            ## his open its gates, its open his
const STONES := [10, 12]
const START := [0, 0]
const ANSWER := [18, 11, 13, 3, 4, 0, 8, 7, 10]      ## where he turns back, and at last stands
const TINT := [Color(0.95, 0.42, 0.52), Color(0.55, 0.78, 0.95), Color(0.95, 0.8, 0.45)]
const LOW := 88.0                ## how far under his floor its own is

var here := -1                   ## the place he stands on, along the way; -1 when he is not in the room
var other := 0                   ## and the one the reflection stands on
var _shown := 0.0                # the reflection as drawn, on its way there
var _bars: Array[CollisionShape2D] = []
var _open := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
var _sprite := AnimatedSprite2D.new()

func _build() -> void:
	gaze = -110.0                                    # the floor stands higher, so what is under it clears the buttons
	guide("twin", 130.0)
	spot(Vector2(FROM - 50.0, 0), "أرجع الانعكاس", func(): again(), 26.0)
	var b := StaticBody2D.new()
	add_child(b)
	for g: int in GATES[0]:
		_bars.append(box(b, Rect2(x_of(g) - 21.0, -640, 42, 640)))
	_bars.append(box(b, Rect2(x_of(ENDS) + 21.0, -640, 42, 640)))
	other = STONES[1] if is_solved() else START[1]
	_shown = other
	_sprite.sprite_frames = load("res://characters/wanderer/wanderer_frames.tres")
	_sprite.scale = Vector2(1, -1) / 3.0
	_sprite.offset = Vector2(0, -90)
	_sprite.self_modulate = Color(0.95, 0.5, 0.6, 0.85)
	add_child(_sprite)
	_sprite.play(&"idle")

func x_of(place: float) -> float:
	return FROM + HALF * 0.5 + place * HALF

func his() -> float:
	return (at().x - x_of(0)) / HALF

func again() -> void:
	if not is_solved():
		other = START[1]
		Sound.play(&"lever", global_position + Vector2(FROM - 50.0, -40))

## does whoever stands at `place` hold the plate, one of `who`'s, that opens gate k of the other
func held(who: int, k: int) -> bool:
	return is_solved() or absi((here if who == 0 else other) - PLATES[who][k]) <= 1

func _tick(delta: float) -> void:
	if not _inside:
		here = -1
		return
	var now := clampi(roundi(his()), 0, ENDS)        # before the way begins, he is only at its beginning
	while here >= 0 and here != now and not is_solved():
		_step(signi(now - here))
	here = now
	var moved := absf(_shown - other) > 0.01
	_shown = move_toward(_shown, other, delta * 9.0)
	for k in 3:
		# a gate does not come down on whoever stands in it
		var mine: bool = held(1, k) or here == GATES[0][k]
		_bars[k].set_deferred("disabled", mine)
		var its: bool = held(0, k) or other == GATES[1][k]
		for q: Array in [[0, mine], [1, its]]:
			if q[1] and _open[q[0]][k] == 0.0:
				Sound.play(&"gate", global_position + Vector2(x_of(GATES[q[0]][k]), -60), 0.1, -10.0)
			_open[q[0]][k] = move_toward(_open[q[0]][k], 1.0 if q[1] else 0.0, delta * 6.0)
	_bars[3].set_deferred("disabled", is_solved())
	if not is_solved() and world.wanderer.is_on_floor() and here == STONES[0] and other == STONES[1]:
		solve()
	_sprite.position = Vector2(x_of(_shown), LOW)
	_sprite.flip_h = world.wanderer.facing > 0
	var a := &"run" if moved else &"idle"
	if _sprite.animation != a:
		_sprite.play(a)

## he takes a step, and the reflection takes it the other way unless something bars it: the finder's own rule
func _step(d: int) -> void:
	var to := other - d
	var barred := to < 0 or to > ENDS or range(3).any(func(k): return GATES[1][k] == to and not held(0, k))
	here += d
	if not barred:
		other = to

func _paint() -> void:
	var left := x_of(0) - HALF
	var wide := (ENDS + 2) * HALF
	draw_rect(Rect2(left, 3, wide, 260), Color(0.03, 0.022, 0.04))
	draw_polygon(PackedVector2Array([Vector2(left, 3), Vector2(left + wide, 3), Vector2(left + wide, 200), Vector2(left, 200)]), PackedColorArray([Color(0.35, 0.1, 0.18, 0.55), Color(0.35, 0.1, 0.18, 0.55), Color(0.35, 0.1, 0.18, 0), Color(0.35, 0.1, 0.18, 0)]))
	Painted.slab(self, Rect2(left, 0, wide, LOW), Color(0.17, 0.15, 0.21))
	for k in int(wide / 70.0):
		draw_line(Vector2(left + k * 70.0 + 40, 4), Vector2(left + k * 70.0 + 14, LOW), Color(BlackMirrors.SILVER, 0.2), 6.0)
	Painted.edge(self, Vector2(left, 0), wide)
	draw_rect(Rect2(left, LOW - 3, wide, 3), Color(1.0, 0.66, 0.74))
	for who in 2:
		var y := 0.0 if who == 0 else LOW
		var up := -1.0 if who == 0 else 1.0
		for k in 3:
			var on := held(who, k)
			var x := x_of(PLATES[who][k])
			draw_rect(Rect2(x - 26, minf(y, y + up * (3.0 if on else 7.0)), 52, 3.0 if on else 7.0), TINT[k] if on else TINT[k].darkened(0.35))
			_mark(Vector2(x, y - up * 24.0), k, TINT[k] if on else Color(TINT[k], 0.7))
			var h: float = 130.0 * (1.0 - 0.92 * _open[who][k])
			x = x_of(GATES[who][k])
			for j in 3:
				draw_rect(Rect2(x - 15 + j * 12, y - 130.0 if who == 0 else y + 130.0 - h, 6, h), TINT[k].darkened(0.45))
				draw_rect(Rect2(x - 15 + j * 12, y - 130.0 if who == 0 else y + 130.0 - h, 1.5, h), TINT[k])
			_mark(Vector2(x, y + up * 146.0), k, TINT[k])
		var s := x_of(STONES[who])
		var there: bool = is_solved() or (here if who == 0 else other) == STONES[who]
		draw_rect(Rect2(s - 30, minf(y, y + up * 10.0), 60, 10), BlackMirrors.SILVER if there else BlackMirrors.SILVER.darkened(0.45))
		if there:
			SoftGlow.paint(self, Vector2(s, y + up * 20.0), 80.0, Color(BlackMirrors.SILVER, 0.5))
	Painted.slab(self, Rect2(FROM - 54, -46, 8, 46), Color(0.34, 0.33, 0.42))
	draw_arc(Vector2(FROM - 50, -56), 9.0, 0.6, TAU, 16, BlackMirrors.SILVER, 3.5, true)
	sheet(Vector2(length - 90.0, -110))

## one, two or three strokes, so the pairs are told apart without their colours
func _mark(c: Vector2, k: int, col: Color) -> void:
	for i in k + 1:
		draw_rect(Rect2(c + Vector2(-2.5 + (i - k * 0.5) * 8.0, -7), Vector2(5, 14)), col)
