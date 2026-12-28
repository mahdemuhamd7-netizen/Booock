class_name PinWheel
extends Node2D
## The tower's clockwork: one wheel with eight holes that commands four columns. He drives pins into the
## holes, then pulls the chain, and the wheel goes round once, a hole at a time. Four combs stand round its
## rim, one for each column; while a pin is under a comb, its column stands at its other height. So every pin
## is felt by all four, each in its own beat, and the whole climb has to be written before it begins.
## Of 256 ways to pin the wheel four reach the ledge, and they differ only in two holes that do not matter
## (tests/test_book1.gd counts them).

const KEY := "gear_chain"
const HOLES := 8
const COMBS := [0, 4, 6, 5]           # where round the rim each column's comb stands, clockwise from the top
const RAM := 2                        # ...and the ram that drives and draws the pins
const REST := [0, 2, 5, 6]            # each column's height, in steps
const PINNED := [2, 3, 4, 7]
const LEDGE_UP := 8
const STEP := 60.0
const COLS := [230.0, 385.0, 540.0, 695.0]
const WIDE := 70.0
const LEDGE := Rect2(752, -480, 36, 14)
const HUB := Vector2(94, -325)
const R := 60.0
const BEAT := 1.3
const MOVE := 0.5                     # how long a column takes to reach its height
const BRASS := Color(0.86, 0.66, 0.36)
const IRON := Color(0.16, 0.14, 0.13)

var pins := [false, false, false, false, false, false, false, false]
var turned := 0                       # holes the wheel has gone round
var beat := -1                        # the beat of the run, -1 at rest
var _clock := 0.0
var _shown := 0.0
var _bodies: Array[AnimatableBody2D] = []
var _up := [0.0, 0.0, 0.0, 0.0]
var _tools: Array[Interactable] = []
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	for i in 4:
		_up[i] = REST[i]
		var b := _slab(AnimatableBody2D.new(), Rect2(-WIDE * 0.5, 0, WIDE, 12)) as AnimatableBody2D
		b.sync_to_physics = false
		b.position = Vector2(COLS[i], -REST[i] * STEP)
		_bodies.append(b)
	_slab(StaticBody2D.new(), LEDGE)
	for t in [[72.0, "اغرز مسماراً", ram], [112.0, "لفّ الدولاب", turn], [158.0, "اسحب السلسلة", run]]:
		var s := Interactable.new()
		s.position = Vector2(t[0], 0)
		s.prompt = t[1]
		s.reach = 21.0
		s.reach_up = 20.0
		add_child(s)
		s.used.connect(func(_by): t[2].call())
		_tools.append(s)

func _slab(body: PhysicsBody2D, r: Rect2) -> PhysicsBody2D:
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	c.one_way_collision = true
	body.add_child(c)
	add_child(body)
	return body

func solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func hole_at(slot: int) -> int:
	return (slot + turned) % HOLES

func ram() -> void:
	if beat < 0:
		pins[hole_at(RAM)] = not pins[hole_at(RAM)]
		Sound.play(&"tap", global_position + HUB, 0.05)

func turn() -> void:
	if beat < 0:
		turned += 1
		Sound.play(&"lift_stop", global_position + HUB, 0.05, -6.0)

func run() -> void:
	if beat < 0:
		beat = 0
		_clock = 0.0
		Sound.play(&"lever", global_position + HUB)

func height(i: int) -> int:
	return PINNED[i] if beat >= 0 and pins[hole_at(COMBS[i])] else REST[i]

func _physics_process(delta: float) -> void:
	for t in _tools:
		t.enabled = beat < 0 and not solved()
	_tools[0].prompt = "انزع المسمار" if pins[hole_at(RAM)] else "اغرز مسماراً"
	if AbilityManager.time_runs():
		if beat >= 0:
			_clock += delta
			if _clock >= BEAT:
				_clock -= BEAT
				beat += 1
				turned += 1
				if beat >= HOLES:
					beat = -1
				Sound.play(&"lift_stop", global_position + HUB, 0.05, -6.0)
		for i in 4:
			_up[i] = move_toward(_up[i], height(i), delta * absf(PINNED[i] - REST[i]) / MOVE)
			_bodies[i].position.y = -_up[i] * STEP
		_shown = move_toward(_shown, turned, delta * 4.0)
	var w := city.wanderer
	var at := w.global_position - global_position
	if not solved() and w.is_on_floor() and at.x > LEDGE.position.x - 12.0 and at.x < 800.0 and absf(at.y - LEDGE.position.y) < 6.0:
		ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
		Sound.play(&"reveal", w.global_position)
	if OnScreen.near(self, 900.0, Vector2(400, -200)):
		queue_redraw()

## the sign of column i, on its comb and on its head: one bead to four
func _beads(c: Vector2, i: int, col: Color) -> void:
	for k in i + 1:
		draw_circle(c + Vector2((k - i * 0.5) * 8.0, 0), 3.0, col)

func _slot(s: float) -> Vector2:
	return Vector2.from_angle(s * TAU / HOLES - PI * 0.5)

func _draw() -> void:
	var tools_on := beat < 0 and not solved()
	# the columns: the trace of each one's other height, the column, its sign
	for i in 4:
		var x: float = COLS[i]
		var y: float = -_up[i] * STEP
		var on: bool = beat >= 0 and pins[hole_at(COMBS[i])]
		for h: int in [REST[i], PINNED[i]]:
			draw_line(Vector2(x - WIDE * 0.5 - 8, -h * STEP), Vector2(x - WIDE * 0.5 + 2, -h * STEP), Color(BRASS, 0.8), 2.0)
			draw_dashed_line(Vector2(x - WIDE * 0.5, -h * STEP), Vector2(x + WIDE * 0.5, -h * STEP), Color(BRASS, 0.35), 1.5, 6.0)
		if y < -2.0:
			draw_rect(Rect2(x - 11, y + 12, 22, -y - 12), IRON.lightened(0.06))
			var g := y + 24.0
			while g < -6.0:
				draw_line(Vector2(x - 11, g), Vector2(x + 11, g), IRON.lightened(0.18), 2.0)
				g += 15.0
		Textures.rect(self, Rect2(x - WIDE * 0.5, y, WIDE, 12), BRASS.darkened(0.45), 0.4)
		draw_line(Vector2(x - WIDE * 0.5, y), Vector2(x + WIDE * 0.5, y), BRASS.lightened(0.3) if on else BRASS, 2.5)
		_beads(Vector2(x, y + 20), i, BRASS.lightened(0.35) if on else BRASS)
	Textures.rect(self, LEDGE, IRON.lightened(0.15), 0.4)
	draw_line(LEDGE.position, LEDGE.position + Vector2(LEDGE.size.x, 0), BRASS, 2.5)
	SoftGlow.paint(self, LEDGE.position + Vector2(18, -26), 50.0, Color(BRASS, 0.3))
	# the wheel, its holes and pins
	SoftGlow.paint(self, HUB, 130.0, Color(BRASS, 0.12))
	draw_circle(HUB, R + 14.0, IRON)
	var rim := PackedVector2Array()
	for k in 32:
		rim.append(HUB + _slot(k / 4.0 - _shown) * (R + (9.0 if k % 4 < 2 else 3.0)))
	draw_colored_polygon(rim, BRASS.darkened(0.5))
	draw_circle(HUB, R * 0.56, IRON.lightened(0.04))
	for k in 4:
		var v := _slot(k * 2 + 1 - _shown)
		draw_line(HUB, HUB + v * R * 0.56, BRASS.darkened(0.45), 5.0)
	draw_circle(HUB, 9.0, BRASS)
	for h in HOLES:
		var c := HUB + _slot(h - _shown) * (R - 13.0)
		draw_circle(c, 8.0, Color(0.05, 0.04, 0.04))
		if pins[h]:
			draw_circle(c, 6.5, BRASS.lightened(0.4))
			draw_circle(c + Vector2(-2, -2), 2.0, Color(1, 1, 0.9))
	# the combs round it
	for i in 4:
		var v := _slot(COMBS[i])
		var on: bool = beat >= 0 and pins[hole_at(COMBS[i])]
		var col := BRASS.lightened(0.4) if on else BRASS
		if on:
			SoftGlow.paint(self, HUB + v * (R - 13.0), 34.0, Color(BRASS, 0.5))
		draw_line(HUB + v * (R + 4.0), HUB + v * (R + 24.0), col, 6.0)
		_beads(HUB + v * (R + 31.0) + Vector2(v.x * i * 4.0, 0), i, col)
	# the ram, the crank and the chain, down to the floor
	var r := _slot(RAM)
	var ram_col := BRASS if _tools[0].highlighted else BRASS.darkened(0.3)
	draw_line(HUB + r * (R + 2.0), HUB + r * (R + 26.0), ram_col, 10.0)
	draw_polyline(PackedVector2Array([HUB + r * (R + 22.0), Vector2(HUB.x + R + 22.0, -96), Vector2(72, -96), Vector2(72, -26)]), IRON.lightened(0.2), 4.0)
	draw_rect(Rect2(60, -30, 24, 30), IRON.lightened(0.1))
	draw_rect(Rect2(58, -36, 28, 8), ram_col if tools_on else IRON)
	var crank := BRASS if _tools[1].highlighted else BRASS.darkened(0.3)
	draw_line(Vector2(112, 0), Vector2(112, -40), IRON.lightened(0.2), 5.0)
	draw_arc(Vector2(112, -46), 11.0, 0, TAU, 20, crank if tools_on else IRON, 4.0)
	draw_line(Vector2(112, -46), Vector2(112, -46) + _slot(-_shown * 2.0) * 17.0, crank if tools_on else IRON, 4.0)
	draw_line(Vector2(158, HUB.y), Vector2(158, -58), IRON.lightened(0.25), 2.0)
	draw_arc(Vector2(158, -50), 9.0, 0, TAU, 16, (BRASS if _tools[2].highlighted else BRASS.darkened(0.3)) if tools_on else IRON, 4.0)
	if beat >= 0:                     # how much of the turn is left
		draw_arc(HUB, R * 0.42, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - (beat + _clock / BEAT) / HOLES), 32, BRASS.lightened(0.3), 4.0)
