extends Node
## Main Scene: the game's entry point. Holds the current world; the Scene Manager swaps it.

@onready var world: Node = $World

func _ready() -> void:
	SceneManager.set_host(world)
	SceneManager.goto(GameManager.FIRST_WORLD, false)
