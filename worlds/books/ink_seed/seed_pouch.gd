class_name SeedPouch
extends CanvasLayer
## The seeds he has with him. Left and right go through them and the interact button plants; or a tap on a seed shows what it
## does, and a second one plants it.

signal chosen(law: int)          ## -1: none

const SIDE := 104.0
var laws: Array[int] = []
var at := 0
var _face := Control.new()
var _font: Font
var _close := Rect2()
var _wait := 0

func _init() -> void:
	layer = 20
	visible = false

func _ready() -> void:
	_font = load("res://resources/fonts/text_bold.tres")
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.draw.connect(_paint)
	_face.gui_input.connect(_tapped)
	add_child(_face)

func open(which: Array[int]) -> void:
	laws = which
	at = clampi(at, 0, maxi(0, laws.size() - 1))
	visible = true
	_wait = 3
	_face.queue_redraw()

func done(law: int) -> void:
	visible = false
	chosen.emit(law)

func _physics_process(_delta: float) -> void:
	if not visible:
		return
	_wait -= 1                            # the press that opened it is not the one that plants
	if _wait > 0:
		return
	var step := int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
	if step != 0 and not laws.is_empty():
		at = posmod(at + step, laws.size())
		_face.queue_redraw()
	elif Input.is_action_just_pressed("interact"):
		done(laws[at] if not laws.is_empty() else -1)
	elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("move_down"):
		done(-1)

func _tapped(event: InputEvent) -> void:
	var down: bool = (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed
	if not down:
		return
	_face.accept_event()
	for i in laws.size():
		if spot_of(i).has_point(event.position):
			if at == i:
				done(laws[i])
			at = i
			_face.queue_redraw()
			return
	if _close.has_point(event.position) or not _board().has_point(event.position):
		done(-1)

func _board() -> Rect2:
	var s := _face.size
	return Rect2(s.x * 0.5 - 470, s.y * 0.5 - 150, 940, 290)

func spot_of(i: int) -> Rect2:
	var b := _board()
	return Rect2(b.get_center().x + (i - laws.size() * 0.5) * (SIDE + 8.0) + 4.0, b.position.y + 62, SIDE, SIDE)

func _paint() -> void:
	var b := _board()
	_face.draw_rect(Rect2(Vector2.ZERO, _face.size), Color(0, 0, 0, 0.45))
	_face.draw_rect(b, Color(0.07, 0.08, 0.17, 0.97))
	_face.draw_rect(b, SeedRoom.GOLD_INK, false, 3.0)
	_close = Rect2(b.end.x - 62, b.position.y + 8, 52, 46)
	for d: float in [-1.0, 1.0]:
		var c := _close.get_center()
		_face.draw_line(c + Vector2(-10, -10 * d), c + Vector2(10, 10 * d), SeedRoom.GOLD_INK, 4.0, true)
	for i in laws.size():
		var r := spot_of(i)
		if i == at:
			_face.draw_rect(r, Color(SeedRoom.GOLD_INK, 0.22))
			_face.draw_rect(r, SeedRoom.GOLD_INK, false, 3.0)
		_face.draw_texture_rect(Painted.of(InkSeed.ART, "seed%d" % laws[i]), r.grow(-12.0), false)
	if laws.is_empty():
		_say("كل بذورك مزروعة.", b.position.y + 130, 26, Color.WHITE)
		return
	_say(SeedRoom.LAWS[laws[at]], b.position.y + 206, 27, SeedRoom.GOLD_INK)
	_say(SeedRoom.TELL[laws[at]], b.position.y + 248, 23, Color(0.94, 0.94, 1.0))

func _say(text: String, y: float, fs: int, col: Color) -> void:
	var s := tr(text)
	var b := _board()
	_face.draw_string(_font, Vector2(b.position.x + 20, y), s, HORIZONTAL_ALIGNMENT_CENTER, b.size.x - 40, Lang.fit(_font, s, fs, b.size.x - 40), col, TextServer.JUSTIFICATION_NONE, Lang.direction())
