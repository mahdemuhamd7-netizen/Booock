extends Node
## Where the game opens: the title over the library, then play, with the pause always at hand.
## The library is read in the background while the makers' sign is up. Recordings and measurements
## (anything after `--` on the command line) skip straight into the library.

const MAIN := "res://scenes/main.tscn"
var pause := PauseMenu.new()

func _ready() -> void:
	RenderingServer.set_default_clear_color(Ink.NIGHT)
	add_child(pause)
	pause.to_title.connect(_back_to_title)
	if not OS.get_cmdline_user_args().is_empty():
		_load_main()
		pause.active = true
		return
	ResourceLoader.load_threaded_request(GameManager.FIRST_WORLD)
	_title(TitleScreen.new(true, _load_main))

func _load_main() -> void:
	var held: Resource = null
	if ResourceLoader.load_threaded_get_status(GameManager.FIRST_WORLD) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		held = ResourceLoader.load_threaded_get(GameManager.FIRST_WORLD)   # kept so the load below finds it ready
	add_child(load(MAIN).instantiate())
	held = null

func _title(t: TitleScreen) -> void:
	t.name = "Title"
	t.started.connect(func(): pause.active = true)
	add_child(t)

func _back_to_title() -> void:
	WorldManager.current_book = null
	ProgressManager.location = "library"
	await SceneManager.goto(GameManager.FIRST_WORLD)
	_title(TitleScreen.new(false))
