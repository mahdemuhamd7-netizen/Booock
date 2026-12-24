class_name TowerBell
extends Interactable
## One of three bells on the tower's bell floor. Under each hangs the face of one moment the town keeps
## repeating. It is silent until that moment has been noticed in the town. The world keeps the order.

signal rang(bell: TowerBell)

const BRONZE := Color(0.55, 0.42, 0.26)
const FROST := Color(0.72, 0.84, 0.95)
@export var moment := "moment_1"
@export var hour := 11
@export var minute := 52
var lit := false        # its moment has been noticed
var sounding := false   # rung in this round of the order
var _swing := 0.0
var _v := 0.0

func _ready() -> void:
	prompt = "اقرع الجرس"
	reach = 40.0
	reach_up = 80.0

func use(by: Node) -> void:
	_v += 3.0
	rang.emit(self)
	used.emit(by)

func _process(delta: float) -> void:
	# a swing that dies away
	_v += -_swing * 30.0 * delta - _v * 2.0 * delta
	_swing += _v * delta
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	var top := Vector2(0, -150)
	var a := _swing * 0.35
	var d := Vector2(sin(a), cos(a))
	var c := top + d * 50.0
	draw_line(top, c, Color(0.2, 0.2, 0.24), 2.0)
	var col := BRONZE if lit else BRONZE.darkened(0.6).lerp(Color(0.2, 0.2, 0.24), 0.5)
	if sounding:
		draw_circle(c + d * 14.0, 40.0, Color(FROST, 0.1))
	var side := Vector2(d.y, -d.x)
	var bell := PackedVector2Array([c - side * 9.0, c + side * 9.0, c + side * 21.0 + d * 34.0, c - side * 21.0 + d * 34.0])
	draw_colored_polygon(bell, col)
	draw_line(bell[1], bell[2], col.lightened(0.3), 1.5)
	draw_circle(c + d * 36.0, 4.0, col.darkened(0.3))
	# the moment's face, on a plate beneath
	var p := Vector2(0, -30)
	draw_rect(Rect2(p + Vector2(-18, -18), Vector2(36, 36)), Color(0.09, 0.09, 0.12))
	var rim := FROST if lit else Color(0.35, 0.37, 0.43)
	ClockFace.draw_on(self, p, 15.0, rim, Color(0.07, 0.075, 0.1), hour, minute)
	if highlighted:
		draw_rect(Rect2(p + Vector2(-20, -20), Vector2(40, 40)), Color(rim, 0.5), false, 1.5)
