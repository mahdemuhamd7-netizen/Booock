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
	draw_set_transform(Vector2.ZERO, (_switch.clock if _switch else 0.0) * speed * TAU / float(teeth) + float(teeth) * 0.3)
	Painted.mid(self, Painted.city("gear"), Vector2.ZERO, radius * 2.0, Color(0.72, 0.72, 0.76))
	draw_set_transform(Vector2.ZERO)
