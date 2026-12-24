extends Node
## Settings: what the player prefers, kept in its own file so starting the story again never touches it.

const FILE := "user://settings.cfg"
const DEFAULTS := {"master": 1.0, "effects": 1.0, "ambience": 1.0, "shake": true, "button_size": 1.0, "button_strength": 1.0}
const BUSES := {"master": &"Master", "effects": &"SFX", "ambience": &"Ambience"}

var values := DEFAULTS.duplicate()
var _base := {}   # each bus's own level in the mix; the player's choice is taken from there

func _ready() -> void:
	for key in BUSES:
		_base[key] = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(BUSES[key]))
	var f := ConfigFile.new()
	if f.load(FILE) == OK:
		for key in DEFAULTS:
			var v: Variant = f.get_value("settings", key, DEFAULTS[key])
			if typeof(v) == typeof(DEFAULTS[key]):
				values[key] = v
	apply()

func change(key: String, value: Variant) -> void:
	values[key] = value
	apply()

func restore() -> void:
	values = DEFAULTS.duplicate()
	apply()
	store()

func store() -> void:
	var f := ConfigFile.new()
	for key in values:
		f.set_value("settings", key, values[key])
	if f.save(FILE) != OK:
		push_warning("settings could not be saved")

func apply() -> void:
	for key in BUSES:
		var bus := AudioServer.get_bus_index(BUSES[key])
		var v := clampf(values[key], 0.0, 1.0)
		AudioServer.set_bus_mute(bus, v <= 0.0)
		if v > 0.0:
			AudioServer.set_bus_volume_linear(bus, _base[key] * v * v)   # squared: the ear hears it as even steps
	Fx.shake_on = values.shake
	TouchControls.size_by = clampf(values.button_size, 0.7, 1.3)
	TouchControls.strength = clampf(values.button_strength, 0.2, 1.0)
