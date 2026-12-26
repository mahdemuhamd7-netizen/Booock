class_name FountainDrops
extends Node2D
## The fountain in the tower's square, its water "that never finishes falling". Each spurt throws a fan of
## drops toward the terrace. While time is held the drops hold in the air and can be stood on; let go and
## they are only water again. Held at the right moment of a spurt they make a stair up the terrace.
## Once he stands on the terrace the water keeps that stair for good.

const KEY := "fountain_drops"
const QUARTER := 6
const NOZZLE := Vector2(0, -100)
const SPURT := 2.2            # seconds between spurts
const GOOD := 0.75            # the age of a spurt at which its drops make the stair
const G := 700.0
const STEPS := [Vector2(60, -80), Vector2(130, -160), Vector2(200, -240), Vector2(270, -320)]   # where they stand then
const TERRACE := Rect2(320, -340, 80, 4)     # its top, from here
const WATER := Color(0.62, 0.78, 0.9)
const STONE := Color(0.17, 0.13, 0.11)

var clock := 0.0
var _vel: Array[Vector2] = []
var _bodies: Array[StaticBody2D] = []
var _held := 0.0          # 0 running, 1 held: how frozen the drops look
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	for s in STEPS:
		# a drop leaves the nozzle so as to be at its step at the good age
		_vel.append((s - NOZZLE - Vector2(0, 0.5 * G * GOOD * GOOD)) / GOOD)
		var b := StaticBody2D.new()
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(30, 8)
		c.shape = r
		c.position = Vector2(0, 4)
		c.one_way_collision = true
		b.add_child(c)
		add_child(b)
		_bodies.append(b)
	if solved():
		clock = GOOD

func solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func age() -> float:
	return GOOD if solved() else fposmod(clock, SPURT)

func drop_at(k: int, a: float) -> Vector2:
	return NOZZLE + _vel[k] * a + Vector2(0, 0.5 * G * a * a)

func solid() -> bool:
	return solved() or not AbilityManager.time_runs()

func _physics_process(delta: float) -> void:
	if not solved() and AbilityManager.time_runs():
		clock += delta
	var on := solid()
	for k in _bodies.size():
		var p := drop_at(k, age())
		var live := p.y < -6.0
		_bodies[k].position = p
		(_bodies[k].get_child(0) as CollisionShape2D).set_deferred("disabled", not (on and live))
	_held = move_toward(_held, 1.0 if on else 0.0, delta * 6.0)
	var w := city.wanderer
	var local := w.global_position - global_position
	if not solved() and w.is_on_floor() and local.y < TERRACE.position.y + 2.0 and local.x > TERRACE.position.x and local.x < TERRACE.end.x:
		ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
		Sound.play(&"reveal", global_position + NOZZLE)
	if OnScreen.near(self, 800.0):
		queue_redraw()

func _drop(p: Vector2, v: Vector2, held: float, step: bool) -> void:
	var dir := v.normalized() if v.length() > 1.0 else Vector2.DOWN
	if held < 0.5:   # falling water: a bead with a short tail
		draw_line(p, p - dir * 12.0, Color(WATER, 0.4), 3.0, true)
		draw_circle(p, 3.2, Color(WATER, 0.9))
	if step and held > 0.0:   # held still: a bead of glass wide enough to stand on
		var a := held
		draw_colored_polygon(PackedVector2Array([p + Vector2(-15, 0), p + Vector2(-8, -5), p + Vector2(8, -5), p + Vector2(15, 0), p + Vector2(8, 5), p + Vector2(-8, 5)]), Color(WATER.darkened(0.25), 0.85 * a))
		draw_line(p + Vector2(-12, -1), p + Vector2(10, -4), Color(1, 1, 1, 0.7 * a), 1.5, true)
		draw_circle(p + Vector2(0, 0), 18.0, Color(WATER, 0.08 * a))

func _draw() -> void:
	# a wide stone bowl with still water in it, a column, and a small upper basin the jet rises from
	SoftGlow.paint(self, Vector2(0, -60), 200.0, Color(WATER, 0.07))
	draw_colored_polygon(PackedVector2Array([Vector2(-130, -46), Vector2(130, -46), Vector2(104, -8), Vector2(96, 0), Vector2(-96, 0), Vector2(-104, -8)]), STONE)
	draw_rect(Rect2(-122, -52, 244, 8), Color(WATER, 0.45))
	draw_line(Vector2(-124, -52), Vector2(124, -52), Color(1, 1, 1, 0.18), 1.5)
	draw_line(Vector2(-134, -46), Vector2(134, -46), StoppedClocks.BRONZE.darkened(0.4), 5.0)
	for x in [-90.0, -30.0, 30.0, 90.0]:      # carved panels on the bowl
		draw_rect(Rect2(x - 20, -38, 40, 26), STONE.lightened(0.06), false, 1.5)
	draw_rect(Rect2(-11, -96, 22, 50), STONE.lightened(0.05))
	draw_colored_polygon(PackedVector2Array([Vector2(-34, -104), Vector2(34, -104), Vector2(22, -92), Vector2(-22, -92)]), STONE.lightened(0.08))
	draw_line(Vector2(-36, -104), Vector2(36, -104), StoppedClocks.BRONZE.darkened(0.3), 3.0)
	# the water spilling from the upper basin into the bowl, on both sides
	var a0 := age()
	for k in 14:
		var side := -1.0 if k % 2 else 1.0
		var u := fposmod(a0 * 0.9 + k * 0.071, 1.0)
		var p := Vector2(side * (34.0 + 22.0 * u), -100.0 + 50.0 * u * u)
		if _held > 0.5:
			draw_circle(p, 2.4, Color(WATER, 0.9))
		else:
			draw_line(p, p + Vector2(0, -7), Color(WATER, 0.45), 2.5, true)
			draw_circle(p, 2.4, Color(WATER, 0.85))
	var a := age()
	if city.hinting(QUARTER):   # the stair, faint, where the water would hold it
		for s in STEPS:
			draw_arc(s, 16.0, 0, TAU, 16, Color(WATER, 0.22), 1.5, true)
	# the stair-making drops, and the spray around them that never holds a step
	for k in STEPS.size():
		var p := drop_at(k, a)
		if p.y < -6.0:
			_drop(p, _vel[k] + Vector2(0, G * a), _held, true)
	for k in 10:   # spray to the other side, out of step with the stair
		var u := fposmod(a / SPURT + k * 0.1, 1.0) * 1.6
		var v := Vector2(-40.0 - k * 9.0, -300.0 - (k % 3) * 40.0)
		var p := NOZZLE + v * u + Vector2(0, 0.5 * G * u * u)
		if p.y < -42.0:
			_drop(p, v + Vector2(0, G * u), _held, false)
			if _held > 0.5:
				draw_circle(p, 3.0, Color(WATER, 0.9))
