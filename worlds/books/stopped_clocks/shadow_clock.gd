class_name ShadowClock
extends Node2D
## The court's clock has lost its hands, but the shadow it throws on the sunlit wall still has them. A shadow
## shows a thing turned round, though: the hands in it read backwards, as the bronze bird on the clock's
## right shows by sitting on the left of its shadow. The two wheels turn a new pair; when they show the
## true time, not the shadow's, and rest there, the court wakes.

signal solved

const KEY := "clock_shadow"
const HOUR := 4              # the time in the shadow: ten past four
const MINUTE := 2            # in fives, like the marks on the face
const RADIUS := 105.0
const REST := 0.8            # seconds the hands must stay right, so passing over the answer is not enough

@export var wall := Vector2(430, 40)     # the shadow's centre on the wall, from the clock's

var hour := -1               # marks from twelve; -1: no hand yet
var minute := -1
var _rest := 0.0
var _turn := Vector2.ZERO    # the hands as drawn, easing after the wheels
var _t := 0.0
var _run := 0.0             # minutes gone since the clock was put right
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if is_solved():
		hour = HOUR
		minute = MINUTE
		_turn = Vector2(HOUR, MINUTE)

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func turn(which: String) -> void:
	if is_solved():
		return
	if which == "hour":
		hour += 1
	else:
		minute += 1
	_rest = 0.0
	Sound.play(&"tap", global_position)

func _physics_process(delta: float) -> void:
	_t += delta
	_turn = _turn.lerp(Vector2(maxi(hour, 0), maxi(minute, 0)), 1.0 - exp(-delta * 12.0))
	if is_solved():
		_run += delta / 60.0
	elif hour >= 0 and minute >= 0 and hour % 12 == HOUR and minute % 12 == MINUTE:
		_rest += delta
		if _rest >= REST:
			_solve()
	if OnScreen.near(self, 900.0):
		queue_redraw()

func _solve() -> void:
	ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
	Sound.play(&"reveal", null, 0.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(global_position, RADIUS * 1.6)
		fx.flash(global_position, 260.0, Fx.GOLD, 0.8)
		fx.shake(3.0)
	solved.emit()

func _draw() -> void:
	# the sunlit wall, and the shadow lying aslant on it; when time moves the shadow slides away
	var awake: float = city.awake[1]
	var lit := Rect2(wall - Vector2(190, 165), Vector2(380, 425))
	Painted.tile(self, Painted.city("brick"), lit, Color(0.9, 0.74, 0.62))
	draw_colored_polygon(PackedVector2Array([lit.position + Vector2(30, 0), lit.position + Vector2(380, 0), lit.end, lit.position + Vector2(0, 425)]), Color(1.0, 0.72, 0.42, 0.5))
	if awake < 1.0:
		# the shadow is the clock seen from behind: mirrored, so it reads backwards
		draw_set_transform_matrix(Transform2D(Vector2(-1.0, 0.0), Vector2(-0.16, 1.0), wall + Vector2(70.0 * awake, 0)))
		var dark := Color(0.12, 0.07, 0.08, 0.85 * (1.0 - awake))
		draw_circle(Vector2.ZERO, RADIUS, Color(dark, dark.a * 0.35))
		draw_circle(Vector2.ZERO, RADIUS, dark, false, 9.0, true)
		draw_rect(Rect2(-9, RADIUS, 18, 260.0 - RADIUS), dark)
		for k in 12:
			var d := Vector2.from_angle(k * TAU / 12.0)
			draw_line(d * RADIUS * 0.88, d * RADIUS * (0.66 if k % 3 == 0 else 0.78), dark, 4.0)
		_hand(HOUR, 0.48, 11.0, dark)
		_hand(MINUTE, 0.74, 5.0, dark)
		_bird(dark)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	# the clock itself on its post; once right, it runs
	var post := Painted.city("street_clock")
	draw_texture_rect_region(post, Rect2(-26, RADIUS - 12.0, 52, 315.0 - RADIUS), Rect2(34, 215, 100, 331))
	SoftGlow.paint(self, Vector2.ZERO, RADIUS * 2.0, Color(1.0, 0.75, 0.42, 0.1 + 0.25 * awake))
	CityBackdrop.clock(self, Vector2.ZERO, RADIUS, -1.0, -1.0, StoppedClocks.BRONZE, Color(0.1, 0.075, 0.06))
	_bird(Color.WHITE)
	if hour >= 0:
		_hand(_turn.x + _run, 0.48, 10.0, Painted.INK)
	if minute >= 0:
		_hand(_turn.y + _run * 12.0, 0.74, 5.0, Painted.INK)
	draw_circle(Vector2.ZERO, 9.0, Painted.INK)

func _hand(mark: float, length: float, thick: float, colour: Color) -> void:
	draw_line(Vector2.ZERO, Vector2.from_angle(mark * TAU / 12.0 - PI * 0.5) * RADIUS * length, colour, thick, true)

## a small bronze bird perched on the rim at the clock's right shoulder; in the shadow it sits on the left
func _bird(col: Color) -> void:
	var p := Vector2.from_angle(-PI * 0.22) * RADIUS
	Painted.stand(self, Painted.city("bird"), p + Vector2(4, 8), 52.0, col, true)
