class_name Interactable
extends Node2D
## Anything the Wanderer can use with the interact button. The world's Interactor picks the nearest one
## in reach, highlights it and shows its prompt on the button. Nothing happens on touch alone.

signal used(by: Node)

@export var prompt := "تفاعل"
@export var reach := 60.0
@export var reach_up := 70.0
@export var footing := false      ## within reach only of someone standing, not in passing

var enabled := true
var highlighted := false:
	set(v):
		if v != highlighted:
			highlighted = v
			queue_redraw()

func _enter_tree() -> void:
	add_to_group("interactable")

func in_reach(pos: Vector2) -> bool:
	if not enabled or absf(pos.x - global_position.x) >= reach or absf(pos.y - global_position.y) >= reach_up:
		return false
	return not footing or (get_tree().get_first_node_in_group("wanderer") as Wanderer).is_on_floor()

func use(by: Node) -> void:
	used.emit(by)
