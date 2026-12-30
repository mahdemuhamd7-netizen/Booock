class_name Interactor
extends Node
## Lives in every world. Finds the interactable nearest the Wanderer, shows its prompt, uses it on press.

@export var wanderer_path: NodePath
@export var touch_path: NodePath

var current: Interactable
var _prompt := ""
var blocked := false   # set while a panel or talk is open

@onready var wanderer: Wanderer = get_node(wanderer_path)
@onready var touch: TouchControls = get_node(touch_path)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(current) and touch._talk_shown:   # it was taken and freed: drop its prompt
		current = null
		touch.set_interact("")
	var best: Interactable = null
	if not blocked and not wanderer.frozen and not WorldManager.busy:
		var best_d := INF
		for n in get_tree().get_nodes_in_group("interactable"):
			var it := n as Interactable
			if it and it.in_reach(wanderer.global_position):
				var d := it.global_position.distance_to(wanderer.global_position)
				if d < best_d:
					best = it
					best_d = d
	# the same thing can offer something else once used: a peg he hung a piece on is one to take from
	if best != current or (current and current.prompt != _prompt):
		if current and is_instance_valid(current):
			current.highlighted = false
		current = best
		if current:
			current.highlighted = true
		_prompt = current.prompt if current else ""
		touch.set_interact(_prompt)
	if current and Input.is_action_just_pressed("interact"):
		current.use(wanderer)
