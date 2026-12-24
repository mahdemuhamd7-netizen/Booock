extends Node2D
## The library: the central hall (stage 1's heart, with the Index Keeper) and the six wings with their books.
## Using a book opens its panel; confirming enters the book through the World Manager.

@onready var wanderer: Wanderer = $Wanderer
@onready var keeper: Keeper = $Keeper
@onready var dialogue: DialogueBox = $UI/DialogueBox
@onready var touch: TouchControls = $UI/TouchControls
@onready var fade: ColorRect = $UI/Fade
@onready var panel: BookPanel = $UI/BookPanel
@onready var hud = $UI/HUD
@onready var interactor: Interactor = $Interactor

var _area := ""

func _ready() -> void:
	keeper.used.connect(func(_by): start_talk())
	dialogue.finished.connect(_on_talk_finished)
	panel.confirmed.connect(_on_book_confirmed)
	panel.closed.connect(_on_panel_closed)
	for b in get_tree().get_nodes_in_group("interactable"):
		if b is LibraryBook:
			b.used.connect(func(_by): _open_panel(b))
	var back: Variant = LibraryManager.return_position()
	if back != null and ProgressManager.location == "library" and WorldManager.current_book == null and SceneManager.current_world() == self:
		# coming back out of a book: stand where we were when we opened it
		wanderer.global_position = back
		wanderer.reset_physics_interpolation()
		wanderer.get_node("Camera").reset_smoothing.call_deferred()
	if WorldManager.busy:
		fade.modulate.a = 0.0
	else:
		create_tween().tween_property(fade, "modulate:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	var args := OS.get_cmdline_user_args()
	if "--demo" in args:
		add_child(load("res://tests/demo_driver.gd").new())
	elif "--demo-books" in args and not get_tree().root.has_node("DemoBooks"):
		var d: Node = load("res://tests/demo_books.gd").new()
		d.name = "DemoBooks"
		get_tree().root.add_child.call_deferred(d)

func _process(_delta: float) -> void:
	# name the place the Wanderer is in: the hall or one of the wings
	var x := wanderer.global_position.x
	var area := "قلب المكتبة"
	for i in 6:
		if x >= LibraryHeart.WING_X[i] and x < LibraryHeart.WING_X[i] + WingSection.WIDTH:
			area = "جناح " + BookManager.wing(i + 1).title
	if area != _area:
		_area = area
		hud.show_title(area)
		LibraryManager.visit_area(area)

func _open_panel(b: LibraryBook) -> void:
	wanderer.frozen = true
	interactor.blocked = true
	touch.visible = false
	panel.open(b.data)

func _on_panel_closed() -> void:
	await get_tree().create_timer(0.2).timeout
	wanderer.frozen = false
	interactor.blocked = false
	touch.visible = true

func _on_book_confirmed(book: BookData) -> void:
	var node: LibraryBook = null
	for b in get_tree().get_nodes_in_group("interactable"):
		if b is LibraryBook and b.data == book:
			node = b
	var cam: Camera2D = wanderer.get_node("Camera")
	# the camera leans toward the book before it opens
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(cam, "zoom", Vector2.ONE * 1.8, 0.6)
	t.tween_property(cam, "offset", node.global_position - wanderer.global_position + Vector2(0, 30), 0.6)
	await t.finished
	var screen := node.get_global_transform_with_canvas() * Vector2(0, -28)
	var ok := await WorldManager.enter_book(book.id, wanderer.global_position, screen)
	if not ok:
		cam.zoom = Vector2.ONE
		cam.offset = Vector2.ZERO
		_on_panel_closed()

func start_talk() -> void:
	wanderer.start_interact()
	wanderer.frozen = true
	interactor.blocked = true
	touch.visible = false
	_frame_talk(true)
	keeper.face(wanderer.global_position.x)
	keeper.talking = true
	dialogue.open(DialogueLines.CHAPTER_1)

func _on_talk_finished() -> void:
	# a short pause so the tap that closed the talk does not also jump or reopen it
	await get_tree().create_timer(0.25).timeout
	wanderer.frozen = false
	interactor.blocked = false
	keeper.talking = false
	_frame_talk(false)
	touch.visible = true

## the camera leans in on the two of them while they talk
func _frame_talk(on: bool) -> void:
	var cam: Camera2D = wanderer.get_node("Camera")
	var mid := (keeper.global_position.x - wanderer.global_position.x) * 0.5
	# let the camera go below the room edge so the two stay above the dialogue box
	cam.limit_bottom = 900 if on else 720
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cam, "zoom", Vector2.ONE * (1.6 if on else 1.0), 0.8)
	t.tween_property(cam, "offset", Vector2(mid, 24) if on else Vector2.ZERO, 0.8)
