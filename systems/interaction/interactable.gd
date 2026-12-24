class_name Interactable
extends Node2D
## Anything the Wanderer can use with the interact button. The world's Interactor picks the nearest one
## in reach, highlights it and shows its prompt on the button. Nothing happens on touch alone.

signal used(by: Node)

@export var prompt := "تفاعل"
@export var reach := 60.0
@export var reach_up := 70.0

var enabled := true
var highlighted := false:
	set(v):
		if v != highlighted:
			highlighted = v
			queue_redraw()

func _enter_tree() -> void:
	add_to_group("interactable")

func in_reach(pos: Vector2) -> bool:
	return enabled and absf(pos.x - global_position.x) < reach and absf(pos.y - global_position.y) < reach_up

func use(by: Node) -> void:
	used.emit(by)
