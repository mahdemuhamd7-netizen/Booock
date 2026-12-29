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
	draw_texture_rect_region(Painted.city("stone"), Rect2(-12, -64, 24, 64), Rect2(60, 60, 48, 128), Painted.DUSK.lightened(0.15))
	draw_rect(Rect2(-14, -68, 28, 6), Color(0.2, 0.22, 0.28))
	var c := Vector2(0, -40)
	draw_set_transform(c, _turn)
	Painted.mid(self, Painted.city("gear"), Vector2.ZERO, 34.0, Color(1.2, 1.15, 1.05) if highlighted else Color(0.85, 0.85, 0.85))
	draw_set_transform(Vector2.ZERO)
	draw_circle(c, 5.0, BRASS)
	var h := c + Vector2(cos(_turn), sin(_turn)) * 13.0
	draw_line(c, h, BRASS.lightened(0.2), 3.0)
	draw_circle(h, 3.5, BRASS.lightened(0.3))
	# a small eye that shows whether the machine runs
	var eye := FROST if running else Color(0.3, 0.32, 0.38)
	if running:
		draw_circle(Vector2(0, -58), 9.0, Color(FROST, 0.12))
	draw_circle(Vector2(0, -58), 3.5, eye)
