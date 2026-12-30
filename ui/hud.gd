extends Control
## The name of the place, laid down by one stroke of the brush and gone again after a while. A finished book is told
## in the middle of the view, with how many are finished now.

const HOLD := 5.0
var _t := 0.0
var _held := 0.0           # while something is told that a place's name may not cover
var _place := ""           # the name before it, and the one asked for meanwhile
var _next := ""
var _done := 99.0          # since a book was finished
@onready var title: Label = $Title

## Told in the same ribbon, and kept there though the book names its place again every frame.
func tell(t: String) -> void:
	if _held <= 0.0:
		_place = title.text
		_next = _place
	title.text = t
	_t = 0.0
	_held = HOLD + 1.4

func show_title(t: String) -> void:
	if _held > 0.0 and t != "اكتمل الكتاب":
		_next = t
	elif title.text != t:
		_held = 0.0
		title.text = t
		_t = 0.0
		if t == "اكتمل الكتاب":
			_done = 0.0
			Sound.finished()

func _process(delta: float) -> void:
	if _held > 0.0:
		_held -= delta
		if _held <= 0.0:           # a place he came to meanwhile is named now; the one he never left is not named again
			title.text = _next
			_t = 0.0 if _next != _place else 99.0
	if _t > HOLD + 1.5 and _done > HOLD + 1.5:
		return
	_t += delta
	_done += delta
	position.x = Settings.safe_insets().x      # clear of a notch on the left
	title.modulate.a = _seen(_t) * float(_done > HOLD + 1.5)
	queue_redraw()

func _seen(t: float) -> float:
	return clampf(t / 0.8, 0.0, 1.0) * clampf((HOLD + 1.4 - t) / 1.4, 0.0, 1.0)

func _draw() -> void:
	if _done < HOLD + 1.5:
		_finished(_seen(_done))
	elif _t < HOLD + 1.5:
		_ribbon(Rect2(title.position + Vector2(-26, 2), Vector2(title.get_minimum_size().x + 52, 42)), _t, _seen(_t))

func _ribbon(r: Rect2, t: float, a: float) -> void:
	Ink.stroke(self, r, ease(clampf(t / 0.6, 0.0, 1.0), 0.35), Color(Ink.INK, 0.94 * a), Color(Ink.GOLD, 0.9 * a), 7)

func _finished(a: float) -> void:
	var mid := get_viewport_rect().size.x * 0.5 - position.x
	_ribbon(Rect2(mid - 250, 96, 500, 84), _done, a)
	var count := tr("%d من %d") % [Journal.finished(), 18]
	for l in [[Ink.bold(), tr("اكتمل الكتاب"), 154.0, 44, Ink.GOLD], [Ink.regular(), count, 218.0, 28, Ink.PAPER]]:
		draw_string_outline(l[0], Vector2(mid - 300, l[2]), l[1], HORIZONTAL_ALIGNMENT_CENTER, 600, l[3], 8, Color(0, 0, 0, 0.6 * a), TextServer.JUSTIFICATION_NONE, Lang.direction())
		draw_string(l[0], Vector2(mid - 300, l[2]), l[1], HORIZONTAL_ALIGNMENT_CENTER, 600, l[3], Color(l[4], a), TextServer.JUSTIFICATION_NONE, Lang.direction())
