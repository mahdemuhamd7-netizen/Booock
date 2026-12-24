extends Control
## Minimal top-left HUD: the name of the place, fading in and then resting quietly.

var _t := 0.0
@onready var title: Label = $Title
@onready var line: ColorRect = $Line

func show_title(t: String) -> void:
	if title.text != t:
		title.text = t
		_t = 0.0

func _process(delta: float) -> void:
	_t += delta
	var a := clampf(_t / 1.5, 0.0, 1.0)
	if _t > 5.0:
		a = lerpf(1.0, 0.45, clampf((_t - 5.0) / 2.0, 0.0, 1.0))
	modulate.a = a
	line.size.x = 170.0 * clampf(_t / 2.0, 0.0, 1.0)
