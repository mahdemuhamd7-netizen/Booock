class_name WhitePage
extends BookWorld
## Book 17, "الصفحة البيضاء": whiteness without an edge, into which the worlds come back (docs/BOOK17_WHITE_PAGE.md).
## The narrator's lines are the story file's own sentences.

const ART := "res://worlds/books/white_page/art/%s.png"
const FIRST := 420.0
const STEP := 1600.0
const LAST := 7

var _talking := false
var _queue: Array = []
var _done := false
var _rows: Array[Node2D] = []

func _ready() -> void:
	super()
	_behind(-30, 0.05, func(n: Node2D): Painted.sky(n, Painted.of(ART, "sky"), Color(0.93, 0.95, 0.98), -330.0))
	_behind(-29, 0.4, func(n: Node2D): _row(n, 1.2, 0.5, width * 0.4 + 1300.0, 5))
	_behind(-28, 0.7, func(n: Node2D): _row(n, 0.95, 0.85, width * 0.7 + 1300.0, 9))
	wanderer.get_node("Camera").zoom = Vector2.ONE
	$UI/DialogueBox.finished.connect(_on_talk_finished)

func _behind(z: int, slide: float, paint: Callable) -> void:
	var p := Parallax2D.new()
	p.z_index = z
	p.scroll_scale = Vector2(slide, 1)
	var n := Node2D.new()
	n.draw.connect(paint.bind(n))
	p.add_child(n)
	_rows.append(n)
	add_child(p)

## the worlds' own houses: all but gone at first, and plainer with every room that is joined
func _row(n: Node2D, k: float, most: float, to: float, from: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = from
	var back := 0.0
	for h in LAST + 1:
		back += 1.0 / (LAST + 1) if ProgressManager.has(book_id, "puzzles", get_node("Hall%d" % h).key) else 0.0
	var x := -80.0
	while x < to:
		var home: Array = ThreadRoom.HOMES[rng.randi_range(0, 4)]
		Painted.stand(n, Painted.of("res://worlds/books/" + home[0] + "/art/%s.png", home[rng.randi_range(1, 2)]), Vector2(x, 612), rng.randf_range(300.0, 400.0) * k, Color(1, 1, 1, lerpf(0.07, most, back)), rng.randf() < 0.5)
		x += rng.randf_range(270.0, 380.0) * k

func end() -> void:
	ProgressManager.book(book_id).completed = true
	ProgressManager.save_game()
	_done = true
	say(DialogueLines.WHITE_END)

func region() -> Strata.Kind:
	return Strata.Kind.WHITE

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
	if _done:
		_done = false
		$UI/HUD.show_title("اكتمل الكتاب")

func opened(_hall: Node) -> void:
	for n in _rows:
		n.queue_redraw()
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shake(3.0)

func place() -> int:
	return clampi(floori((wanderer.global_position.x - FIRST) / STEP), -1, LAST + 1)

func _process(_delta: float) -> void:
	if wanderer.global_position.x > width or not wanderer.is_on_floor():
		return
	var k := place()
	var lines: Dictionary = {-1: DialogueLines.WHITE_ARRIVE, 3: DialogueLines.WHITE_POWER}
	if lines.has(k) and not event("place%d" % k):
		ProgressManager.set_event(book_id, "place%d" % k, true)
		say(lines[k])

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for r in ground:
		if r.size.x > 60.0:
			Strata.lay(self, r, region())
