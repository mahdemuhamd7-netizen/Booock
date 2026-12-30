extends Control
## Minimal top-left HUD: the name of the place, fading in and then resting quietly.

var _t := 0.0
var _shade := 0.0
@onready var title: Label = $Title
@onready var line: ColorRect = $Line

func show_title(t: String) -> void:
	if title.text != t:
		title.text = t
		if t == "اكتمل الكتاب":
			Sound.finished()
		_t = 0.0

func _process(delta: float) -> void:
	_t += delta
	position.x = Settings.safe_insets().x      # clear of a notch on the left
	var a := clampf(_t / 1.5, 0.0, 1.0)
	if _t > 5.0:
		a = lerpf(1.0, 0.45, clampf((_t - 5.0) / 2.0, 0.0, 1.0))
	title.modulate.a = a
	line.modulate.a = a
	_shade = clampf(_t / 1.5, 0.0, 1.0)   # the shade stays when the name rests, so the faint name still reads
	queue_redraw()
	line.size.x = 170.0 * clampf(_t / 2.0, 0.0, 1.0)

## A soft dark shade behind the name, so it reads apart from the painted signs behind it.
func _draw() -> void:
	var w := title.get_minimum_size().x
	var mid := title.position + Vector2(w * 0.5, title.size.y * 0.5 + 6.0)
	var half := Vector2(w * 0.5 + 90.0, 54.0)
	for k in 2:   # twice over: one soft round light is too faint at its middle to hide a sign
		draw_texture_rect(SoftGlow.texture(), Rect2(mid - half, half * 2.0), false, Color(0, 0, 0, 0.75 * _shade))
