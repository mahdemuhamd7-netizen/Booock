class_name Tomorrow
extends BookWorld
## Book 3, "الغد": a world that offers no single future. Through a dawn arch the Wanderer walks into the
## tomorrow of the place he stands in, as it will be after the small choices he makes today; only today can
## anything be changed, and tomorrow shows what came of it. Seven places, each its own kind of puzzle
## (docs/BOOK3_TOMORROW.md). The narrator's lines are the story file's own sentences.

signal turned(ahead: bool)

const DAWN := Color(1.0, 0.78, 0.52)        # tomorrow's first light
const NIGHT := Color(0.56, 0.64, 0.86)      # the last of tonight, today
const TODAY_SHADE := Color(0.74, 0.8, 0.98)
const TOMORROW_SHADE := Color(1.0, 0.96, 0.9)
## where each place begins, its name, and the puzzle that settles it
const PLACES := [[0.0, "باب الغد", "gate"], [1100.0, "المفترق", "fork"], [2600.0, "ورشة البنّاء", "yard"],
	[3800.0, "ممر الخطر", "danger"], [5000.0, "ساحة العربات", "square"], [6200.0, "ساعة الفجر", "clock"],
	[7300.0, "الغرفة الأخيرة", "pages"]]
const NODES := ["Gate", "Fork", "Yard", "Danger", "Square", "Clock", "Pages"]
const HINT_AFTER := 110.0    # seconds in a place before help begins: a stir, then a trail, then the answer drawn

var ahead := false            ## standing in tomorrow
var waited: Array[float] = []
var _place := -1
var _talking := false
var _queue: Array = []
var _shade := CanvasModulate.new()
var _tween: Tween

func _ready() -> void:
	add_to_group("tomorrow")
	super()
	wanderer.get_node("Camera").zoom = Vector2.ONE
	waited.resize(PLACES.size())
	$UI/DialogueBox.finished.connect(_on_talk_finished)
	_shade.color = TODAY_SHADE
	add_child(_shade)

func solved(i: int) -> bool:
	return ProgressManager.has(book_id, "puzzles", PLACES[i][2])

func mark(i: int) -> void:
	ProgressManager.mark(book_id, "puzzles", PLACES[i][2])

func event(k: String) -> bool:
	return ProgressManager.book(book_id).events.get(k, false)

func set_event(k: String) -> void:
	ProgressManager.set_event(book_id, k, true)

func place() -> int:
	var i := PLACES.size() - 1
	while i > 0 and wanderer.global_position.x < PLACES[i][0]:
		i -= 1
	return i

## Through the dawn arch: into tomorrow, or back to today.
func cross() -> void:
	ahead = not ahead
	turned.emit(ahead)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_shade, "color", TOMORROW_SHADE if ahead else TODAY_SHADE, 0.6)
	$UI/HUD.show_title("الغد" if ahead else "اليوم")
	Sound.play(&"reveal", wanderer.global_position, 0.05, -2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(wanderer.global_position + Vector2(0, -40), 120.0, DAWN if ahead else NIGHT)
		fx.motes(wanderer.global_position + Vector2(0, -40), 18, DAWN if ahead else NIGHT, 50.0)
	if not event("crossed"):
		set_event("crossed")

func hinting(i: int) -> bool:
	return hint_level(i) >= 3

func hint_level(i: int) -> int:
	return help_level(waited[i], solved(i), HINT_AFTER)

func hint_place() -> int:
	return place()

func hint_target(i: int) -> Vector2:
	var n := get_node_or_null(NODES[i])
	if n and n.has_method("hint_spot"):
		return n.hint_spot()
	return Vector2(PLACES[i][0] + 300.0, 560.0)

func say(lines: Array) -> void:
	if _talking:
		_queue.append(lines)
		return
	_talking = true
	wanderer.frozen = true
	$Interactor.blocked = true
	$UI/TouchControls.visible = false
	$UI/DialogueBox.open(lines)

func _say(lines: Array) -> void:
	say(lines)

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
	if ProgressManager.book(book_id).completed and place() == PLACES.size() - 1:
		$UI/HUD.show_title("اكتمل الكتاب")

func _process(delta: float) -> void:
	if not solved(place()):
		waited[place()] += delta
	if place() != _place:
		_place = place()
		$UI/HUD.show_title(PLACES[_place][1])
		if _place == 0 and not event("arrived") and not _talking:
			set_event("arrived")
			say(DialogueLines.TOMORROW_ARRIVE)

func _draw() -> void:
	var sk := Sketch.new()
	var lips := Sketch.new()
	for r in ground:
		Textures.rect(self, r, ground_colour, 0.6, sk)
		if r.size.x < 70.0 and r.size.y > 200.0:
			continue
		lips.rect(Rect2(r.position, Vector2(r.size.x, 4)), edge_colour.darkened(0.3))
		lips.line(r.position, Vector2(r.end.x, r.position.y), edge_colour, 2.0)
	sk.flush(self, "ground")
	lips.flush(self, "lips")
