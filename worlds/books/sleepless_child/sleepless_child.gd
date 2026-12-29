class_name SleeplessChild
extends BookWorld
## Book 14, "الطفل الذي ينسى النوم": a night room where a child stays awake (docs/BOOK14_SLEEPLESS_CHILD.md).
## The narrator's lines are the story file's own sentences.

const ART := "res://worlds/books/sleepless_child/art/%s.png"
const FIRST := 420.0
const STEP := 1500.0
const LAST := 6

var _talking := false
var _done := false
var _queue: Array = []

func _ready() -> void:
	super()
	_behind(-30, 0.05, func(n: Node2D): Painted.sky(n, Painted.of(ART, "sky"), Color(0.13, 0.13, 0.29), -330.0))
	_behind(-29, 0.4, func(n: Node2D): _row(n, 1.2, Color(0.6, 0.58, 0.78), width * 0.4 + 1300.0, 5))
	_behind(-28, 0.7, func(n: Node2D): _row(n, 0.95, Color(0.84, 0.8, 0.9), width * 0.7 + 1300.0, 9))
	wanderer.get_node("Camera").zoom = Vector2.ONE
	$UI/DialogueBox.finished.connect(_on_talk_finished)

func _behind(z: int, slide: float, paint: Callable) -> void:
	var p := Parallax2D.new()
	p.z_index = z
	p.scroll_scale = Vector2(slide, 1)
	var n := Node2D.new()
	n.draw.connect(paint.bind(n))
	p.add_child(n)
	add_child(p)

## towers of toy blocks, books stood on end, a cloth tent, a house for dolls
func _row(n: Node2D, k: float, tint: Color, to: float, from: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = from
	var x := -80.0
	while x < to:
		var i := rng.randi_range(0, 3)
		Painted.stand(n, Painted.of(ART, "house%d" % i), Vector2(x, 612), [320.0, 400.0, 300.0, 260.0][i] * k, tint, rng.randf() < 0.5)
		x += rng.randf_range(230.0, 330.0) * k

func region() -> Strata.Kind:
	return Strata.Kind.NURSERY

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
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shake(3.0)

func end() -> void:
	say(DialogueLines.CHILD_END)
	if not ProgressManager.book(book_id).completed:
		ProgressManager.book(book_id).completed = true
		ProgressManager.save_game()
		_done = true

func place() -> int:
	return clampi(floori((wanderer.global_position.x - FIRST) / STEP), -1, LAST + 1)

func _process(_delta: float) -> void:
	if wanderer.global_position.x > width or not wanderer.is_on_floor():
		return
	var k := place()
	var lines: Dictionary = {-1: DialogueLines.CHILD_ARRIVE, 1: DialogueLines.CHILD_RULES, 7: DialogueLines.CHILD_HEART}
	if lines.has(k) and not event("place%d" % k):
		ProgressManager.set_event(book_id, "place%d" % k, true)
		say(lines[k])

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for r in ground:
		if r.size.x > 60.0:
			Strata.lay(self, r, region())
