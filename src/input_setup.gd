extends Node
## Defines the game's actions at start-up so the touch buttons, keyboard and tests share them.

const KEYS := {
	"move_left": [KEY_LEFT, KEY_A],
	"move_right": [KEY_RIGHT, KEY_D],
	"jump": [KEY_SPACE, KEY_W, KEY_UP],
	"interact": [KEY_E, KEY_ENTER],
}

func _enter_tree() -> void:
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
