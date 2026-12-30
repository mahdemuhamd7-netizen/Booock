class_name SeveredTale
extends Node2D
## The Severed Tale (الحكاية المقطوعة): a book cut down the middle, its ending gone to bare paper. It is not
## killed but sewn. It strikes; then the cut gapes and loose threads light one after another, and slashing
## them in that order ties them again. The first time it only strikes; then yesterday comes back, and every
## blow is dealt a second time, unannounced; at the last the whiteness takes a third of the floor as well.
## Everything here is measured from the floor at the arena's left wall.

signal calmed

enum { WAIT, STRIKE, OPEN, CALM }
enum { LASH, RAIN, SLAM, WAVE }

const WIDE := 1400.0
const HOME := 950.0
const COLUMN := 140.0
const TIED := [3, 7, 13]                        # threads tied by the end of each part
const ENDS := [1, 2, 3]                         # loose ends shown at a time
const TIMES := {LASH: [2, 3, 3], RAIN: [1, 2, 2], SLAM: [1, 2, 2]}
const WARN := {LASH: 0.6, RAIN: 1.0, SLAM: 1.1, WAVE: 0.3}     # shown this long before it can touch him
const TAUT := [0.8, 0.7, 0.6]                   # a thread draws tight more slowly at first, while he is learning it
const PULLS := [&"thread_low", &"thread_high"]
const LAST := {LASH: 0.1, RAIN: 0.95, SLAM: 0.18, WAVE: 4.0}
const EVERY := {LASH: 0.8, RAIN: 1.25, SLAM: 1.6}
const LATER := {LASH: 0.9, RAIN: 1.2, SLAM: 0.6}               # the breath before yesterday comes back
const AIMED := -0.35                            # a falling book no longer follows him from here on
const AIMS := [-0.5, -0.42, AIMED]              # and settles sooner at first
const ROOM := 150.0                             # it never comes down nearer than this to the blank floor, or he is pinned
const LEAST := 1.2                              # this long before the cut shuts, its ends begin to gutter
const LIFT := 330.0
const LOW := 21.0                               # the two heights a thread is lashed at
const HIGH := 100.0
const HEIGHTS := [38.0, 110.0, 178.0]           # where the loose ends hang: from the ground, a leap, a leap and a slash up
const LIGHT := 0.45                             # between one end lighting and the next
const RED := Color(0.8, 0.22, 0.16)
const COMING := Color(1.0, 0.45, 0.36)          # everything still on its way to him
const EMBER := Color(1.0, 0.62, 0.24)
const PAST := Color(0.8, 0.88, 1.0, 0.45)       # what comes back from yesterday
const ART := "res://worlds/books/severed_tale/art/%s.png"

var w: Wanderer
var health: Health
var state := WAIT
var part := 0
var tied := 0
var x := HOME
var blows: Array[Dictionary] = []               ## {kind, t (0 when it lands), at, past, of}
var ends: Array = []                            ## the loose ends still to be tied, in their order
var white := Vector2.ZERO                       ## the stretch of floor gone blank, from x to y
var white_t := 0.0                              # below 0 it is only coming
var rng := RandomNumberGenerator.new()
var _left := 0                                  # blows of this round still to come
var _bag: Array = []
var _clock := 0.0
var _shown := 0                                 # how many of the ends have lit
var _t := 0.0
var _x_was := HOME
var _fold := 1.0
var _gape := 0.7
var _change := 1.0                              # one picture giving way to the next
var _lift := 0.0                                # it draws itself up before its pages fall
var _jolt := 0.0                                # a thread pulled home shakes it
var _echo := 0.0                                # yesterday is on its way back
var _strike := StrikeSpot.new()
var _front := Node2D.new()

func _init(who: Wanderer, h: Health) -> void:
	w = who
	health = h
	rng.randomize()

func _ready() -> void:
	add_child(_strike)
	_front.z_index = 3
	_front.draw.connect(_draw_front)
	add_child(_front)
	health.spent.connect(again)

func him() -> Vector2:
	return w.global_position - global_position

func _fx() -> Fx:
	return get_tree().get_first_node_in_group("fx") as Fx

## He could take no more: this part from its beginning, with everything the parts before it tied kept.
func again() -> void:
	blows.clear()
	ends.clear()
	white = Vector2.ZERO
	state = WAIT
	x = HOME
	tied = TIED[part - 1] if part > 0 else 0
	health.heal(Health.MOST)
	w.global_position = global_position + Vector2(150, -2)
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	_x_was = x
	if state == OPEN and _shown == ends.size():
		_sew()                                      # even while he holds time still
	if not AbilityManager.time_runs() or w.frozen:
		return
	match state:
		WAIT:
			if him().x > 420.0:
				_round()
		STRIKE:
			_run_blows(delta)
			if state == STRIKE and blows.is_empty():
				_clock -= delta
				if _clock <= 0.0:
					if _left > 0:
						_left -= 1
						strike(_bag.pop_back())
					else:
						_open()
		OPEN:
			_clock -= delta
			if _shown < ends.size():
				if _clock <= 0.0:
					Sound.play([&"bell_a", &"bell_c", &"bell_e"][ends[_shown]], _end(ends[_shown]), 0.0)
					if _fx():
						_fx().ring(_end(ends[_shown]), 44.0, EMBER)
					_shown += 1
					# time to come to it, and a little for each end
					_clock = LIGHT if _shown < ends.size() else 2.0 + 1.2 * ends.size() + absf(him().x - x) / Wanderer.RUN_SPEED
			elif _clock <= 0.0:
				_round()

# --- its blows ---------------------------------------------------------------------------------------------

func _round() -> void:
	state = STRIKE
	ends.clear()
	_clock = 0.7
	_left = [2, 2, 3][part]
	_bag = [LASH, RAIN, SLAM]
	for k in 3:                                     # a shuffle by its own dice, so a fight can be replayed
		_bag.append(_bag.pop_at(rng.randi_range(0, 2 - k)))
	if part == 2:
		var thirds := [0, 1, 2].filter(func(k): return him().x < k * WIDE / 3 - 90.0 or him().x > (k + 1) * WIDE / 3 + 90.0)
		var k: int = thirds[rng.randi_range(0, thirds.size() - 1)]
		white = Vector2(k, k + 1) * WIDE / 3
		white_t = -1.4
		_clock = 1.6
		Sound.play(&"pages_burst", global_position + Vector2(white.x + 200, 0))

func strike(kind: int) -> void:
	var n: int = TIMES[kind][part]
	var first: Array[Dictionary] = []
	var from := him().x
	var column := clampi(int(from / COLUMN), 0, 9)
	for k in n:
		var b := {"kind": kind, "t": -_warn(kind) - k * EVERY[kind], "at": 0.0, "past": false, "of": {}, "warn": _warn(kind), "aim": AIMS[part]}
		match kind:
			LASH:
				b.at = LOW if rng.randf() < 0.6 else HIGH
			RAIN:
				column = _shelter(column, from)
				b.at = float(column)
		first.append(b)
	blows.append_array(first)
	if part > 0:
		for b in first:
			var back := b.duplicate()
			back.t -= n * EVERY[kind] + LATER[kind]
			back.past = true
			back.of = b
			back.first = b == first[0]
			blows.append(back)

func _warn(kind: int) -> float:
	return TAUT[part] if kind == LASH else WARN[kind]

## the column the next rain spares: near the last one, all of it dry, and on the side of the blank floor he stands on
func _shelter(from: int, stands: float) -> int:
	var reach := 1 if part == 0 else 2
	var dry := range(10).filter(func(c): return c != from and _dry(c, stands))
	var good := dry.filter(func(c): return absi(c - from) <= reach)
	if good.is_empty():
		dry.sort_custom(func(a, b): return absi(a - from) < absi(b - from))
		return dry[0]
	return good[rng.randi_range(0, good.size() - 1)]

func _left_of_white(stands: float) -> bool:
	return white.y > WIDE - 1.0 or (white.x > 1.0 and stands < (white.x + white.y) * 0.5)

func _dry(c: int, stands: float) -> bool:
	if white == Vector2.ZERO:
		return true
	return (c + 1) * COLUMN <= white.x + 1.0 if _left_of_white(stands) else c * COLUMN >= white.y - 1.0

## where a falling book may come down on one who stands there: always with floor enough beside it to get away on
func _aim(stands: float) -> float:
	var lo := 160.0
	var hi := WIDE - 160.0
	if white != Vector2.ZERO:
		if _left_of_white(stands):
			hi = minf(hi, white.x - ROOM)
		else:
			lo = maxf(lo, white.y + ROOM)
	return clampf(stands, lo, hi)

func _run_blows(delta: float) -> void:
	if white != Vector2.ZERO:
		white_t += delta
		if white_t > 0.0 and him().y > -12.0 and him().x > white.x and him().x < white.y:
			health.hurt(white.x if him().x > (white.x + white.y) * 0.5 else white.y)
	var body := Rect2(him() + Vector2(-9, -44), Vector2(18, 44))
	for b: Dictionary in blows.duplicate():
		var was: float = b.t
		b.t += delta
		var warn: float = b.get("warn", WARN[b.kind])
		if not b.past and was < -warn + 0.001 and b.t >= -warn + 0.001 and b.kind != WAVE:       # each has its own sound as it gathers
			Sound.play(PULLS[int(b.at == HIGH)] if b.kind == LASH else (&"pages_gather" if b.kind == RAIN else &"book_rise"), global_position + Vector2(x, -120), 0.0)
		if b.get("first", false) and was < -LATER[b.kind] and b.t >= -LATER[b.kind]:       # that it comes back is told; what comes back is not
			Sound.play(&"yesterday", global_position + Vector2(x, -120), 0.0)
		if b.kind == SLAM:
			if b.past:
				b.at = b.of.at
			elif b.t < b.get("aim", AIMED) and b.t > -WARN[SLAM]:
				b.at = move_toward(x, _aim(him().x), 900.0 * delta)
				x = b.at
			if was < LAST[SLAM] and b.t >= LAST[SLAM]:
				_land(b)
		if was < 0.0 and b.t >= 0.0:
			Sound.play({LASH: &"slash", RAIN: &"flutter", SLAM: &"dash", WAVE: &"skid"}[b.kind], global_position + Vector2(x, -60))
		if b.t >= 0.0 and b.t < LAST[b.kind]:
			for r in reaches(b):
				if r.intersects(body) and health.hurt(r.get_center().x):
					break
			if state != STRIKE:                     # that was the last he could take
				return
		if b.t >= LAST[b.kind] or (b.kind == WAVE and not Rect2(-160, -30, WIDE + 320, 30).intersects(reaches(b)[0])):
			blows.erase(b)

func _land(b: Dictionary) -> void:
	for dir in [-1.0, 1.0]:
		blows.append({"kind": WAVE, "t": -WARN[WAVE], "at": b.at, "way": dir, "past": b.past, "of": {}})
	Sound.play(&"floor_break", global_position + Vector2(b.at, 0), 0.05, -8.0 if b.past else 0.0)
	if _fx():
		_fx().shake(4.0 if b.past else 10.0)
		_fx().scatter(global_position + Vector2(b.at, 0), 40.0, 10)

## where a blow touches him, at its time `t`
func reaches(b: Dictionary, t: float = b.t) -> Array[Rect2]:
	match b.kind:
		LASH:
			return [Rect2(0, -b.at - 12.0, WIDE, 24)]
		RAIN:
			var y := -560.0 + 560.0 * t / LAST[RAIN]
			return [Rect2(0, y - 40, b.at * COLUMN, 40), Rect2((b.at + 1.0) * COLUMN, y - 40, WIDE - (b.at + 1.0) * COLUMN, 40)]
		SLAM:
			return [Rect2(b.at - 55.0, -LIFT * (1.0 - t / LAST[SLAM]) - 200.0, 110, 200)]
		_:
			return [Rect2(b.at + b.way * (60.0 + 430.0 * t) - 14.0, -26, 28, 26)]

# --- the sewing --------------------------------------------------------------------------------------------

func _open() -> void:
	state = OPEN
	white = Vector2.ZERO
	ends = [0, 1, 2]
	for k in 3:
		ends.append(ends.pop_at(rng.randi_range(0, 2 - k)))
	ends.resize(mini(ENDS[part], TIED[part] - tied))
	_shown = 0
	_clock = 0.7
	Sound.play(&"seal_crack", global_position + Vector2(x, -120))

func _end(k: int) -> Vector2:
	return global_position + Vector2(x - 6.0, -HEIGHTS[k])

func _sew() -> void:
	var hit := _strike.struck(w, ends.map(_end), 14.0)
	if hit < 0:
		return
	var at := _end(ends[hit])
	if hit > 0:                                     # not the one that lit first: it shuts, and nothing is tied
		Sound.play(&"seal_break", at)
		w.velocity.x = 520.0 * (1.0 if him().x >= x else -1.0)
		if _fx():
			_fx().shake(6.0)
			_fx().ring(at, 60.0, RED)
		_round()
		return
	ends.pop_front()
	_shown -= 1
	tied += 1
	_jolt = 1.0
	Sound.play(&"stitch", at)
	if _fx():
		_fx().shake(3.5)
		_fx().ring(at, 74.0, EMBER)
		_fx().sparks(at, Vector2.ZERO, 14, EMBER)
		_fx().letters(at, 5, EMBER)
	if tied == TIED[part]:
		_next_part()
	elif ends.is_empty():
		_round()

func _next_part() -> void:
	ends.clear()
	_change = 0.0
	part += 1
	Sound.heat(float(part) / (TIED.size() - 1) if part < TIED.size() else 0.0)
	Sound.play(&"reveal" if part < TIED.size() else &"mended", global_position + Vector2(x, -120), 0.0)
	if _fx():
		_fx().shake(7.0)
		for k in 2 if part < TIED.size() else 3:
			_fx().ring(global_position + Vector2(x, -130), 200.0 + k * 130.0, EMBER, false, 0.7 + k * 0.3)
		_fx().letters(global_position + Vector2(x, -140), 26, EMBER, 120.0)
	if part == TIED.size():
		state = CALM
		calmed.emit()
		return
	health.heal(2)
	_round()
	_clock += 1.2

# --- how it looks ------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if AbilityManager.time_runs():
		_t += delta
		_change = minf(_change + delta, 1.0)
		var gape: float = {OPEN: 1.0, CALM: 0.0}.get(state, 0.55)
		_gape = lerpf(_gape, gape, minf(1.0, delta * 6.0))
		var fold := 0.34 if _height(0.0) > 4.0 else 1.0
		var lift := 0.0
		var echo := 0.0
		for b in blows:
			if b.past and b.kind != WAVE and b.t > -LATER[b.kind]:
				echo = 1.0
			elif not b.past and b.kind == LASH and b.t > -b.get("warn", WARN[LASH]):
				fold = 0.72 if b.t < 0.0 else 1.18           # drawn in, then flung wide
			elif not b.past and b.kind == RAIN and b.t > -WARN[RAIN] and b.t < 0.0:
				lift = 46.0
		_fold = lerpf(_fold, fold, minf(1.0, delta * 13.0))
		_lift = lerpf(_lift, lift, minf(1.0, delta * (6.0 if lift > 0.0 else 16.0)))
		_echo = lerpf(_echo, echo, minf(1.0, delta * 6.0))
		_jolt = maxf(0.0, _jolt - delta * 3.0)
	queue_redraw()
	_front.queue_redraw()

## how far drawing runs ahead of the last tick, so blows move as smoothly as the screen can show
func _ahead() -> float:
	if not AbilityManager.time_runs() or w.frozen:
		return 0.0
	return (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second

func _rise(t: float) -> float:
	if t >= 0.0:
		return LIFT * maxf(0.0, 1.0 - t / LAST[SLAM])
	return LIFT * smoothstep(-WARN[SLAM], -WARN[SLAM] + 0.5, t)

func _height(ahead: float) -> float:
	for b in blows:
		if b.kind == SLAM and not b.past and b.t > -WARN[SLAM]:
			return _rise(b.t + ahead)
	return 0.0

## The book, each half swung on its spine: `fold` 1 lies open and near 0 is shut.
func _halves(t: Texture2D, fold: float, tint: Color) -> void:
	var cols := PackedColorArray([tint, tint, tint, tint])
	for side: float in [-1.0, 1.0]:
		var out: float = side * 151.0 * fold * (1.0 + 0.012 * sin(_t * 1.7 + side))
		var up := -26.0 * (1.0 - fold)
		draw_polygon(PackedVector2Array([Vector2(0, -272), Vector2(out, -272 + up), Vector2(out, 6 + up), Vector2(0, 6)]), cols,
			PackedVector2Array([Vector2(0.5, 0), Vector2(0.5 + side * 0.5, 0), Vector2(0.5 + side * 0.5, 1), Vector2(0.5, 1)]), t)

func _draw() -> void:
	var a := _ahead()
	var at := Vector2(lerpf(_x_was, x, Engine.get_physics_interpolation_fraction()), -_height(a))
	Textures.foot_shadow(self, Vector2(at.x, 0), 130.0 * _fold * (1.0 - at.y / -LIFT * 0.5))
	for b in blows:                                     # yesterday's book, falling where it fell
		if b.kind == SLAM and b.past and b.t > -0.7:
			draw_set_transform(Vector2(b.at, -_rise(b.t + a) if b.t > 0.0 else -LIFT))
			_halves(Painted.of(ART, "tale_%d" % part), 0.34, Color(PAST, PAST.a * smoothstep(-0.7, -0.3, b.t)))
	draw_set_transform(Vector2.ZERO)
	var leaf := Painted.of(ART, "leaf")
	for k in 7:                                         # what it stands on: its own torn leaves, going round
		var v := _t * 0.7 + k * TAU / 7.0
		draw_set_transform(at + Vector2(cos(v) * 150.0 * maxf(_fold, 0.6), -12.0 + sin(v) * 9.0 + sin(_t * 1.3 + k) * 4.0), sin(_t * 0.9 + k * 2.0) * 0.5)
		Painted.mid(self, leaf, Vector2.ZERO, 34.0, Color(0.8, 0.76, 0.74))
	var shiver := sin(_t * 47.0) * ((0.012 if state == OPEN else 0.0) + 0.05 * _jolt + 0.0004 * _lift)
	if _echo > 0.02:                                    # it doubles, as what it did begins again
		for side: float in [-1.0, 1.0]:
			draw_set_transform(at + Vector2(side * 26.0 * _echo, -10.0 - _lift))
			_halves(Painted.of(ART, "tale_%d" % part), _fold, Color(PAST, 0.3 * _echo))
	draw_set_transform(at + Vector2(0, -10.0 - _lift + sin(_t * 1.4) * 4.0), sin(_t * 0.8) * 0.018 + shiver)
	var now := Painted.of(ART, "tale_%d" % part)
	_halves(now, _fold, Color.WHITE)
	if _change < 1.0 and part > 0:
		_halves(Painted.of(ART, "tale_%d" % (part - 1)), _fold, Color(1, 1, 1, 1.0 - _change))
	if _gape > 0.02:
		_halves(Painted.of(ART, "cut"), _fold * _gape, Color.WHITE)
		_eyes(at)
	# the threads already tied lie across the cut
	for k in tied:
		var y := -232.0 + (k * 5 % 13) * 17.0
		_thread(Vector2(-17.0 * _fold, y), Vector2(17.0 * _fold, y + 4.0), 5.0 * _gape, RED.darkened(0.25 * _gape), 3.0)
	draw_set_transform(Vector2.ZERO)

func _eyes(at: Vector2) -> void:
	var shut := 0.12 if fmod(_t, 3.7) < 0.13 else 1.0
	var to := (him() - at - Vector2(0, -132)).normalized() * 3.5
	for ex: float in [-56.0, -31.0]:
		var c := Vector2(ex * _fold * _gape, -132) + to
		SoftGlow.paint(self, c, 24.0 * _gape, Color(EMBER, 0.5))
		var ring := PackedVector2Array()
		for k in 16:
			ring.append(c + Vector2(cos(k * TAU / 16.0) * 5.5 * minf(_fold, _gape), sin(k * TAU / 16.0) * 7.5 * shut))
		draw_colored_polygon(ring, EMBER.lightened(0.35))

func _thread(from: Vector2, to: Vector2, sag: float, col: Color, wide: float, on: CanvasItem = self) -> void:
	var line := PackedVector2Array()
	for k in 13:
		line.append(from.lerp(to, k / 12.0) + Vector2(0, sin(k / 12.0 * PI) * sag))
	on.draw_polyline(line, Color(Painted.LINE, col.a), wide + 2.4, true)
	on.draw_polyline(line, col, wide, true)

func _draw_front() -> void:
	var a := _ahead()
	if state == OPEN:
		for k in ends.size():
			var tip := _end(ends[k]) - global_position
			var lit := k < _shown
			if lit and _shown == ends.size() and _clock < LEAST:           # it is about to shut
				lit = fmod(_clock, 0.24) > 0.09
			var root := tip + Vector2(22, -30)
			tip.x += sin(_t * 5.0 + k * 2.0) * 3.0
			_thread(root, tip, 6.0, RED, 4.0, _front)
			SoftGlow.paint(_front, tip, 58.0 if lit else 20.0, Color(EMBER, 0.8 if lit else 0.2))
			_front.draw_circle(tip, 11.0, Painted.LINE)
			_front.draw_circle(tip, 8.5, EMBER.lightened(0.45) if lit else RED.darkened(0.35))
	if white != Vector2.ZERO:
		_draw_white()
	for b in blows:
		var t: float = b.t + a
		if t < -b.get("warn", WARN[b.kind]) or (b.past and t < 0.0 and b.kind != WAVE):    # yesterday gives no warning
			continue
		match b.kind:
			LASH:
				_draw_lash(b, t)
			RAIN:
				_draw_rain(b, t)
			SLAM:
				if t < b.get("aim", AIMED):              # it looks for him: a faint mark goes with it
					_front.draw_rect(Rect2(b.at - 55.0, -3, 110, 6), Color(COMING, 0.35))
				elif t < 0.0:                            # the mark on the floor, once it has chosen
					_front.draw_rect(Rect2(b.at - 55.0, -LIFT, 110, LIFT), Color(COMING, 0.14))
					_front.draw_rect(Rect2(b.at - 55.0, -3, 110, 8), COMING)
			WAVE:
				var r: Rect2 = reaches(b, t)[0]
				for k in 3:
					var up := clampf(1.0 + t / WARN[WAVE], 0.0, 1.0)         # torn up beside the book before it runs
					var from := Vector2(b.at + b.way * (60.0 - k * 14.0), -14.0 * up + 6.0) if t < 0.0 else Vector2(r.get_center().x - b.way * k * 20.0, -14.0 + k * 3.0)
					_front.draw_set_transform(from, t * 16.0 * b.way + k)
					Painted.mid(_front, Painted.of(ART, "leaf"), Vector2.ZERO, (34.0 - k * 7.0) * up, PAST if b.past else Color.WHITE)
				_front.draw_set_transform(Vector2.ZERO)

func _draw_lash(b: Dictionary, t: float) -> void:
	var col := PAST if b.past else RED
	if t < 0.0:
		var u: float = 1.0 + t / b.get("warn", WARN[LASH])                   # it draws tight along its height before it is let go
		_front.draw_rect(Rect2(0, -b.at - 12.0, WIDE, 24), Color(COMING, 0.12 + 0.14 * u))
		for side: float in [0.0, WIDE]:
			_front.draw_line(Vector2(x, -b.at), Vector2(lerpf(x, side, u), -b.at + sin(_t * 60.0) * 2.0), COMING, 3.0, true)
		return
	var line := PackedVector2Array()
	for k in 57:
		line.append(Vector2(k * 25.0, -b.at + sin(k * 1.3 + t * 90.0) * 9.0))
	_front.draw_polyline(line, Color(Painted.LINE, col.a), 10.0, true)
	_front.draw_polyline(line, col, 6.0, true)
	_front.draw_polyline(line, Color(1, 0.86, 0.7, col.a), 2.0, true)

func _draw_rain(b: Dictionary, t: float) -> void:
	if t < 0.0:                                         # each strip it will fall on, dimmed; the one it spares is left clear
		for c in 10:
			if c != int(b.at):
				_front.draw_rect(Rect2(c * COLUMN + 3, -3, COLUMN - 6, 8), Color(COMING, 0.25 + 0.6 * (1.0 + t)))
		_front.draw_rect(Rect2(b.at * COLUMN, -560, COLUMN, 560), Color(EMBER, 0.24 * (1.0 + t)))
		return
	var tint := PAST if b.past else Color.WHITE
	var y: float = reaches(b, t)[0].get_center().y
	for k in 30:
		if k / 3 != int(b.at):
			var p := Vector2((k + 0.5) * COLUMN / 3.0, y - (k * 7 % 5) * 5.0)
			_front.draw_set_transform(p, sin(t * 7.0 + k * 1.7) * 0.6)
			Painted.mid(_front, Painted.of(ART, "leaf"), Vector2.ZERO, 44.0, tint)
	_front.draw_set_transform(Vector2.ZERO)

## the floor gone to bare paper: torn along its top, licking upward
func _draw_white() -> void:
	var up := clampf(1.0 + white_t / 1.4, 0.0, 1.0)
	if white_t < 0.0:
		_front.draw_rect(Rect2(white.x, -4, white.y - white.x, 6), Color(1, 1, 1, 0.3 + 0.5 * up * absf(sin(_t * 9.0))))
		return
	var top := PackedVector2Array()
	var n := 40
	for k in n + 1:
		var tall := 0.0 if k in [0, n] else 8.0 + 9.0 * absf(sin(k * 2.1 + _t * 1.7)) + (k * 7 % 5) * 2.0
		top.append(Vector2(lerpf(white.x, white.y, float(k) / n), -tall * minf(white_t * 4.0, 1.0)))
	var all := top.duplicate()
	for k in 11:                                    # torn down its sides too
		all.append(Vector2(white.y - absf(sin(k * 2.7)) * 22.0, 6.0 + k * 30.0))
	for k in 11:
		all.append(Vector2(white.x + absf(sin(k * 3.1 + 1.0)) * 22.0, 306.0 - k * 30.0))
	_front.draw_colored_polygon(all, Color(0.93, 0.91, 0.87))
	for k in 46:                                    # the grain of the paper, and the last marks of what was written
		var p := Vector2(lerpf(white.x + 34.0, white.y - 60.0, fposmod(k * 0.618, 1.0)), 16.0 + k * 53 % 230)
		_front.draw_line(p, p + Vector2(8.0 + k * 5 % 22, 0), Color(0.6, 0.56, 0.52, 0.35), 2.0)
	all.append(all[0])
	_front.draw_polyline(all, Painted.LINE, 3.0, true)
