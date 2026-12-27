class_name BellTower
extends Node2D
## The tower plays a tune on its lamps and bells; the Wanderer strikes the bells below in the same order.
## The tune starts at three notes and grows to four. A wrong bell only makes the tower play it again.
## Lamps hang in the same order as the bells, so it can be solved by eye, without sound or colour.
## Then the tower falls silent: three bells carry the sign of one townsperson's movement (a drop for the
## one reaching to the water, an open hand for the one waving, a key for the one winding), and he strikes
## them in the order of the times those three showed in the square of the moment. The bells give no
## times: he has to remember, or go back and look. A wrong bell starts that round again.

signal solved

const KEY := "clock_bells"
const FIRST := 3
const LAST := 4
## bell -> the minute past eleven its clock face shows; struck in the order of the times
const MOMENT_BELLS := {3: 52, 0: 53, 4: 54}
## bell -> the movement of the townsperson whose moment it is (Townsperson.kind: reach, wave, wind)
const MOMENT_SIGNS := {3: 0, 0: 1, 4: 2}
const BELLS := [-280.0, -140.0, 0.0, 140.0, 280.0]
const NOTES := [&"bell_a", &"bell_b", &"bell_c", &"bell_d", &"bell_e"]
const COLOURS := [Color(0.95, 0.42, 0.35), Color(0.98, 0.76, 0.36), Color(0.5, 0.85, 0.5), Color(0.45, 0.72, 0.98), Color(0.8, 0.55, 0.95)]
const BEAT := 0.62

enum Turn { WAITING, REST, TOWER, HIS, MOMENTS, DONE }

var turn := Turn.WAITING
var tune: Array[int] = []
var at := 0                  # the next note, his or the tower's
var _clock := 0.0
var _lamp := [0.0, 0.0, 0.0, 0.0, 0.0]
var _swing := [0.0, 0.0, 0.0, 0.0, 0.0]
var _t := 0.0
var _hit := false            # this slash has rung its bell
var _areas: Array[Area2D] = []
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	for x in BELLS:
		var a := Area2D.new()
		a.collision_layer = 8
		a.collision_mask = 0
		var c := CollisionShape2D.new()
		var s := CircleShape2D.new()
		s.radius = 24.0
		c.shape = s
		a.position = Vector2(x, -36)
		a.add_child(c)
		add_child(a)
		_areas.append(a)
	var listen := Interactable.new()
	listen.prompt = "اسمع"
	listen.position = Vector2(-420, 0)
	listen.used.connect(func(_by): replay())
	add_child(listen)
	if ProgressManager.has(WorldManager.current_id(), "puzzles", KEY):
		turn = Turn.DONE
	else:
		for i in FIRST:
			_add_note()

func _add_note() -> void:
	var n := randi() % 5
	if not tune.is_empty() and n == tune[-1]:      # never the same bell twice running: it reads as one
		n = (n + 1 + randi() % 4) % 5
	tune.append(n)

## the bells in the order of the times on their faces
func moment_order() -> Array:
	var order := MOMENT_BELLS.keys()
	order.sort_custom(func(a, b): return MOMENT_BELLS[a] < MOMENT_BELLS[b])
	return order

func replay() -> void:
	if turn == Turn.HIS or turn == Turn.WAITING:
		_rest(0.4)

func _rest(secs: float) -> void:
	turn = Turn.REST
	_clock = secs

func ring(k: int, by_him: bool) -> void:
	_lamp[k] = 1.0
	Sound.play(NOTES[k], null, 0.0)
	if not by_him:
		return
	_swing[k] = 1.0
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(_areas[k].global_position, 46.0, COLOURS[k])
	if turn == Turn.MOMENTS:
		_moment_bell(k)
		return
	if turn != Turn.HIS:
		return
	if k != tune[at]:
		Sound.play(&"lift_stop", _areas[k].global_position)
		_rest(1.2)
		return
	at += 1
	if at == tune.size():
		if tune.size() == LAST:
			turn = Turn.MOMENTS     # the tower falls silent: now the times
			at = 0
		else:
			_add_note()
			_rest(1.3)

func _moment_bell(k: int) -> void:
	if k != moment_order()[at]:
		Sound.play(&"lift_stop", _areas[k].global_position)
		at = 0
		return
	at += 1
	if at == MOMENT_BELLS.size():
		_solve()

func _solve() -> void:
	turn = Turn.DONE
	ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
	Sound.play(&"reveal", null, 0.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.flash(global_position + Vector2(0, -350), 300.0, Fx.GOLD, 0.9)
		fx.shake(4.0)
	solved.emit()

func _physics_process(delta: float) -> void:
	_t += delta
	_clock -= delta
	for k in 5:
		_lamp[k] = move_toward(_lamp[k], 0.0, delta * 2.2)
		_swing[k] = move_toward(_swing[k], 0.0, delta * 0.8)
	match turn:
		Turn.WAITING:
			if absf(city.wanderer.global_position.x - global_position.x) < 440.0 and city.wanderer.is_on_floor():
				_rest(0.8)
		Turn.REST:
			if _clock <= 0.0:
				turn = Turn.TOWER
				at = 0
		Turn.TOWER:
			if _clock <= 0.0:
				if at == tune.size():
					turn = Turn.HIS
					at = 0
				else:
					ring(tune[at], false)
					at += 1
					_clock = BEAT
	var w := city.wanderer
	if not w.attack_hitting():
		_hit = false
	elif not _hit:
		for k in 5:
			if w.hitbox.overlaps_area(_areas[k]):
				_hit = true
				ring(k, true)
				break
	if OnScreen.near(self, 900.0, Vector2(0, -200)):
		queue_redraw()

func _draw() -> void:
	var awake: float = city.awake[StoppedClocks.BELLS]
	var stone := Color(0.15, 0.115, 0.1)
	# the tower and its clock
	draw_rect(Rect2(-110, -520, 220, 520), stone)
	draw_colored_polygon(PackedVector2Array([Vector2(-130, -520), Vector2(130, -520), Vector2(0, -640)]), stone.darkened(0.25))
	for k in 12:
		draw_line(Vector2(-110, -500 + k * 42), Vector2(110, -500 + k * 42), stone.lightened(0.05), 1.5)
	SoftGlow.paint(self, Vector2(0, -430), 150.0, Color(1.0, 0.75, 0.42, 0.1 + 0.3 * awake))
	var run := _t / 60.0 * awake
	CityBackdrop.clock(self, Vector2(0, -430), 62.0, 0.993 + run / 12.0, 55.0 / 60.0 + run, StoppedClocks.BRONZE, Color(0.1, 0.075, 0.06))
	# five lamps on a beam, over the five bells on theirs
	for y in [-318.0, -150.0]:
		draw_rect(Rect2(-330, y, 660, 10), Color(0.2, 0.15, 0.12))
		draw_line(Vector2(-330, y), Vector2(330, y), StoppedClocks.BRONZE.darkened(0.45), 2.0)
	for x in [-330.0, 320.0]:
		draw_rect(Rect2(x, -318, 10, 318), Color(0.2, 0.15, 0.12))
	for k in 5:
		var x: float = BELLS[k]
		var on: float = _lamp[k]
		var lamp := Vector2(x, -282)
		draw_line(Vector2(x, -308), lamp, Color(0.3, 0.23, 0.17), 2.0)
		SoftGlow.paint(self, lamp, 30.0 + 70.0 * on, Color(COLOURS[k], 0.15 + 0.85 * on))
		draw_circle(lamp, 15.0, COLOURS[k].darkened(0.62 * (1.0 - on)), true, -1.0, true)
		draw_circle(lamp, 15.0, StoppedClocks.BRONZE.darkened(0.3), false, 2.5, true)
		var tilt: float = sin(_t * 14.0) * 0.3 * _swing[k]
		if turn == Turn.HIS and city.hinting(StoppedClocks.BELLS) and k == tune[at]:
			SoftGlow.paint(self, Vector2(x, -36), 60.0, Color(1.0, 0.85, 0.5, 0.45 + 0.35 * sin(_t * 4.0)))
		draw_set_transform(Vector2(x, -140), tilt)
		draw_line(Vector2.ZERO, Vector2(0, 78), Color(0.3, 0.23, 0.17), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-9, 78), Vector2(9, 78), Vector2(16, 104), Vector2(26, 124), Vector2(-26, 124), Vector2(-16, 104)]), COLOURS[k].darkened(0.35).lerp(StoppedClocks.BRONZE.darkened(0.4), 0.35))
		draw_line(Vector2(-27, 124), Vector2(27, 124), COLOURS[k], 4.0)
		draw_circle(Vector2(0, 130), 5.0, Color(0.12, 0.09, 0.07))
		draw_set_transform(Vector2.ZERO)
	# three bells carry the times of the moments; they shine once the tune is done
	for k in MOMENT_BELLS:
		var c := Vector2(BELLS[k], -190)
		var now := turn == Turn.MOMENTS
		if now:
			SoftGlow.paint(self, c, 34.0, Color(0.72, 0.84, 0.95, 0.35))
			if city.hinting(StoppedClocks.BELLS) and k == moment_order()[at]:
				SoftGlow.paint(self, Vector2(BELLS[k], -36), 60.0, Color(1.0, 0.85, 0.5, 0.45 + 0.35 * sin(_t * 4.0)))
		draw_circle(c, 15.0, Color(0.08, 0.09, 0.12))
		var ink := StoppedClocks.BRONZE if now else StoppedClocks.BRONZE.darkened(0.3)
		draw_circle(c, 15.0, ink, false, 2.0, true)
		_movement(c, MOMENT_SIGNS[k], ink)
	# where to stand and hear it again: a listening horn
	draw_rect(Rect2(-423, -34, 6, 34), Color(0.2, 0.15, 0.12))
	draw_colored_polygon(PackedVector2Array([Vector2(-428, -38), Vector2(-418, -34), Vector2(-396, -44), Vector2(-404, -66)]), StoppedClocks.BRONZE.darkened(0.2))

## the sign of a townsperson's one movement, small, on a bell
func _movement(c: Vector2, kind: int, col: Color) -> void:
	match kind:
		0:   # a drop of the basin's water
			draw_circle(c + Vector2(0, 3), 5.0, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-4.4, 1.5), c + Vector2(0, -9), c + Vector2(4.4, 1.5)]), col)
		1:   # an open hand, raised
			draw_circle(c + Vector2(0, 4), 4.5, col)
			for f in 4:
				draw_line(c + Vector2(-3.0 + f * 2.0, 2), c + Vector2(-4.5 + f * 3.0, -7.0 + absf(f - 1.5) * 1.5), col, 1.6)
			draw_line(c + Vector2(4, 4), c + Vector2(8, 0), col, 1.6)
		_:   # a winding key
			draw_arc(c + Vector2(-4, -4), 4.0, 0.0, TAU, 12, col, 1.8)
			draw_line(c + Vector2(-1, -1), c + Vector2(7, 7), col, 1.8)
			draw_line(c + Vector2(4, 4), c + Vector2(7, 1), col, 1.6)
			draw_line(c + Vector2(6, 6), c + Vector2(9, 3), col, 1.6)
