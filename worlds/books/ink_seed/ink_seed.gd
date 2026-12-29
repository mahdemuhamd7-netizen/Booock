class_name InkSeed
extends BookWorld
## Book 18, "بذرة الحبر": the garden of ink where writing began, by night (docs/BOOK18_INK_SEED.md).
## The narrator's lines are the story file's own sentences.

const ART := "res://worlds/books/ink_seed/art/%s.png"
const FIRST := 420.0
const STEP := 1600.0
const LAST := 7

var _talking := false
var _queue: Array = []
var pouch := SeedPouch.new()

func _ready() -> void:
	super()
	_backdrop()
	wanderer.get_node("Camera").zoom = Vector2.ONE
	add_child(pouch)
	$UI/DialogueBox.finished.connect(_on_talk_finished)
	if has_node("HeartDoor") and ProgressManager.has(book_id, "puzzles", "index_keeper"):    # the garden is behind him: he comes in by the last door
		wanderer.global_position = $HeartDoor.global_position + Vector2(330, -2)
		wanderer.reset_physics_interpolation()

func _backdrop() -> void:
	_behind(-30, 0.05, func(n: Node2D): Painted.sky(n, Painted.of(ART, "sky"), Color(0.045, 0.06, 0.15), -330.0))
	_behind(-29, 0.4, func(n: Node2D): _row(n, 1.25, Color(0.4, 0.46, 0.72), width * 0.4 + 1300.0, 5))
	_behind(-28, 0.7, func(n: Node2D): _row(n, 1.0, Color(0.68, 0.72, 0.92), width * 0.7 + 1300.0, 9))

func _behind(z: int, slide: float, paint: Callable) -> void:
	var p := Parallax2D.new()
	p.z_index = z
	p.scroll_scale = Vector2(slide, 1)
	var n := Node2D.new()
	n.draw.connect(paint.bind(n))
	p.add_child(n)
	add_child(p)

## trees whose leaves are pages, far and near
func _row(n: Node2D, k: float, tint: Color, to: float, from: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = from
	var x := -80.0
	while x < to:
		Painted.stand(n, Painted.of(ART, "tree%d" % rng.randi_range(0, 2)), Vector2(x, 614), rng.randf_range(330.0, 460.0) * k, tint, rng.randf() < 0.5)
		x += rng.randf_range(260.0, 420.0) * k

## how many of the laws' seeds are his; they stay with him
func seeds() -> int:
	return int(ProgressManager.book(book_id).events.get("seeds", 0))

func give(n: int) -> void:
	if n <= seeds():
		return
	ProgressManager.set_event(book_id, "seeds", n)
	Sound.play(&"pickup", wanderer.global_position)
	$UI/HUD.show_title(SeedRoom.LAWS[n - 1])
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(wanderer.global_position + Vector2(0, -40), 26, SeedRoom.GOLD_INK, 60.0)

func choose(room: SeedRoom, bed: int) -> void:
	wanderer.frozen = true
	$Interactor.blocked = true
	$UI/TouchControls.visible = false
	pouch.open(room.held())
	var law: int = await pouch.chosen
	room.plant(bed, law)
	await get_tree().create_timer(0.15).timeout            # or the press that planted would take it up again
	wanderer.frozen = _talking
	$Interactor.blocked = _talking
	$UI/TouchControls.visible = not _talking

func region() -> Strata.Kind:
	return Strata.Kind.INK

func event(k: String) -> bool:
	return ProgressManager.book(book_id).events.get(k, false)

func say(lines: Array) -> void:
	if _talking:
		_queue.append(lines)
		return
	_talking = true
	wanderer.frozen = true
	$Interactor.blocked = true
	$UI/TouchControls.visible = false
	$UI/DialogueBox.open(lines)

func talking() -> bool:
	return _talking

func _on_talk_finished() -> void:
	await get_tree().create_timer(0.25).timeout
	_talking = false
	if not _queue.is_empty():
		say(_queue.pop_front())
		return
	wanderer.frozen = false
	$Interactor.blocked = false
	$UI/TouchControls.visible = true

func opened(_hall: Node) -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shake(3.0)

func place() -> int:
	return clampi(floori((wanderer.global_position.x - FIRST) / STEP), -1, LAST + 1)

func _process(_delta: float) -> void:
	if wanderer.global_position.x > width or not wanderer.is_on_floor():
		return
	var k := place()
	var lines: Dictionary = {-1: DialogueLines.SEED_ARRIVE, 4: DialogueLines.SEED_SHARDS, 8: DialogueLines.SEED_ROAD}
	if lines.has(k) and not event("place%d" % k):
		ProgressManager.set_event(book_id, "place%d" % k, true)
		say(lines[k])

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for r in ground:
		if r.size.x > 60.0:
			Strata.lay(self, r, region())
