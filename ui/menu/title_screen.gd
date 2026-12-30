class_name TitleScreen
extends CanvasLayer
## What the player meets first: the makers' sign, the game's name writing itself, then the menu, laid over
## the living library. Starting brings the eye down from the Astral Index to the Wanderer: no loading in between.

signal started

const EYE := Vector2(4560, 285)       # where the title's camera rests, with the index on its left
const EYE_ZOOM := 0.86
const TEAM_SECS := 3.4
const LOGO_SECS := GameLogo.SECS

var stage := "team"                   # team, logo, menu, leaving
var _black := ColorRect.new()
var _shade := Control.new()
var _root := Control.new()
var _team := TeamLogo.new()
var _logo := GameLogo.new()
var _menu := VBoxContainer.new()
var _panel: InkPanel
var _tongue: InkButton                # the other language, by its own name: found at once by one who cannot read this one
var _rights := Label.new()
var _cam := Camera2D.new()
var _drift: Array = []                # motes of gold rising past the menu: [unused, x 0..1, y 0..1, speed, size, phase]
var _t := 0.0
var _tween: Tween
var _load_world: Callable

## `with_intro` false goes straight to the menu (coming back from a game). `load_world` brings the library in.
func _init(with_intro := true, load_world := Callable()) -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	stage = "team" if with_intro else "menu"
	_load_world = load_world
	for i in 34:
		_drift.append([Ink.LETTERS[(i * 7) % Ink.LETTERS.size()], randf(), randf(), randf_range(0.02, 0.055), randi_range(18, 40), randf() * TAU])

func _ready() -> void:
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	SceneManager.world_changed.connect(func(_path): if stage != "leaving": hold(true))      # however quick the hand that skips the opening
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.draw.connect(_draw_shade)
	_root.add_child(_shade)
	_black.color = Ink.NIGHT
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_black)
	_root.add_child(_team)
	_root.add_child(_logo)
	_logo.pivot_offset = GameLogo.BOX * 0.5
	_menu.add_theme_constant_override("separation", 2)
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.visible = false
	_root.add_child(_menu)
	_tongue = InkButton.make("", _other_language, 26)
	_tongue.custom_minimum_size = Vector2(170, 60)
	_tongue.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_tongue.visible = false
	_root.add_child(_tongue)
	_rights.text = TeamLogo.RIGHTS
	_rights.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_rights.text_direction = Control.TEXT_DIRECTION_LTR
	_rights.add_theme_font_override("font", Ink.regular())
	_rights.add_theme_font_size_override("font_size", 20)
	_rights.add_theme_color_override("font_color", Color(Ink.PAPER, 0.8))
	_rights.add_theme_color_override("font_outline_color", Ink.NIGHT)
	_rights.add_theme_constant_override("outline_size", 6)
	_rights.visible = false
	_root.add_child(_rights)
	_root.resized.connect(func(): if stage == "menu": _settle())
	if stage == "team":
		_intro()
	else:
		_team.visible = false
		Sound.music("title", 4.0)
		_show_menu(false)

func _intro() -> void:
	await get_tree().process_frame
	Sound.play(&"reveal", null, 0.0, -2.0)
	_tween = create_tween()
	_tween.tween_property(_team, "t", 0.16, TEAM_SECS * 0.16)
	_tween.tween_callback(Sound.play.bind(&"pogo", null, 0.0, -7.0))
	_tween.tween_property(_team, "t", 1.0, TEAM_SECS * 0.84)
	await _tween.finished
	_name()

func _name() -> void:
	if stage != "team":
		return
	stage = "logo"
	_team.visible = false
	_bring_world()
	await get_tree().process_frame
	_logo.position = (_root.size - GameLogo.BOX) * 0.5
	Sound.play(&"book_open", null, 0.0, -3.0)
	Sound.music("title", 4.0)
	_tween = create_tween()
	_tween.tween_property(_logo, "write", 1.0, LOGO_SECS)
	_tween.tween_interval(0.7)
	await _tween.finished
	_show_menu(true)

func _bring_world() -> void:
	if _load_world.is_valid():
		_load_world.call()
		_load_world = Callable()
	hold(true)

func _world() -> Node:
	return SceneManager.current_world()

## Holds the library still behind the title, or lets it go.
func hold(on: bool) -> void:
	var lib := _world()
	if lib == null:
		return
	var w: Wanderer = lib.get_node("Wanderer")
	w.frozen = on
	lib.get_node("UI").visible = not on
	lib.get_node("UI/TouchControls").visible = not on
	if on:
		if _cam.get_parent() == null:
			lib.add_child(_cam)
		_cam.process_mode = Node.PROCESS_MODE_ALWAYS
		_cam.position = EYE
		_cam.zoom = Vector2.ONE * EYE_ZOOM
		_cam.make_current()

func _show_menu(slowly: bool) -> void:
	if stage == "leaving":
		return
	if _load_world.is_valid() or _cam.get_parent() == null:
		_bring_world()
	stage = "menu"
	_logo.write = 1.0
	_team.visible = false
	for c in _menu.get_children():
		c.queue_free()
		_menu.remove_child(c)
	var going := ProgressManager.has_journey()
	if going:
		_menu.add_child(InkButton.make("متابعة", leave))
		_menu.add_child(InkButton.make("بداية جديدة", _ask_anew))
	else:
		_menu.add_child(InkButton.make("ابدأ", leave))
	_menu.add_child(InkButton.make("الإعدادات", _open_settings))
	_menu.add_child(InkButton.make("خروج", _ask_exit))
	_menu.visible = true
	_tongue.visible = true
	_rights.visible = true
	var from := _logo.position
	_settle()
	if slowly:
		var to := _logo.position
		_logo.position = from
		_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween.tween_property(_logo, "position", to, 1.1)
		_tween.tween_property(_black, "modulate:a", 0.0, 1.5)
		_menu.modulate.a = 0.0
		_tween.tween_property(_menu, "modulate:a", 1.0, 0.7).set_delay(0.8)
		_tongue.modulate.a = 0.0
		_tween.tween_property(_tongue, "modulate:a", 1.0, 0.7).set_delay(0.8)
		_rights.modulate.a = 0.0
		_tween.tween_property(_rights, "modulate:a", 1.0, 0.7).set_delay(0.8)
		_logo.close = 0.0
		_tween.tween_property(_logo, "close", 1.0, 2.2).set_delay(0.3)   # the book shuts and turns to its spine
	else:
		_black.modulate.a = 0.0
		_menu.modulate.a = 1.0
		_tongue.modulate.a = 1.0
		_rights.modulate.a = 1.0
		_logo.close = 1.0
	(_menu.get_child(0) as Control).grab_focus()

## The name and the menu keep to the right, the index and its light to the left.
func _settle() -> void:
	var s := _root.size
	var x := s.x - GameLogo.BOX.x - maxf(24.0, s.x * 0.03)
	_logo.position = Vector2(x, maxf(8.0, s.y * 0.04))
	_tongue.text = Lang.LANGUAGES["en" if Lang.arabic() else "ar"]
	_tongue.position = Vector2(s.x - 190.0 - Settings.safe_insets().y, 14.0)
	_rights.reset_size()
	_rights.position = Vector2(24.0 + Settings.safe_insets().x, s.y - _rights.size.y - 14.0)
	_menu.reset_size()
	_menu.position = Vector2(x + (GameLogo.BOX.x - _menu.size.x) * 0.5, _logo.position.y + GameLogo.BOX.y + 12.0)

func _other_language() -> void:
	Settings.change("language", "en" if Lang.arabic() else "ar")
	Settings.store()
	_settle()

func _open(p: InkPanel) -> void:
	_close()
	_panel = p
	_menu.visible = false
	_logo.visible = false
	_tongue.visible = false
	_rights.visible = false
	_root.add_child(p)
	Sound.play(&"panel_open")
	p.first.grab_focus()

func _close() -> void:
	if is_instance_valid(_panel):
		_panel.queue_free()
		_panel = null
		_menu.visible = true
		_logo.visible = true
		_tongue.visible = true
		_rights.visible = true
		_settle()                 # the language may be another now
		(_menu.get_child(0) as Control).grab_focus()

func _open_settings(tab := 0) -> void:
	_open(InkPanel.settings(_close, _open_settings, tab))

func _ask_exit() -> void:
	_open(InkPanel.ask("تطلع من اللعبة؟", "إي، اطلع", func(): get_tree().quit(), _close))

func _ask_anew() -> void:
	_open(InkPanel.ask("تبدأ من جديد؟ كل تقدّمك السابق ينمسح.", "إي، ابدأ من جديد", func():
		if SceneManager.moving:
			return
		_close()
		ProgressManager.reset()
		_cam.get_parent().remove_child(_cam)
		await SceneManager.goto(GameManager.FIRST_WORLD, false)
		leave(), _close))

## The eye travels from the title's place to the Wanderer's own camera, and the game begins.
func leave() -> void:
	if stage == "leaving" or SceneManager.moving:
		return
	stage = "leaving"
	Sound.music("", 5.0)
	var first := not ProgressManager.has_journey()
	ProgressManager.begin_journey()
	var lib := _world()
	var w: Wanderer = lib.get_node("Wanderer")
	var own: Camera2D = w.get_node("Camera")
	own.reset_smoothing()
	var goal := own.global_position + own.offset
	Sound.play(&"reveal", null, 0.0)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_root, "modulate:a", 0.0, 0.7)
	tw.tween_property(_cam, "position", goal, 2.0)
	tw.tween_property(_cam, "zoom", own.zoom, 2.0)
	await tw.finished
	own.make_current()
	own.reset_smoothing()
	_cam.queue_free()
	hold(false)
	started.emit()
	if first:
		lib.tell(DialogueLines.PROLOGUE)
	queue_free()

func _input(event: InputEvent) -> void:
	# a touch hurries the opening along, one step at a time
	var touch: bool = (event is InputEventScreenTouch and event.pressed) or event.is_action_pressed("ui_accept") or event.is_action_pressed("jump")
	if touch and stage in ["team", "logo"]:
		get_viewport().set_input_as_handled()
		if _tween:
			_tween.kill()
		if stage == "team":
			_name()
		else:
			_show_menu(true)
	elif event.is_action_pressed("ui_cancel"):
		go_back()

func go_back() -> void:
	if stage != "menu":
		return
	if is_instance_valid(_panel):
		if _panel.has_meta("back"):
			_panel.get_meta("back").call()
		else:
			_close()
	else:
		_ask_exit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()

func _process(delta: float) -> void:
	_t += delta
	if stage == "menu" and _cam.is_inside_tree():
		_cam.position = EYE + Vector2(sin(_t * 0.13) * 26.0, sin(_t * 0.19) * 12.0)
	for d in _drift:
		d[2] -= d[3] * delta
		if d[2] < -0.08:
			d[2] = 1.08
			d[1] = randf()
	_shade.queue_redraw()

func _draw_shade() -> void:
	var s := _shade.size
	# the right side sinks into shadow so the words stand clear; the left stays the library
	var clear := Color(Ink.NIGHT, 0.0)
	var dark := Color(Ink.NIGHT, 0.92)
	_shade.draw_polygon(PackedVector2Array([Vector2(s.x * 0.34, 0), Vector2(s.x * 0.62, 0), Vector2(s.x * 0.62, s.y), Vector2(s.x * 0.34, s.y)]), PackedColorArray([clear, dark, dark, clear]))
	_shade.draw_rect(Rect2(s.x * 0.62, 0, s.x * 0.38, s.y), dark)
	if is_instance_valid(_panel):      # the library steps back behind an open panel
		_shade.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.5))
	for d in _drift:
		var at := Vector2(d[1] * s.x + sin(_t * 0.5 + d[5]) * 18.0, d[2] * s.y)
		var a: float = sin(clampf(d[2], 0.0, 1.0) * PI) * (0.16 + 0.1 * sin(_t * 0.8 + d[5]))
		SoftGlow.paint(_shade, at, d[4] * 0.7, Color(Ink.GOLD, a))
		_shade.draw_circle(at, d[4] * 0.07, Color(Ink.GOLD.lightened(0.4), a * 2.5))
