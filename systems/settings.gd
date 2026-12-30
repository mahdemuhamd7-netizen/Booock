extends Node
## Settings: what the player prefers, kept in its own file so starting the story again never touches it.

const FILE := "user://settings.cfg"
const DEFAULTS := {"master": 1.0, "effects": 1.0, "ambience": 1.0, "shake": true, "button_size": 1.0, "button_strength": 1.0,
	"quality": 2, "resolution": 1.0, "fps": 0, "auto": true, "show_fps": false, "language": "en", "fullscreen": true}   # fps 0: as many as the screen shows
const BUSES := {"master": &"Master", "effects": &"SFX", "ambience": &"Ambience"}

var values := DEFAULTS.duplicate()
var _fps := Label.new()
var pace := Pace.new()   # gives a weak device less, while "auto" is on
var _low := false   # whether the picture is being drawn smaller than the screen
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
	var over := CanvasLayer.new()
	over.layer = 110
	_fps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps.add_theme_font_size_override("font_size", 26)
	_fps.add_theme_constant_override("outline_size", 8)
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	over.add_child(_fps)
	add_child(over)
	var tick := Timer.new()
	tick.autostart = true
	tick.wait_time = 0.5
	tick.timeout.connect(func():
		_measure()
		if _fps.visible:
			_fps.text = "%d" % Engine.get_frames_per_second())
	add_child(tick)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.set_layout_direction(Window.LAYOUT_DIRECTION_LTR)   # the screen keeps its places in both languages; panels turn their own way
	get_tree().root.size_changed.connect(_resolve, CONNECT_DEFERRED)   # turning the phone puts the full size back
	get_tree().root.size_changed.connect(_measure)
	_measure()
	apply()
	SceneManager.world_changed.connect(func(path: String):
		pace.enter(path)
		apply())
	set_process(DisplayServer.get_name() != "headless")      # nothing is shown there to be late

func _process(delta: float) -> void:
	if not values.auto or get_tree().paused or not DisplayServer.window_is_focused():
		return
	var rate := minf(60.0, DisplayServer.screen_get_refresh_rate() if DisplayServer.screen_get_refresh_rate() > 0.0 else 60.0)
	if Engine.max_fps > 0:
		rate = minf(rate, Engine.max_fps)
	if pace.feed(delta, rate, GameManager.current_world):
		apply()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11 and OS.has_feature("pc"):
		change("fullscreen", not values.fullscreen)
		store()

func change(key: String, value: Variant) -> void:
	values[key] = value
	if key in ["auto", "quality", "resolution", "fps"]:      # a choice of the player's is tried afresh
		pace = Pace.new()
	apply()

## what the device is being given now: how sharp, how much finery, how many frames
func _rung() -> Array:
	return Pace.RUNGS[pace.rung if values.auto else 0]

func restore() -> void:
	var language: String = values.language   # the language is a choice, not a tuning: it stays
	values = DEFAULTS.duplicate()
	values.language = language
	pace = Pace.new()
	apply()
	store()

func store() -> void:
	var f := ConfigFile.new()
	for key in values:
		f.set_value("settings", key, values[key])
	if f.save(FILE) != OK:
		push_warning("settings could not be saved")

func apply() -> void:
	if TranslationServer.get_locale() != values.language:
		TranslationServer.set_locale(values.language if values.language in Lang.LANGUAGES else "en")
		get_tree().root.propagate_call("queue_redraw")   # words painted by hand are drawn again in the new language
	for key in BUSES:
		var bus := AudioServer.get_bus_index(BUSES[key])
		var v := clampf(values[key], 0.0, 1.0)
		AudioServer.set_bus_mute(bus, v <= 0.0)
		if v > 0.0:
			AudioServer.set_bus_volume_linear(bus, _base[key] * v * v)   # squared: the ear hears it as even steps
	Fx.shake_on = values.shake
	Fx.quality = mini(clampi(values.quality, 0, 2), _rung()[1])
	for n in get_tree().get_nodes_in_group("finery"):
		n.visible = Fx.quality >= n.get_meta("finery")
	get_tree().call_group("air", "thin")
	var most: int = 0 if values.fps <= 0 else maxi(values.fps, 30)
	Engine.max_fps = most if _rung()[2] == 0 else _rung()[2]
	_fps.visible = values.show_fps
	if OS.has_feature("template") and OS.has_feature("pc") and DisplayServer.get_name() != "headless":      # a try from the editor keeps its window
		var full := DisplayServer.WINDOW_MODE_FULLSCREEN
		var now := DisplayServer.window_get_mode()
		if values.fullscreen != (now == full):
			DisplayServer.window_set_mode(full if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	_resolve()
	TouchControls.size_by = clampf(values.button_size, 0.7, 1.3)
	TouchControls.strength = clampf(values.button_strength, 0.2, 1.0)

## Draws the whole picture smaller and stretches it over the screen. Godot has no such setting for 2D, so the
## root viewport is told directly; the layout and the touches never notice.
func _resolve() -> void:
	var k := clampf(minf(values.resolution, _rung()[0]), 0.4, 1.0)
	if k >= 1.0 and not _low:
		return
	_low = k < 1.0
	var root := get_tree().root
	var full := Vector2(root.size)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_size(rid, int(full.x * k), int(full.y * k))
	RenderingServer.viewport_set_global_canvas_transform(rid, Transform2D().scaled(Vector2.ONE * k) * root.get_final_transform())
	RenderingServer.viewport_attach_to_screen(rid, Rect2(Vector2.ZERO, full), root.get_window_id())

## How far a phone's notch or rounded corners reach into the picture from the left and the right,
## in the game's own units, so buttons and the place name stay clear of them. Zero where there is none.
## Asking the system is slow, so it is asked twice a second (a phone turned right over keeps its size) and kept.
func safe_insets() -> Vector2:
	return _insets

var _insets := Vector2.ZERO

func _measure() -> void:
	_insets = _ask_insets()

func _ask_insets() -> Vector2:
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var view := get_viewport().get_visible_rect().size
	if screen.x <= 0.0 or safe.size.x <= 0 or safe.size.x >= screen.x:
		return Vector2.ZERO
	var k := view.x / screen.x
	return Vector2(safe.position.x, screen.x - safe.end.x) * k

