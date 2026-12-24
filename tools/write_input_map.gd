extends SceneTree
## One-off: writes the game's actions into project.godot's Input Map.
func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e
func _initialize() -> void:
	var map := {
		"move_left": [KEY_LEFT, KEY_A], "move_right": [KEY_RIGHT, KEY_D],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE], "interact": [KEY_E, KEY_ENTER],
		"dash": [KEY_SHIFT, KEY_K], "attack": [KEY_J, KEY_X],
	}
	for a in map:
		var evs := []
		for k in map[a]:
			evs.append(_key(k))
		ProjectSettings.set_setting("input/" + a, {"deadzone": 0.2, "events": evs})
	ProjectSettings.save()
	quit()
