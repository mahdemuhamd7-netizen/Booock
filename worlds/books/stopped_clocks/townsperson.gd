class_name Townsperson
extends Interactable
## One of the town's people, caught in the moment the town stopped: the same short movement, over and over.
## Every third time round the movement is not quite the same: they stop and look up towards the tower.
## Noticing them then (interact) is how the Wanderer notices the difference; it shows the time it belongs
## to, and the moment is saved. Drawn in the library people's ink style.

signal noticed(id: String)
signal unchanged   ## looked at while repeating the same movement as ever

const INK := Color(0.075, 0.07, 0.075)
const INK_BACK := Color(0.13, 0.13, 0.16)
const EDGE := Color(0.8, 0.86, 0.95)
const EYE := Color(1.0, 0.88, 0.62)
const FROST := Color(0.72, 0.84, 0.95)
const LOOP := 2.6          # one repetition, seconds
const ODD_EVERY := 3       # which repetition differs

@export var id := "moment_1"
@export_enum("reach", "wave", "wind") var kind := 0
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
	var f := float(face)
	var bend := 0.0
	if kind == 0:
		bend = maxf(0.0, swing) * 10.0
	Textures.foot_shadow(self, Vector2.ZERO, 16.0)
	# legs and a long coat
	draw_line(Vector2(-5 * f, -24), Vector2(-7 * f, 0), INK, 4.0)
	draw_line(Vector2(5 * f, -24), Vector2(6 * f, 0), INK, 4.0)
	var hip := Vector2(0, -24)
	var neck := Vector2(bend * f, -58 + bend * 0.4 + sin(_b * 2.1 + kind) * 0.9)
	var hem := swing * 2.0 * f      # the coat's hem swings a beat behind the arm
	var coat := PackedVector2Array([neck + Vector2(-9, 0), neck + Vector2(9, 0), hip + Vector2(13 + hem, 4), hip + Vector2(-13 + hem, 4)])
	draw_colored_polygon(coat, INK_BACK)
	draw_colored_polygon(PackedVector2Array([coat[0] + Vector2(2, 2), coat[1] + Vector2(-2, 2), coat[2] + Vector2(-3, -1), coat[3] + Vector2(3, -1)]), INK)
	draw_line(coat[1], coat[2], EDGE.darkened(0.45), 1.5)
	# the arm keeps to its one movement
	var sh := neck + Vector2(6 * f, 6)
	var hand: Vector2
	match kind:
		0: hand = sh + Vector2((14 + swing * 4) * f, 22 + maxf(0.0, swing) * 10)    # reaching down to the water
		1: hand = sh + Vector2(10 * f, -10 - swing * 16)                           # waving
		_: hand = sh + Vector2((16 + cos(u * TAU * 2.0) * 5) * f, sin(u * TAU * 2.0) * 6)   # winding
	if odd:
		hand = hand.lerp(sh + Vector2(6 * f, 22), look)
	draw_line(sh, hand, INK, 3.5)
	draw_circle(hand, 2.6, EDGE.darkened(0.3))
	# the head, and two small warm eyes; on the odd beat it turns up to the tower
	var head := neck + Vector2(2 * f, -10) + Vector2(3 * f, -3) * look
	draw_circle(head, 9.0, INK)
	draw_arc(head, 9.0, -PI * 0.5 + 0.3 * f, PI * 0.5 * f, 10, EDGE.darkened(0.4), 1.5)
	var eye := head + Vector2(4 * f, -1 - 3 * look)
	if fmod(_b + kind * 1.3, 3.6 + kind * 0.7) > 0.12:      # a blink now and then
		draw_circle(eye, 1.6, EYE)
		draw_circle(eye + Vector2(-4 * f, 0), 1.3, EYE.darkened(0.2))
	else:
		draw_line(eye + Vector2(-5 * f, 0), eye + Vector2(1.5 * f, 0), EYE.darkened(0.3), 1.0)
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
