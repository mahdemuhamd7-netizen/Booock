class_name TowerLock
extends Node2D
## The lock on the tower's last stair: three dials, each under a sign (a moon, a sun, a star). Each dial is
## a clock face with one hand that moves an hour each time it is turned. The right hours are written in the
## city itself: three old street clocks, each under the same sign, stand stopped at their own hour
## (ClueClock). Set every dial to the hour of its sign and the lock gives. Solvable by shape alone.

const KEY := "clock_lock"
const CODE := {"moon": 4, "sun": 8, "star": 11}
const ORDER := ["star", "moon", "sun"]      # the dials from left to right
const GAP := 90.0
const HINT_AFTER := 360.0    # six minutes by the lock before the right hours show, faintly
const FROST := Color(0.72, 0.84, 0.95)

class LockDial extends Interactable:
	var sign := "moon"
	var hour := 12
	func _ready() -> void:
		prompt = "أدر"
		reach = 40.0
	func use(by: Node) -> void:
		hour = hour % 12 + 1
		Sound.play(&"tap", global_position, 0.03)
		used.emit(by)

var dials: Array[LockDial] = []
var waited := 0.0
var _t := 0.0
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	for i in ORDER.size():
		var d := LockDial.new()
		d.sign = ORDER[i]
		d.position = Vector2(i * GAP, 0)
		d.used.connect(func(_by): _check())
		add_child(d)
		dials.append(d)
	if is_open():
		for d in dials:
			d.hour = CODE[d.sign]
			d.enabled = false

func is_open() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func _check() -> void:
	if is_open():
		return
	for d in dials:
		if d.hour != CODE[d.sign]:
			return
	ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
	Sound.play(&"reveal", global_position)
	for d in dials:
		d.enabled = false
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(global_position + Vector2(GAP, -70), 120.0, Fx.GOLD)

func _process(delta: float) -> void:
	_t += delta
	if not is_open() and absf(city.wanderer.global_position.x - (global_position.x + GAP)) < 260.0:
		waited += delta
	if OnScreen.near(self, 700.0):
		queue_redraw()

func _draw() -> void:
	var stone := Color(0.15, 0.115, 0.1)
	draw_rect(Rect2(-50, -150, GAP * 2.0 + 100.0, 12), stone.lightened(0.05))
	for d in dials:
		var c := d.position + Vector2(0, -70)
		draw_rect(Rect2(d.position.x - 5, -40, 10, 40), stone.lightened(0.08))
		var lit := is_open() or d.highlighted
		if lit:
			SoftGlow.paint(self, c, 50.0, Color(1.0, 0.75, 0.42, 0.25))
		sign_at(self, d.sign, c + Vector2(0, -46), 11.0, StoppedClocks.BRONZE)
		draw_circle(c, 24.0, StoppedClocks.BRONZE.darkened(0.45))
		draw_circle(c, 21.0, Color(0.08, 0.07, 0.06))
		for k in 12:
			var a := k * TAU / 12.0
			draw_line(c + Vector2(cos(a), sin(a)) * 18.0, c + Vector2(cos(a), sin(a)) * 15.0, StoppedClocks.BRONZE, 1.5)
		if waited > HINT_AFTER and not is_open():   # stuck: the right hour shows faintly
			var ga := float(CODE[d.sign]) / 12.0 * TAU - PI * 0.5
			draw_line(c, c + Vector2(cos(ga), sin(ga)) * 15.0, Color(FROST, 0.3 + 0.2 * sin(_t * 3.0)), 3.0)
		var ha := float(d.hour) / 12.0 * TAU - PI * 0.5
		draw_line(c, c + Vector2(cos(ha), sin(ha)) * 15.0, StoppedClocks.BRONZE.lightened(0.2), 3.0)
		draw_circle(c, 3.0, StoppedClocks.BRONZE)

## The three signs, drawn so they differ by shape alone.
static func sign_at(on: CanvasItem, sign: String, c: Vector2, r: float, col: Color) -> void:
	match sign:
		"moon":
			on.draw_circle(c, r, col)
			on.draw_circle(c + Vector2(r * 0.45, -r * 0.2), r * 0.85, Color(0.08, 0.07, 0.06))
		"sun":
			on.draw_circle(c, r * 0.55, col)
			for k in 8:
				var a := k * TAU / 8.0
				on.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.75, c + Vector2(cos(a), sin(a)) * r * 1.15, col, 2.0)
		_:
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI * 0.5 + k * TAU / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
			on.draw_colored_polygon(pts, col)
