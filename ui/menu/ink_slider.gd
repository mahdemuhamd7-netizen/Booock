class_name InkSlider
extends Control
## A slider that fills the way the words beside it are read: from the right in Arabic, from the left in English.

signal changed(value: float)

var value := 1.0
var from := 0.0
var to := 1.0
var _held := false

static func make(low: float, high: float, now: float, action: Callable) -> InkSlider:
	var s := InkSlider.new()
	s.from = low
	s.to = high
	s.value = now
	s.changed.connect(action)
	return s

func _init() -> void:
	custom_minimum_size = Vector2(360, 62)
	focus_mode = Control.FOCUS_ALL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func set_value(v: float) -> void:
	v = clampf(snappedf(v, (to - from) / 20.0), from, to)
	if not is_equal_approx(v, value):
		value = v
		changed.emit(v)
		queue_redraw()

func _track() -> Vector2:   # where the line starts and ends; the number sits beyond its end
	return Vector2(size.x - 14.0, 78.0) if Lang.arabic() else Vector2(14.0, size.x - 78.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
		if _held:
			grab_focus()
		else:
			Sound.play(&"ink", null, 0.05, 10.0)
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and _held:
		var t := _track()
		set_value(lerpf(from, to, clampf((event.position.x - t.x) / (t.y - t.x), 0.0, 1.0)))
		accept_event()
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
		var more := event.is_action_pressed("ui_left", true) == Lang.arabic()
		set_value(value + (to - from) / (10.0 if more else -10.0))
		Sound.play(&"ink", null, 0.05, 6.0)
		accept_event()

func _draw() -> void:
	var t := _track()
	var y := size.y * 0.5
	var x := lerpf(t.x, t.y, inverse_lerp(from, to, value))
	draw_line(Vector2(t.x, y), Vector2(t.y, y), Color(Ink.PAPER, 0.28), 2.0, true)
	draw_line(Vector2(t.x, y), Vector2(x, y), Ink.GOLD, 5.0, true)
	if has_focus() or _held:
		SoftGlow.paint(self, Vector2(x, y), 34.0, Color(Ink.GOLD, 0.6))
	Ink.diamond(self, Vector2(x, y), 13.0, Ink.PAPER)
	Ink.diamond(self, Vector2(x, y), 7.0, Ink.INK)
	draw_string(Ink.regular(), Vector2(0.0 if Lang.arabic() else size.x - 66.0, y + 8), tr("%d٪") % roundi(value * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 66, 24, Color(Ink.PAPER, 0.9))
