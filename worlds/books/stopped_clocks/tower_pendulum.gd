class_name TowerPendulum
extends Node2D
## The tower clock's pendulum, swinging the hall's height. Its bob can be slashed down onto like a frozen
## bird, but it never waits under a jump. Held at the right point of its swing, beside the ledge, it is
## a step up to the gallery. Once he stands on the gallery the pendulum stays at that point.

const KEY := "pendulum"
const QUARTER := 8
const LENGTH := 440.0
const SWING := 0.75          # radians either side
const PERIOD := 1.6
const REST := 0.421          # the angle that puts the bob under a jump from the ledge
const GALLERY := Rect2(240, 316, 120, 4)   # its top, from the pivot
const BRASS := Color(0.86, 0.66, 0.36)
const IRON := Color(0.15, 0.13, 0.12)

var clock := 0.0
var angle := 0.0
var _bob := PogoTarget.new()
var _last := 0.0
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	_bob.radius = 22.0
	add_child(_bob)
	_bob.visible = false        # this node draws the bob itself; the target only takes the slash
	if solved():
		angle = REST
	else:
		clock = asin(REST / SWING) / TAU * PERIOD     # starts passing the right point, so it is seen there
	_place()

func solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func bob_at(a: float) -> Vector2:
	return Vector2(sin(a), cos(a)) * LENGTH

func _place() -> void:
	_bob.position = bob_at(angle)

func _physics_process(delta: float) -> void:
	if not solved():
		if AbilityManager.time_runs():
			clock += delta
		angle = SWING * sin(clock / PERIOD * TAU)
		var s := signf(cos(clock / PERIOD * TAU))
		if s != _last and _last != 0.0:     # the tick at each end of the swing
			Sound.play(&"tap", global_position + bob_at(angle), 0.0, -8.0, 900.0)
		_last = s
	_place()
	var w := city.wanderer
	var local := w.global_position - global_position
	if not solved() and w.is_on_floor() and local.y < GALLERY.position.y + 2.0 and local.x > GALLERY.position.x and local.x < GALLERY.end.x:
		ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
		Sound.play(&"reveal", global_position + bob_at(angle))
	if OnScreen.near(self, 900.0, Vector2(0, 300)):
		queue_redraw()

func _draw() -> void:
	# the housing it hangs from, with a slow escapement wheel
	draw_rect(Rect2(-40, -40, 80, 44), IRON)
	draw_rect(Rect2(-40, 0, 80, 4), BRASS.darkened(0.4))
	var esc := clock * TAU / PERIOD * 0.25
	for k in 8:
		draw_line(Vector2(0, -16), Vector2(0, -16) + Vector2.from_angle(esc + k * TAU / 8.0) * 18.0, BRASS.darkened(0.2), 2.0)
	draw_circle(Vector2(0, -16), 5.0, BRASS)
	if city.hinting(QUARTER):
		draw_arc(bob_at(REST), 30.0, 0, TAU, 24, Color(BRASS, 0.3), 2.0, true)
	var b := bob_at(angle)
	# rod: two iron bars, and the bob, a brass disc with a ring cut in it
	draw_line(Vector2.ZERO, b, IRON.lightened(0.15), 5.0, true)
	draw_line(Vector2.ZERO, b, BRASS.darkened(0.5), 1.5, true)
	SoftGlow.paint(self, b, 60.0 + _bob._ring * 30.0, Color(1.0, 0.75, 0.42, 0.18 + 0.35 * _bob._ring))
	draw_circle(b, 26.0, BRASS.darkened(0.35))
	draw_circle(b, 26.0, BRASS, false, 3.0, true)
	draw_arc(b, 15.0, 0, TAU, 20, BRASS.lightened(0.2), 1.5, true)
	draw_circle(b + Vector2(-8, -8), 4.0, Color(1, 0.95, 0.8, 0.5))
	if not AbilityManager.time_runs() and not solved():
		draw_arc(b, 32.0, 0, TAU, 24, Color(0.72, 0.84, 0.95, 0.6), 1.5, true)
