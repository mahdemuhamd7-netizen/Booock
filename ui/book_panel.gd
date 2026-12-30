class_name BookPanel
extends Control
## The panel that opens when the Wanderer uses a book: title, wing, a short description, and the choice
## to enter or step back. Entering happens only from the panel's button (or the interact key).

signal confirmed(book: BookData)
signal closed

const GOLD := Color(0.97, 0.74, 0.44)
const BOX := Vector2(780, 400)

var book: BookData
var _can_enter := false
var _at := "back"          # the choice the keys stand on
var _alpha := 0.0
var _open := false
var _font: Font
var _bold: Font

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_font = get_theme_default_font()
	_bold = load("res://resources/fonts/text_bold.tres")

func is_open() -> bool:
	return _open

func open(b: BookData) -> void:
	book = b
	_can_enter = BookManager.can_enter(b.id)
	_at = "enter" if _can_enter else "back"
	_open = true
	visible = true
	Sound.play(&"panel_open")

func close() -> void:
	if _open:
		_open = false
		Sound.play(&"panel_close")
		closed.emit()

func _box() -> Rect2:
	return Rect2((size - BOX) * 0.5, BOX)

## button centres, for the touch input and the demo
func button_rect(name: String) -> Rect2:
	var b := _box()
	var w := 260.0
	var y := b.end.y - 98.0
	if name == "enter":
		return Rect2(Vector2(b.end.x - 40 - w, y), Vector2(w, 68))
	return Rect2(Vector2(b.position.x + 40, y), Vector2(w, 68))

func _input(event: InputEvent) -> void:
	if not _open:
		return
	var tap: Vector2 = event.position if event is InputEventScreenTouch and event.pressed else Vector2(-1, -1)
	if tap.x >= 0.0:
		if _can_enter and button_rect("enter").has_point(tap):
			_confirm()
		elif button_rect("back").has_point(tap) or not _box().has_point(tap):
			close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		var to := "enter" if _can_enter and (event.is_action_pressed("ui_right") or event.is_action_pressed("move_right")) else "back"
		if to != _at:
			_at = to
			Sound.play(&"ink", null, 0.1, 6.0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if _at == "enter":
			_confirm()
		else:
			close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

func _confirm() -> void:
	_open = false
	confirmed.emit(book)

func _process(delta: float) -> void:
	_alpha = move_toward(_alpha, 1.0 if _open else 0.0, delta * 6.0)
	modulate.a = _alpha
	if _alpha <= 0.0 and not _open:
		visible = false
	queue_redraw()

func _status() -> String:
	if not BookManager.is_open(book):
		var w := BookManager.wing(book.wing_id)
		return "جناحه مختوم بعد" if w else "هذا الكتاب لم يُفتح بعد"
	if not book.has_world():
		return "عالم هذا الكتاب لم يُكتب بعد"
	var st := ProgressManager.book(book.id)
	if st.completed:
		return "أكملت هذا الكتاب"
	return "دخلته من قبل" if st.entered else "لم تدخله بعد"

func _text(pos: Vector2, s: String, font: Font, fs: int, col: Color, width: float) -> void:
	s = tr(s)
	draw_string(font, pos, s, Lang.start(), width, Lang.fit(font, s, fs, width), col, TextServer.JUSTIFICATION_NONE, Lang.direction())

func _draw() -> void:
	if book == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	var b := _box()
	Ink.frame(self, b, 1.0, Time.get_ticks_msec() * 0.001)
	# the book itself on the right, as it stands in the library
	var state := BookCover.state_of(book)
	BookCover.draw(self, book, Vector2(b.end.x - 112, b.position.y + 196), 150.0, state, 0.0, Time.get_ticks_msec() * 0.001)
	var tw := BOX.x - 270.0
	var tx := b.position.x + 50.0
	_text(Vector2(tx, b.position.y + 74), book.title, _bold, 40, GOLD, tw)
	var wing := BookManager.wing(book.wing_id)
	_text(Vector2(tx, b.position.y + 112), wing.display_name() if wing else "رف التجربة", _font, 25, Color(Ink.PAPER, 0.8), tw)
	var below := 0.0   # a description too long for one line takes two, and the status steps down under it
	var said := book.description
	var k := BookManager.catalogue_order().find(book)
	if k >= 0 and ProgressManager.book(book.id).completed:      # a finished book tells what was found in it
		said = DialogueLines.FOUND[k].text
	if said != "":
		var d := tr(said)
		if _font.get_string_size(d, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x <= tw:
			_text(Vector2(tx, b.position.y + 164), d, _font, 27, Color(1, 1, 1, 0.92), tw)
		else:
			var fs := 26
			while fs > 18 and _font.get_multiline_string_size(d, HORIZONTAL_ALIGNMENT_LEFT, tw, fs).y > 104.0:
				fs -= 1
			draw_multiline_string(_font, Vector2(tx, b.position.y + 158), d, Lang.start(), tw, fs, -1, Color(1, 1, 1, 0.92), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND, TextServer.JUSTIFICATION_NONE, Lang.direction())
			below = maxf(20.0, _font.get_multiline_string_size(d, HORIZONTAL_ALIGNMENT_LEFT, tw, fs).y - 44.0)
	_text(Vector2(tx, b.position.y + 206 + below), _status(), _font, 24, BookCover.STATE_COLOUR[state], tw)
	for name in ["enter", "back"]:
		if name == "enter" and not _can_enter:
			continue
		var r := button_rect(name)
		var main: bool = name == _at
		# the choice at hand is marked by the brush, as in the menus
		if main:
			Ink.stroke(self, r.grow_individual(-8, -10, -8, -10), 1.0, Color(Ink.INK, 0.95), Color(Ink.GOLD, 0.8), 3)
		var label := tr("ادخل الكتاب" if name == "enter" else "عودة")
		var w := _bold.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 30).x
		draw_string(_bold, r.get_center() + Vector2(-w * 0.5, 10), label, HORIZONTAL_ALIGNMENT_CENTER, -1, 30, Ink.PAPER if main else Color(Ink.PAPER, 0.75))
