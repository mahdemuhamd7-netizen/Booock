class_name TimeSwitch
extends Interactable
## A crank that starts and stops one of the town's machines. While it runs its `clock` moves on and every
## part tied to it moves by that clock; stopped, they all hold exactly where they are.

signal toggled(running: bool)

const BRASS := Color(0.66, 0.54, 0.36)
const FROST := Color(0.72, 0.84, 0.95)
@export var running := false
var clock := 0.0
var _turn := 0.0

func _ready() -> void:
	reach = 46.0
	_name_it()

func _name_it() -> void:
	prompt = "أوقف الآلة" if running else "شغّل الآلة"

func use(by: Node) -> void:
	running = not running
	_name_it()
	Sound.play(&"lever", global_position)
	toggled.emit(running)
	used.emit(by)

func _physics_process(delta: float) -> void:
	if running and AbilityManager.time_runs():
		clock += delta
		_turn += delta * 2.4
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	# a stone post with a wheel on its face and a crank
	draw_rect(Rect2(-12, -64, 24, 64), Color(0.12, 0.13, 0.17))
	draw_rect(Rect2(-14, -68, 28, 6), Color(0.2, 0.22, 0.28))
	var c := Vector2(0, -40)
	var teeth := 8
	var pts := PackedVector2Array()
	for k in teeth * 4:
		var a := _turn + k * TAU / (teeth * 4)
		pts.append(c + Vector2(cos(a), sin(a)) * (15.0 if (k % 4) < 2 else 12.0))
	draw_colored_polygon(pts, BRASS.darkened(0.25) if highlighted else BRASS.darkened(0.45))
	draw_circle(c, 5.0, BRASS)
	var h := c + Vector2(cos(_turn), sin(_turn)) * 13.0
	draw_line(c, h, BRASS.lightened(0.2), 3.0)
	draw_circle(h, 3.5, BRASS.lightened(0.3))
	# a small eye that shows whether the machine runs
	var eye := FROST if running else Color(0.3, 0.32, 0.38)
	if running:
		draw_circle(Vector2(0, -58), 9.0, Color(FROST, 0.12))
	draw_circle(Vector2(0, -58), 3.5, eye)
