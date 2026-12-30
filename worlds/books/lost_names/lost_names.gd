class_name LostNames
extends BookWorld
## Book 7, "الأسماء المفقودة": a field of wiped tablets, and halls whose owners have lost their names
## (docs/BOOK7_LOST_NAMES.md). The narrator's lines are the story file's own sentences.

const ART := "res://worlds/books/lost_names/art/%s.png"
const STEP := 1700.0
const LAST := 6

var _talking := false
var _done := false
var _queue: Array = []

func _ready() -> void:
	super()
	_behind(-30, 0.05, func(n: Node2D): Painted.sky(n, Painted.of(ART, "sky"), Color(0.24, 0.15, 0.2), -330.0))
	_behind(-29, 0.45, func(n: Node2D): _stones(n, 0.8, Color(0.62, 0.46, 0.46), width * 0.45 + 1300.0, func(_x): return true))
	wanderer.get_node("Camera").zoom = Vector2.ONE
	$UI/DialogueBox.finished.connect(_on_talk_finished)

## a layer that slides past more slowly the further off it is
func _behind(z: int, slide: float, paint: Callable) -> void:
	var p := Parallax2D.new()
	p.z_index = z
	p.scroll_scale = Vector2(slide, 1)
	var n := Node2D.new()
	n.draw.connect(paint.bind(n))
	p.add_child(n)
	add_child(p)

## tablets standing in the field, wherever `clear` lets them
func _stones(n: Node2D, k: float, tint: Color, to: float, clear: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(k * 10.0)
	var x := 60.0
	while x < to:
		var i := rng.randi_range(0, 3)
		if clear.call(x):
			Painted.stand(n, Painted.of(ART, "stone%d" % i), Vector2(x, 604.0 if n != self else floor_at(x) + 4.0), [190.0, 270.0, 150.0, 330.0][i] * k, tint, rng.randf() < 0.5)
		x += rng.randf_range(110.0, 260.0)

## where a tablet may stand on his own floor: not in a hall, nor where the floor rises or drops
func _clear(x: float) -> bool:
	for h in _halls:
		if x > h.position.x and x < h.position.x + STEP - 130.0:
			return false
	return _ways.all(func(w): return x < w.position.x - 60.0 or x > w.position.x + WayBetween.WIDE + 60.0)

func region() -> Strata.Kind:
	return Strata.Kind.TABLETS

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
	say(DialogueLines.NAMES_END)
	if not ProgressManager.book(book_id).completed:
		ProgressManager.book(book_id).completed = true
		ProgressManager.save_game()
		_done = true

## which hall he is in
func place() -> int:
	return mini(hall_at(wanderer.global_position.x, STEP), LAST)

func _process(_delta: float) -> void:
	if wanderer.global_position.x > width or not wanderer.is_on_floor():
		return
	var k := place()
	var lines: Dictionary = {-1: DialogueLines.NAMES_ARRIVE, 1: DialogueLines.NAMES_SOUND, 2: DialogueLines.NAMES_THINGS, 5: DialogueLines.NAMES_WHITE}
	if lines.has(k) and not event("place%d" % k):
		ProgressManager.set_event(book_id, "place%d" % k, true)
		say(lines[k])

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_stones(self, 1.0, Color(0.85, 0.75, 0.74), width, _clear)
	for r in ground:
		if r.size.x > 60.0 and r.end.x <= width:
			var y := r.position.y
			draw_polygon(PackedVector2Array([Vector2(r.position.x, y - 260), Vector2(r.end.x, y - 260), Vector2(r.end.x, y), Vector2(r.position.x, y)]), PackedColorArray([Color(0.75, 0.5, 0.45, 0), Color(0.75, 0.5, 0.45, 0), Color(0.62, 0.4, 0.38, 0.5), Color(0.62, 0.4, 0.38, 0.5)]))
	for h: Node in get_children():                 # behind each hall its great shelf
		if h is NamesHall and h.pages == 0:
			var left: float = h.position.x + h.first - NamesHall.WIDE * 0.5 - 24.0
			var up: float = NamesHall.ROW * h.rows + 10.0
			Painted.tile(self, Painted.of(ART, "slab"), Rect2(left, h.position.y - up, NamesHall.WIDE * h.cols + 48.0, up), Color(0.62, 0.58, 0.6))
			Painted.slab(self, Rect2(left - 10, h.position.y - up - 14, NamesHall.WIDE * h.cols + 68.0, 14), Color(0.5, 0.36, 0.34))
	for r in ground:
		if r.size.x > 60.0:
			Strata.lay(self, r, region())
