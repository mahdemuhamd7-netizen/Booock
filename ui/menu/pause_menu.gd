class_name PauseMenu
extends CanvasLayer
## The small mark in the corner while playing, and what it opens: go on, the map, the journal, settings, the title, or leave.

signal to_title

const R := 30.0
var active := false:          # false while the title is up
	set(v):
		active = v
		_mark.visible = v
var _mark := Control.new()
var _root := Control.new()
var _panel: InkPanel

func _init() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP      # nothing behind it can be touched
	_root.visible = false
	_root.draw.connect(func(): _root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(0, 0, 0, 0.6)))
	add_child(_root)
	_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.visible = false
	_mark.draw.connect(_draw_mark)
	add_child(_mark)

func _at() -> Vector2:
	return Vector2(_mark.size.x - 58.0 - Settings.safe_insets().y, 54.0)      # clear of a notch on the right

## the mark dims while he cannot pause: in a talk, at a book, between worlds
func _process(delta: float) -> void:
	if _mark.visible:
		_mark.modulate.a = move_toward(_mark.modulate.a, 1.0 if can_open() else 0.25, delta * 5.0)

func _draw_mark() -> void:
	var c := _at()
	Painted.mid(_mark, Painted.of(Painted.UI, "button"), c, R * 2.1, Color(1, 1, 1, 0.85))      # one of the controls' own discs
	for x in [-6.5, 6.5]:
		_mark.draw_line(c + Vector2(x, -10), c + Vector2(x, 10), TouchControls.INK_PALE, 4.5, true)

## Only when he is free to move: not in a talk, a panel, between worlds, or in an ending, where he is not seen.
func can_open() -> bool:
	var world := SceneManager.current_world()
	if not active or _root.visible or world == null or WorldManager.busy or SceneManager.moving:
		return false
	var w := world.get_node_or_null("Wanderer") as Wanderer
	return w != null and not w.frozen

func open() -> void:
	if not can_open():
		return
	SceneManager.current_world().get_node("UI/TouchControls").visible = false   # lets go of anything held
	get_tree().paused = true
	_root.visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.15)
	_mark.visible = false
	Sound.play(&"panel_open")
	_main()

func close() -> void:
	if not _root.visible:
		return
	_clear()
	_root.visible = false
	_mark.visible = active
	get_tree().paused = false
	Sound.play(&"panel_close")
	SceneManager.current_world().get_node("UI/TouchControls").visible = true

func _clear() -> void:
	for c in _root.get_children():
		_root.remove_child(c)
		c.queue_free()
	_panel = null

func _show(p: InkPanel) -> void:
	_clear()
	_panel = p
	_root.add_child(p)
	p.first.grab_focus()

func _main() -> void:
	var p := InkPanel.new("استراحة")
	var all := [InkButton.make("متابعة", close), InkButton.make("الخريطة", _open_map), InkButton.make("الدفتر", _open_journal), InkButton.make("الإعدادات", _open_settings), InkButton.make("القائمة الرئيسية", _go_title), InkButton.make("خروج من اللعبة", _ask_exit)]
	for b in all:
		b.custom_minimum_size = Vector2(400, 68)
		p.rows.add_child(b)
		if p.first == null:
			p.first = b
	_show(p)

func _open_map() -> void:
	var map := LibraryMap.new()
	_page("الخريطة", map, map.caption())

func _open_journal() -> void:
	_page("الدفتر", Journal.new(), Journal.summary())

## A page with a picture, a line under it, and the way back.
func _page(title: String, picture: Control, line: String) -> void:
	var p := InkPanel.new(title)
	p.rows.add_child(picture)
	p.rows.add_child(InkPanel.words(line, 24, Color(Ink.PAPER, 0.9)))
	p.first = InkButton.make("رجوع", _main, 30)
	p.first.custom_minimum_size.y = 60
	p.rows.add_child(p.first)
	p.set_meta("back", _main)
	_show(p)

func _open_settings(tab := 0) -> void:
	_show(InkPanel.settings(_main, _open_settings, tab))

func _ask_exit() -> void:
	_show(InkPanel.ask("تطلع من اللعبة؟ تقدّمك محفوظ.", "إي، اطلع", func():
		ProgressManager.save_game()
		get_tree().quit(), _main))

func _go_title() -> void:
	ProgressManager.save_game()
	_clear()
	_root.visible = false
	get_tree().paused = false
	active = false
	to_title.emit()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and event.position.distance_to(_at()) < R * 1.5 and can_open():
		get_viewport().set_input_as_handled()
		open()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M and can_open():
		get_viewport().set_input_as_handled()
		open()
		_open_map()
	elif event.is_action_pressed("ui_cancel"):
		if go_back():
			get_viewport().set_input_as_handled()

func go_back() -> bool:
	if _root.visible:
		if _panel and _panel.has_meta("back"):
			_panel.get_meta("back").call()
		else:
			close()
		return true
	if can_open():
		open()
		return true
	return false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and is_inside_tree():   # the phone rang, or he went to another app
		open()
