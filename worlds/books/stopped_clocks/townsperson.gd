class_name Townsperson
extends Interactable
## One of the town's people, caught in the moment the town stopped: the same short movement, over and over.
## Every third time round the movement is not quite the same: they stop and look up towards the tower.
## Each is held at a thing that was never finished: a letter never posted, a bell never rung, a door never closed; once
## the bell tower has put the three in order, all are done. Noticing them then (interact) is how the Wanderer notices the difference; it shows the time it belongs
## to, and the moment is saved. They are the city's own beings, neither people nor beasts: made things in ragged cloaks,
## with a lantern, a clock's dial and a gear for heads.

signal noticed(id: String)
signal unchanged   ## looked at while repeating the same movement as ever

const INK := Color(0.075, 0.07, 0.075)
const INK_BACK := Color(0.13, 0.13, 0.16)
const EDGE := Color(0.8, 0.86, 0.95)
const EYE := Color(1.0, 0.88, 0.62)
const FROST := Color(0.72, 0.84, 0.95)
const BRONZE := Color(0.92, 0.68, 0.36)
const LOOP := 2.6          # one repetition, seconds
const ODD_EVERY := 3       # which repetition differs

@export var id := "moment_1"
@export_enum("letter", "bell", "door") var kind := 0
@export var hour := 11
@export var minute := 52
@export var face := 1      # 1 faces right (towards the tower)
var _t := 0.0
var _b := 0.0      # breath and blinks, apart from the repeated movement
var _was_odd := false
var _shown := 0.0
var _font: Font

func _ready() -> void:
	prompt = "تأمّل"
	reach = 56.0
	reach_up = 90.0
	_font = load("res://resources/fonts/text_bold.tres")
	# each starts at its own point of the loop so the three never move together
	_t = float(kind) * 0.9
	if is_noticed():
		_shown = 1.0

func is_noticed() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", id)

## the repetition now is the different one
func is_odd() -> bool:
	return int(floor(_t / LOOP)) % ODD_EVERY == ODD_EVERY - 1

## the three events are back in their order (BellTower), and what was left undone is done
func is_done() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", "clock_bells")

func use(by: Node) -> void:
	used.emit(by)
	if is_noticed():
		return
	if not is_odd():
		Sound.play(&"tap", global_position, 0.02, -6.0)
		unchanged.emit()
		return
	ProgressManager.mark(WorldManager.current_id(), "puzzles", id)
	Sound.play(&"reveal", global_position)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(global_position + Vector2(0, -50), 46.0, FROST)
		fx.motes(global_position + Vector2(0, -60), 10, FROST)
	noticed.emit(id)

func _process(delta: float) -> void:
	if AbilityManager.time_runs():
		_t += delta
		_b += delta
	var odd := is_odd()
	if odd and not _was_odd:
		Sound.play(&"tap", global_position, 0.0, -10.0, 500.0)
	_was_odd = odd
	if is_noticed():
		_shown = move_toward(_shown, 1.0, delta * 1.5)
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	var u := fposmod(_t, LOOP) / LOOP          # 0..1 through this repetition
	var odd := is_odd()
	var swing := sin(u * TAU)
	# the odd beat: halfway through, the movement stops and the head lifts towards the tower
	var look := 0.0
	if odd:
		look = smoothstep(0.15, 0.35, u) * (1.0 - smoothstep(0.75, 0.95, u))
		swing *= 1.0 - look
	if is_done():
		swing = 0.0
	if kind != 0:
		_undone(swing)
	Textures.foot_shadow(self, Vector2.ZERO, 16.0)
	# three pictures of the one movement, and one of them looking up at the tower
	var pose := 3 if look > 0.4 else (0 if swing < 0.15 else (1 if swing < 0.75 else 2))
	var t := Painted.city("%s_%d" % [["lantern", "dial", "cog"][kind], pose])
	if pose == 3:
		draw_set_transform(Vector2.ZERO, -0.09 * face)      # leaning back to see that high
	Painted.stand(self, t, Vector2(0, 2), t.get_height() * 0.5 * (1.0 + 0.008 * sin(_b * 2.1 + kind)), Color.WHITE, face < 0)
	draw_set_transform(Vector2.ZERO)
	if kind == 0:
		_undone(swing, pose)
	var head := Vector2(0, -62)
	if odd and not is_noticed():
		draw_arc(head, 15.0 + look * 3.0, 0.0, TAU, 24, Color(FROST, 0.35 * look), 1.5)
	if highlighted:
		draw_arc(Vector2(0, -30), 40.0, PI * 1.1, PI * 1.9, 16, Color(EDGE, 0.35), 1.5)
	# once noticed, the time of their moment hangs over them
	if _shown > 0.0:
		var c := Vector2(0, -98)
		draw_circle(c, 24.0, Color(FROST, 0.1 * _shown))
		ClockFace.draw_on(self, c, 15.0, Color(FROST, _shown), Color(0.08, 0.09, 0.12, _shown), hour, minute)
		var label := "%d:%02d" % [hour, minute]
		var sz := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 15)
		draw_string(_font, c + Vector2(-sz.x * 0.5, 34), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(FROST, 0.85 * _shown))

const LETTER := Color(0.9, 0.84, 0.7)
const WAX := Color(0.72, 0.2, 0.16)

static func letter(c: CanvasItem, at: Vector2, tilt: float, wide := 24.0) -> void:
	c.draw_set_transform(at, tilt, Vector2.ONE * wide / 24.0)
	c.draw_rect(Rect2(-13, -9, 26, 18), Painted.LINE)
	c.draw_rect(Rect2(-12, -8, 24, 16), LETTER)
	c.draw_polyline(PackedVector2Array([Vector2(-12, -8), Vector2(0, 2), Vector2(12, -8)]), LETTER.darkened(0.45), 1.3, true)
	c.draw_circle(Vector2(0, 2), 2.8, WAX, true, -1.0, true)
	c.draw_set_transform(Vector2.ZERO)

## What each was about: the letter and its box, the bell and its rope, the door and its lock.
func _undone(swing: float, pose := 0) -> void:
	var done := is_done()
	match kind:
		0:   # the letter comes to the very slot of the box, and is drawn back
			Painted.post(self, Vector2(56, -46), 48.0, 8.0)
			Painted.cut(self, PackedVector2Array([Vector2(42, -44), Vector2(42, -70), Vector2(50, -80), Vector2(70, -80), Vector2(78, -70), Vector2(78, -44)]), Color(0.46, 0.2, 0.15))
			draw_rect(Rect2(47, -66, 26, 4), Color(0.05, 0.04, 0.04))
			draw_line(Vector2(80, -52), Vector2(80, -74) if done else Vector2(94, -52), BRONZE, 2.5, true)      # its little flag is up once there is post in it
			if done:
				letter(self, Vector2(60, -68), 0.0, 18.0)
			var hand: Vector2 = [Vector2(12, -23), Vector2(17, -24), Vector2(18, -9), Vector2(13, -24)][pose]
			draw_circle(hand, 9.5, Painted.LINE, true, -1.0, true)       # his post bag
			draw_circle(hand, 8.5, Color(0.36, 0.22, 0.13), true, -1.0, true)
			draw_line(hand + Vector2(-8, -2), hand + Vector2(8, -2), Color(0.2, 0.12, 0.07), 1.5)
			if not done:
				letter(self, hand + Vector2(6.0 + 14.0 * maxf(0.0, swing), -9.0 - 20.0 * maxf(0.0, swing)), -0.25)
		1:   # the rope hangs a finger from the hand, and is never pulled
			Painted.post(self, Vector2(58, -170), 172.0, 9.0)
			Painted.beam(self, Rect2(18, -172, 46, 8), Color(0.42, 0.31, 0.24))
			var tilt := sin(_b * 5.0) * 0.32 if done else 0.0
			draw_set_transform(Vector2(28, -164), tilt)
			Painted.stand(self, Painted.city("bell"), Vector2(0, 36), 36.0)
			draw_line(Vector2(0, 30), Vector2(0, 74), Color(0.62, 0.5, 0.34), 2.2, true)
			draw_circle(Vector2(0, 76), 3.6, Color(0.72, 0.3, 0.2), true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
		_:   # the door stands open, and the key goes up to a lock it cannot meet
			Painted.slab(self, Rect2(44, -132, 60, 134), Color(0.05, 0.05, 0.07))
			for x in [38.0, 100.0]:
				Painted.post(self, Vector2(x, -134), 136.0, 9.0)
			Painted.beam(self, Rect2(34, -142, 80, 11), Color(0.42, 0.31, 0.24))
			var leaf := PackedVector2Array([Vector2(46, -131), Vector2(100, -131), Vector2(100, 0), Vector2(46, 0)]) if done else PackedVector2Array([Vector2(74, -140), Vector2(100, -131), Vector2(100, 0), Vector2(74, 9)])
			Painted.cut(self, leaf, Color(0.4, 0.25, 0.15))
			for k in [0.33, 0.66]:
				draw_line(leaf[0].lerp(leaf[1], k), leaf[3].lerp(leaf[2], k), Color(0.2, 0.12, 0.07), 1.4, true)
			for k in [0.18, 0.8]:
				draw_line(leaf[0].lerp(leaf[3], k), leaf[1].lerp(leaf[2], k), Color(0.14, 0.12, 0.12), 3.0, true)
			draw_circle(leaf[0].lerp(leaf[3], 0.5) + Vector2(5, 0), 3.4, BRONZE, true, -1.0, true)
