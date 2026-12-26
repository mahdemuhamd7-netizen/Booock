class_name LateMarket
extends Node2D
## The market of late sounds. Every sound here is slow: struck, a pot's note travels down the street as a
## ripple you can see, and only reaches the listening horn at the gate when it gets there. The nearer pots
## arrive soon, the far ones late. The horn's music box plays the tune the gate waits for; the four notes
## have to reach the horn in that order, close together. Held time holds the ripples where they are.

signal solved

const KEY := "sounds"
const PLACE := 3
const POTS := [200.0, 440.0, 680.0, 920.0]
const NOTES := [&"bell_c", &"bell_a", &"bell_d", &"bell_b"]
const TUNE := [2, 0, 3, 1]          # the order the notes must arrive in
const HORN := 1100.0
const SPEED := 140.0                # how fast a sound walks here
const WINDOW := 5.0                 # the whole tune must arrive within this
const POT_Y := -40.0
const BOX_X := 1030.0
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const BRASS := Color(0.78, 0.6, 0.32)
const CLAY := [Color(0.62, 0.34, 0.22), Color(0.5, 0.42, 0.3), Color(0.58, 0.48, 0.38), Color(0.44, 0.3, 0.24)]

var ripples: Array = []             # [pot, x]
var heard: Array = []               # [pot, clock] as they reach the horn
var clock := 0.0
var lift := 0.0
var _horn := 0.0
var _swing := [0.0, 0.0, 0.0, 0.0]
var _playing := -1.0
var _tune_next := 0
var _strike := StrikeSpot.new()
var _box: Interactable
var _gate: CollisionShape2D
var _t := 0.0
@onready var world: Yesterday = get_parent()

func _ready() -> void:
	_box = Interactable.new()
	_box.prompt = "اسمع"
	_box.reach = 44.0
	_box.position = Vector2(BOX_X, 0)
	add_child(_box)
	_box.used.connect(func(_by):
		_playing = 0.0
		_tune_next = 0)
	var body := StaticBody2D.new()
	add_child(body)
	_gate = CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(40, 200)
	_gate.shape = s
	_gate.position = Vector2(HORN + 40, -100)
	body.add_child(_gate)
	if is_solved():
		lift = 1.0
		_gate.disabled = true

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func pot_at(i: int) -> Vector2:
	return Vector2(POTS[i], POT_Y)

## seconds a note from pot i takes to reach the horn
func delay(i: int) -> float:
	return (HORN - POTS[i]) / SPEED

func _physics_process(delta: float) -> void:
	_t += delta
	if not is_solved():
		var pts := []
		for i in POTS.size():
			pts.append(global_position + pot_at(i))
		var k := _strike.struck(world.wanderer, pts, 22.0)
		if k >= 0:
			ripples.append([k, POTS[k]])
			_swing[k] = 1.0
			Sound.play(&"tap", global_position + pot_at(k), 0.05, -14.0)   # only the knock, here; the note comes later
	if AbilityManager.time_runs():
		clock += delta
		for r in ripples:
			r[1] += SPEED * delta
		for j in range(ripples.size() - 1, -1, -1):
			if ripples[j][1] >= HORN:
				_arrive(ripples[j][0])
				ripples.remove_at(j)
	for i in 4:
		_swing[i] = move_toward(_swing[i], 0.0, delta * 1.5)
	_horn = move_toward(_horn, 0.0, delta * 2.0)
	if _playing >= 0.0:
		_playing += delta
		if _tune_next < TUNE.size() and _playing >= _tune_next * 0.8:
			Sound.play(NOTES[TUNE[_tune_next]], global_position + Vector2(BOX_X, -60), 0.0, -2.0)
			_tune_next += 1
		if _playing > 0.8 * TUNE.size() + 0.4:
			_playing = -1.0
	if is_solved():
		lift = move_toward(lift, 1.0, delta * 1.2)
		if lift > 0.5:
			_gate.disabled = true
	if OnScreen.near(self, 900.0, Vector2(560, -150)):
		queue_redraw()

func _arrive(i: int) -> void:
	Sound.play(NOTES[i], global_position + Vector2(HORN, -80), 0.0, 0.0)
	_horn = 1.0
	heard.append([i, clock])
	if heard.size() > 8:
		heard.pop_front()
	if is_solved() or heard.size() < TUNE.size():
		return
	var last := heard.slice(heard.size() - TUNE.size())
	var ok: bool = last[-1][1] - last[0][1] <= WINDOW
	for j in TUNE.size():
		ok = ok and last[j][0] == TUNE[j]
	if ok:
		ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
		Sound.play(&"reveal", global_position + Vector2(HORN, -80))
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if fx:
			fx.motes(global_position + Vector2(HORN, -90), 24, DUSK, 60.0)
		solved.emit()

func _draw() -> void:
	# stalls under striped awnings, a pot hung low from each on a cord
	for i in POTS.size():
		var x: float = POTS[i]
		# the counter stands to one side; the pot hangs free beside it, where a hand can reach it
		draw_rect(Rect2(x - 78, -70, 52, 70), Color(0.2, 0.14, 0.1))
		draw_rect(Rect2(x - 82, -74, 60, 6), Color(0.3, 0.21, 0.15))
		for k in 1:
			var bx := x - 70.0 + k * 42.0
			draw_colored_polygon(PackedVector2Array([Vector2(bx, -74), Vector2(bx + 30, -74), Vector2(bx + 26, -92), Vector2(bx + 4, -92)]), Color(0.28, 0.2, 0.12))
			for f in 3:
				draw_circle(Vector2(bx + 8 + f * 7, -94), 4.0, [Color(0.75, 0.45, 0.2), Color(0.55, 0.6, 0.3), Color(0.7, 0.3, 0.25)][(i + k + f) % 3])
		for px in [x - 72.0, x + 68.0]:
			draw_rect(Rect2(px, -230, 4, 160), Color(0.18, 0.13, 0.1))
		for k in 7:
			var sx := x - 80.0 + k * 23.0
			var col := Color(0.62, 0.3, 0.24) if k % 2 == 0 else Color(0.85, 0.75, 0.6)
			# the scallops of the awning stir in the evening air
			var fl := sin(_t * 2.4 + k * 0.8 + i) * 2.0
			draw_colored_polygon(PackedVector2Array([Vector2(sx, -236), Vector2(sx + 23, -236), Vector2(sx + 23, -206 + fl), Vector2(sx + 11.5, -198 + fl * 1.4), Vector2(sx, -206 + fl)]), col.darkened(0.25))
		var p := pot_at(i)
		var sw: float = sin(_t * 9.0) * 10.0 * _swing[i]
		draw_line(Vector2(x, -206), p + Vector2(sw, -16), Color(0.5, 0.45, 0.38), 1.5)
		var c := p + Vector2(sw, 0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -16), c + Vector2(10, -16), c + Vector2(17, 0), c + Vector2(12, 14), c + Vector2(-12, 14), c + Vector2(-17, 0)]), CLAY[i])
		draw_line(c + Vector2(-14, 2), c + Vector2(14, 2), CLAY[i].darkened(0.3), 2.0)
		if world.hinting(PLACE):
			var n := TUNE.find(i)
			for d in n + 1:
				draw_circle(c + Vector2(-9 + d * 6, 24), 2.5, Color(DUSK, 0.8))
	# the street's sounds, walking slowly toward the horn
	for r in ripples:
		var x: float = r[1]
		for k in 3:
			var rad := 10.0 + k * 9.0
			draw_arc(Vector2(x - k * 5.0, -120), rad, -0.9, 0.9, 10, Color(CLAY[r[0]].lightened(0.45), 0.7 - k * 0.2), 2.0, true)
		SoftGlow.paint(self, Vector2(x, -120), 34.0, Color(DUSK, 0.18))
	# the listening horn on its post: a brass bell turned to face the street, its neck curling to the post
	draw_rect(Rect2(HORN - 4, -170, 8, 170), Color(0.2, 0.16, 0.12))
	var mouth := Vector2(HORN - 70, -150)
	draw_colored_polygon(PackedVector2Array([Vector2(HORN - 6, -158), Vector2(HORN - 6, -146), mouth + Vector2(4, 30), mouth + Vector2(4, -30)]), BRASS.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([Vector2(HORN - 6, -156), Vector2(HORN - 6, -152), mouth + Vector2(4, -2), mouth + Vector2(4, -28)]), BRASS.lightened(0.1))
	draw_set_transform(mouth, 0.0, Vector2(0.35, 1.0))
	draw_circle(Vector2.ZERO, 32.0, Color(0.12, 0.08, 0.05))
	draw_arc(Vector2.ZERO, 32.0, 0.0, TAU, 24, BRASS, 5.0, true)
	draw_set_transform(Vector2.ZERO)
	draw_arc(Vector2(HORN - 2, -164), 8.0, PI * 0.5, PI * 1.6, 8, BRASS.darkened(0.25), 3.0)
	if _horn > 0.0:
		SoftGlow.paint(self, mouth, 80.0, Color(DUSK, 0.45 * _horn))
	var b := Rect2(BOX_X - 18, -34, 36, 34)
	draw_rect(b, Color(0.32, 0.2, 0.14))
	draw_rect(Rect2(b.position + Vector2(0, -8), Vector2(36, 8)), Color(0.4, 0.26, 0.18))
	draw_line(b.position + Vector2(36, 12), b.position + Vector2(46, 4), BRASS, 2.0)
	if _box.highlighted or _playing >= 0.0:
		SoftGlow.paint(self, b.get_center(), 44.0, Color(DUSK, 0.25))
	# the gate, which lifts once the tune comes right
	var h := 200.0 * (1.0 - lift)
	if h > 1.0:
		draw_rect(Rect2(HORN + 20, -200, 40, h), Color(0.26, 0.2, 0.15))
		for k in 4:
			draw_line(Vector2(HORN + 26 + k * 9, -200), Vector2(HORN + 26 + k * 9, -200 + h), Color(0.18, 0.13, 0.1), 2.0)
