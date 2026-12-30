extends Node2D
## The library: the round central hall (stage 1's heart, with the Index Keeper) and the six wings around it.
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
var _life := LibraryLife.new()
var _speaker: Node2D     # who the camera leans to while they talk
var _title_hold := 0.0   # seconds the "wing opened" title stays before the place name returns

func _ready() -> void:
	# the darkest back of the library is the screen's clear colour, not a giant painted rect
	RenderingServer.set_default_clear_color(Color(0.045, 0.04, 0.035))
	$Room.get_node("AstralIndex").light = $IndexLight
	add_child(_life)
	move_child(_life, $Props.get_index() + 1)
	var next := NextWay.new()
	add_child(next)
	move_child(next, _life.get_index() + 1)
	var note := GuideNote.new()               # how to walk and jump, before the first stair asks for it
	note.topic = "library"
	note.position = Vector2(3420, LibraryHeart.FLOOR_Y)
	add_child(note)
	move_child(note, next.get_index() + 1)
	Fx.finery($Pages, 2)
	add_child(Grade.new())
	Atmosphere.lay(self, wanderer, &"library")
	AbilityManager.refresh()
	AbilityManager.apply(wanderer, touch)
	AbilityManager.granted.connect(_on_ability)
	keeper.used.connect(func(_by): start_talk())
	LibraryManager.place_found.connect(_on_place_found)
	dialogue.finished.connect(_on_talk_finished)
	panel.confirmed.connect(_on_book_confirmed)
	panel.closed.connect(_on_panel_closed)
	for b in get_tree().get_nodes_in_group("interactable"):
		if b is LibraryBook:
			b.used.connect(func(_by): _open_panel(b))
		elif b is WingSeal:
			b.used.connect(func(_by): _read_seal(b))
			b.broke.connect(_on_seal_broke)
		elif b.get_parent() is LibraryPerson:
			b.used.connect(func(_by): talk_with(b.get_parent(), b.get_parent().kind))
	keeper.news = AfterEnding.chosen() == 0 and LibraryManager.has_news("keeper")
	var back: Variant = LibraryManager.return_position()
	if back != null and ProgressManager.location == "library" and WorldManager.current_book == null and SceneManager.current_world() == self:
		# coming back out of a book: stand where we were when we opened it
		wanderer.global_position = back
		wanderer.reset_physics_interpolation()
		wanderer.get_node("Camera").reset_smoothing.call_deferred()
	if AfterEnding.chosen() > 0:
		var a := AfterEnding.new()
		a.which = AfterEnding.chosen()
		add_child(a)
		move_child(a, $Props.get_index() + 1)
	$Dark.color = $Room.ambient_at(wanderer.global_position) * AfterEnding.air()
	_enter_zone()
	wanderer.get_node("Camera").zoom = Vector2.ONE * $Room.zoom_at(wanderer.global_position)
	if WorldManager.busy:
		fade.modulate.a = 0.0
	else:
		create_tween().tween_property(fade, "modulate:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	var args := OS.get_cmdline_user_args()
	if "--profile-library" in args and not get_tree().root.has_node("Profile"):
		var pr: Node = load("res://tests/profile_library.gd").new()
		pr.name = "Profile"
		get_tree().root.add_child.call_deferred(pr)
	elif "--tour-books" in args and not get_tree().root.has_node("TourBooks"):
		var tb: Node = load("res://tests/tour_books.gd").new()
		tb.name = "TourBooks"
		get_tree().root.add_child.call_deferred(tb)
	elif "--book-gallery" in args and not get_tree().root.has_node("BookGallery"):
		var bg: Node = load("res://tests/book_gallery.gd").new()
		bg.name = "BookGallery"
		get_tree().root.add_child.call_deferred(bg)
	elif "--tour-wings" in args and not get_tree().root.has_node("TourWings"):
		var tw: Node = load("res://tests/tour_wings.gd").new()
		tw.name = "TourWings"
		get_tree().root.add_child.call_deferred(tw)
	elif "--shots-library" in args and not get_tree().root.has_node("Shots"):
		var sh: Node = load("res://tests/shots_library.gd").new()
		sh.name = "Shots"
		get_tree().root.add_child.call_deferred(sh)
	elif "--demo-library" in args and not get_tree().root.has_node("DemoLibrary"):
		var dl: Node = load("res://tests/demo_library.gd").new()
		dl.name = "DemoLibrary"
		get_tree().root.add_child.call_deferred(dl)
	elif "--demo" in args:
		add_child(load("res://tests/demo_driver.gd").new())
	elif "--demo-books" in args and not get_tree().root.has_node("DemoBooks"):
		var d: Node = load("res://tests/demo_books.gd").new()
		d.name = "DemoBooks"
		get_tree().root.add_child.call_deferred(d)

func _enter_zone() -> void:
	var zone: String = $Room.zone_at(wanderer.global_position)
	Sound.ambience(zone)
	$Air.enter(zone, $Room.space_of(zone))

func _process(delta: float) -> void:
	_enter_zone()
	$Dark.color = $Dark.color.lerp($Room.ambient_at(wanderer.global_position) * AfterEnding.air(), 1.0 - exp(-2.5 * delta))
	# the camera stands back in the great hall and comes in close in the wings, gently
	if not wanderer.frozen and not WorldManager.busy:
		var cam: Camera2D = wanderer.get_node("Camera")
		var z: float = $Room.zoom_at(wanderer.global_position)
		cam.zoom = cam.zoom.lerp(Vector2.ONE * z, 1.0 - exp(-1.5 * delta))
		cam.offset = cam.offset.lerp($Room.look_at_from(wanderer.global_position), 1.0 - exp(-1.2 * delta))
	# name the place the Wanderer is in: the hall or one of the wings
	if _title_hold > 0.0:
		_title_hold -= delta
		return
	var area: String = $Room.area_at(wanderer.global_position)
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
		cam.zoom = Vector2.ONE * $Room.zoom_at(wanderer.global_position)
		cam.offset = Vector2.ZERO
		_on_panel_closed()

func _on_ability(_id: StringName) -> void:
	AbilityManager.apply(wanderer, touch)

func _on_place_found(_key: String) -> void:
	hud.show_title("مكان مخفي")
	_area = ""
	_title_hold = 3.0

func _on_seal_broke(id: int) -> void:
	_life.wing_opened(id)
	hud.show_title(tr("انفتح %s") % BookManager.wing(id).display_name())
	_area = ""
	_title_hold = 3.5
	if id == 6:
		while wanderer.frozen:            # someone is speaking, or a book is open: it waits its turn
			await get_tree().process_frame
		tell(DialogueLines.DELETED_WING)

## Reading a wing's seal: one line saying what opens it.
func _read_seal(seal: WingSeal) -> void:
	tell([{"who": "", "text": seal.text()}])

func say(lines: Array) -> void:
	tell(lines)

## Words with no one to face: the seals, the way in, the crack in the wall.
func tell(lines: Array) -> void:
	wanderer.frozen = true
	interactor.blocked = true
	touch.visible = false
	dialogue.open(lines)

func start_talk() -> void:
	keeper.face(wanderer.global_position.x)
	keeper.talking = true
	if AfterEnding.chosen() > 0:
		_speaker = keeper
		_frame_talk(true)
		tell(DialogueLines.epilogue(AfterEnding.chosen()))
	else:
		talk_with(keeper, "keeper")

func talk_with(node: Node2D, who: String) -> void:
	wanderer.start_interact()
	_speaker = node
	_frame_talk(true)
	tell(LibraryManager.talk(who))
	LibraryManager.hear(who)
	if node is LibraryPerson:
		node.hearken()
	else:
		keeper.news = LibraryManager.has_news(who)

func _on_talk_finished() -> void:
	# a short pause so the tap that closed the talk does not also jump or reopen it
	await get_tree().create_timer(0.25).timeout
	wanderer.frozen = false
	interactor.blocked = false
	keeper.talking = false
	if _speaker:
		_frame_talk(false)
		_speaker = null
	touch.visible = true

## the camera leans in on him and the one he talks to while they talk
func _frame_talk(on: bool) -> void:
	var cam: Camera2D = wanderer.get_node("Camera")
	var mid := (_speaker.global_position.x - wanderer.global_position.x) * 0.5
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cam, "zoom", Vector2.ONE * (1.75 if on else $Room.zoom_at(wanderer.global_position)), 0.8)
	t.tween_property(cam, "offset", Vector2(mid, 24) if on else Vector2.ZERO, 0.8)
