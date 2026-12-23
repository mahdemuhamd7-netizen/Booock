extends Node
## Game Manager: what the game remembers while it runs (where the Wanderer is, what has happened).
## Saving to disk comes in a later stage.

signal flag_changed(flag: String, value: bool)

const FIRST_WORLD := "res://worlds/library_heart/library_heart.tscn"

var current_world := ""
var _flags := {}

func set_flag(flag: String, value := true) -> void:
	if _flags.get(flag, false) != value:
		_flags[flag] = value
		flag_changed.emit(flag, value)

func has_flag(flag: String) -> bool:
	return _flags.get(flag, false)

func set_paused(on: bool) -> void:
	get_tree().paused = on
