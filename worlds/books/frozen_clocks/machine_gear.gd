class_name MachineGear
extends Node2D
## A gear of the town's machinery that turns only while its TimeSwitch runs, so the player can see at a
## glance which machine is going. Without a switch it never moves.

@export var switch_path: NodePath
@export var radius := 40.0
@export var teeth := 10
@export var speed := 0.8          # turns per second while running; negative turns the other way
@export var colour := Color(0.42, 0.35, 0.25)
var _switch: TimeSwitch

func _ready() -> void:
	if _switch == null:
		_switch = get_node_or_null(switch_path) as TimeSwitch

func _process(_delta: float) -> void:
	if _switch and _switch.running and OnScreen.near(self, 600.0):
		queue_redraw()

func _draw() -> void:
	var turn := (_switch.clock if _switch else 0.0) * speed * TAU / float(teeth) + float(teeth) * 0.3
	var pts := PackedVector2Array()
	for k in teeth * 4:
		var a := turn + k * TAU / (teeth * 4)
		pts.append(Vector2(cos(a), sin(a)) * (radius if (k % 4) < 2 else radius * 0.84))
	draw_colored_polygon(pts, colour)
	draw_circle(Vector2.ZERO, radius * 0.55, colour.darkened(0.35))
	for k in 4:
		var a := turn + k * TAU / 4.0
		draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * radius * 0.55, colour, maxf(2.0, radius * 0.08))
	draw_circle(Vector2.ZERO, radius * 0.16, colour.lightened(0.25))
