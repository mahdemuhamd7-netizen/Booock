class_name KnockDoor
extends StaticBody2D
## The house on the far bank. Like the townsfolk, it repeats its moment: knock on its door and from inside
## someone knocks back, always the same knock, short and long. Knock it back the same way (four knocks,
## the gaps short or long as you heard them) and the door is opened from within. The knocks show on the
## door's lintel too, a dot for a short gap and a dash for a long one, so it can be read as well as heard.

signal passed

const KEY := "street_door"
const QUARTER := 4
const PATTERN := [false, true, false]   # the gaps between the four knocks: short, long, short
const SHORT := Vector2(0.25, 0.62)
const LONG := Vector2(0.72, 1.5)
const ANSWER_GAP := [0.45, 1.0]
const WOOD := Color(0.15, 0.11, 0.085)
const IRON := Color(0.2, 0.21, 0.26)
const BRASS := Color(0.66, 0.54, 0.36)
const FROST := Color(0.72, 0.84, 0.95)

@export var size := Vector2(24, 190)
var lift := 0.0
var knocks: Array[float] = []        # when his knocks fell, by the house's clock
var _clock := 0.0
var _answer := -1.0                  # time into the house's own answer, or -1
var _played := 0
var _marks: Array[bool] = []         # the gaps shown on the lintel just now
var _shown := 0.0
var _strike := StrikeSpot.new()
var _shape: CollisionShape2D
var _swing := 0.0
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.position = Vector2(0, -size.y * 0.5)
	add_child(_shape)
	if is_saved():
		lift = 1.0
		_shape.disabled = true

func is_saved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func knocker() -> Vector2:
	return Vector2(-size.x * 0.5 - 2.0, -40.0)

func _physics_process(delta: float) -> void:
	_clock += delta
	_swing = move_toward(_swing, 0.0, delta * 4.0)
	_shown = move_toward(_shown, 0.0, delta * 0.25)
	if not is_saved() and _answer < 0.0:
		if _strike.struck(city.wanderer, [global_position + knocker()], 22.0) == 0:
			_knock()
	# the house answers a moment after he stops knocking
	if not is_saved() and _answer < 0.0 and not knocks.is_empty() and _clock - knocks[-1] > 1.8:
		_judge()
	if _answer >= 0.0:
		_answer += delta
		var times := [0.0]
		for g in PATTERN:
			times.append(times[-1] + (ANSWER_GAP[1] if g else ANSWER_GAP[0]))
		while _played < times.size() and _answer >= times[_played] + 0.6:
			Sound.play(&"tap", global_position + Vector2(10, -100), 0.02, 0.0)
			_swing = 1.0
			_played += 1
		if _played >= times.size():
			_answer = -1.0
			_marks.assign(PATTERN)
			_shown = 1.0
	if is_saved():
		lift = move_toward(lift, 1.0, delta * 1.5)
		if lift > 0.6:
			_shape.disabled = true
	var w := city.wanderer
	if is_saved() and lift > 0.6 and w.global_position.x > global_position.x + 40.0:
		passed.emit()
	if OnScreen.near(self, 800.0):
		queue_redraw()

func _knock() -> void:
	knocks.append(_clock)
	_swing = 1.0
	Sound.play(&"tap", global_position + knocker(), 0.05, 2.0)
	_marks.clear()
	for i in range(1, knocks.size()):
		_marks.append(knocks[i] - knocks[i - 1] > (SHORT.y + LONG.x) * 0.5)
	_shown = 1.0

## his knocks are done: right, and the door opens; otherwise the house knocks its own way back
func _judge() -> void:
	var ok := knocks.size() == PATTERN.size() + 1
	if ok:
		for i in PATTERN.size():
			var g := knocks[i + 1] - knocks[i]
			var want: Vector2 = LONG if PATTERN[i] else SHORT
			ok = ok and g >= want.x and g <= want.y
	knocks.clear()
	if ok:
		ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
		Sound.play(&"gate", global_position, 0.05, -2.0)
		Sound.play(&"reveal", global_position + Vector2(0, -100))
	else:
		_answer = 0.0
		_played = 0

func _draw() -> void:
	# the door rises into the house front
	var h := size.y * (1.0 - lift)
	draw_rect(Rect2(-size.x * 0.5 - 6, -size.y - 6, size.x + 12, 6), IRON)
	if h > 1.0:
		draw_rect(Rect2(-size.x * 0.5, -size.y, size.x, h), WOOD)
		for k in 2:
			draw_line(Vector2(-size.x * 0.5 + 8 + k * 8, -size.y), Vector2(-size.x * 0.5 + 8 + k * 8, -size.y + h), WOOD.darkened(0.35), 1.5)
		# the knocker: a brass ring on a plate, swinging when it is struck
		var p := knocker()
		draw_rect(Rect2(p + Vector2(-5, -10), Vector2(10, 12)), BRASS.darkened(0.3))
		var ring := p + Vector2(sin(_swing * 6.0) * 4.0 * _swing, 6)
		draw_arc(ring, 7.0, 0, TAU, 16, BRASS, 2.5, true)
	# the lintel: the last knocks, a dot for a short gap and a dash for a long one
	var y := -size.y - 18.0
	var marks: Array[bool] = _marks.duplicate()
	if city.hinting(QUARTER) and not is_saved():
		marks.assign(PATTERN)
	var a := maxf(_shown, 0.6 if city.hinting(QUARTER) else 0.0)
	for i in marks.size():
		var x := -size.x * 0.5 + 2.0 + i * 12.0
		if marks[i]:
			draw_line(Vector2(x - 4, y), Vector2(x + 5, y), Color(FROST, a), 2.5, true)
		else:
			draw_circle(Vector2(x, y), 2.2, Color(FROST, a))
	if _answer >= 0.0:
		SoftGlow.paint(self, Vector2(0, -100), 70.0, Color(1.0, 0.75, 0.42, 0.12))
