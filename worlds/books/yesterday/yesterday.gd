class_name Yesterday
extends BookWorld
## Book 2, "أمس": a town where the traces of the past show before the events that left them. A touch sends
## one thing back to how it stood yesterday, and only one: send another back and the first returns to today.
## Seven places, each its own kind of puzzle (docs/BOOK2_YESTERDAY.md). The narrator's lines are the story
## file's own sentences.

const DUSK := Color(0.96, 0.62, 0.42)       # the low sun of yesterday
const TRACE := Color(0.72, 0.8, 0.94)       # what a trace of the past looks like
## where each place begins, its name, and the puzzle that settles it
const PLACES := [[0.0, "باب الوصول", "door"], [920.0, "ساحة الغبار", "dust"],
	[2320.0, "بيت الرسالة", "letter"], [3320.0, "سوق الأمس", "market"],
	[4520.0, "ممر الآثار", "traces"], [6550.0, "غرفة الكسور", "cracks"],
	[7950.0, "غرفة السجل", "record"]]
const HINT_AFTER := 75.0     # seconds in a place before help begins: a stir, then a trail, then the answer drawn
const DOOR_PAST := 960.0      # past the broken door's frame
const RAMP_TOP := Rect2(1900, 320, 160, 40)   # standing here, the square is settled

var held: TraceThing          # the one thing sent back to yesterday just now
var waited: Array[float] = []
var _place := -1
var _talking := false
var _queue: Array = []        # lines waiting while another talk is open

func _ready() -> void:
	add_to_group("yesterday")
	super()
	wanderer.get_node("Camera").zoom = Vector2.ONE
	waited.resize(PLACES.size())
	$UI/DialogueBox.finished.connect(_on_talk_finished)
	if solved(0):
		$Door.fix()
	if solved(1):
		for n in ["Ladder", "Plank", "Cart"]:
			get_node(n).fix()
	$Record.read.connect(_on_record_read)
	$House.read_letter.connect(func(): say(DialogueLines.YESTERDAY_LETTER))
	$House.solved.connect(func(): say(DialogueLines.YESTERDAY_ORDER))
	$Corridor.leaked.connect(func(): if not event("leak"):
		set_event("leak")
		say(DialogueLines.YESTERDAY_LEAK))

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

func hinting(i: int) -> bool:
	return hint_level(i) >= 3

func hint_level(i: int) -> int:
	return help_level(waited[i], solved(i), HINT_AFTER)

func hint_place() -> int:
	return place()

## what each place's puzzle turns on, where the help points
const HINT_AT := [["Door", Vector2.ZERO], ["Cart", Vector2.ZERO], ["House", Vector2(130, 0)], ["Market", Vector2(200, 0)],
	["Corridor", Vector2(280, 0)], ["Cracks", Vector2(330, 0)], ["Candle", Vector2.ZERO]]

func hint_target(i: int) -> Vector2:
	var n := get_node_or_null(String(HINT_AT[i][0])) as Node2D
	if n and n.has_method("hint_spot"):
		return n.hint_spot()
	return (n.global_position if n else Vector2(PLACES[i][0] + 300.0, 600.0)) + HINT_AT[i][1]

## The touch: this goes back to yesterday, and whatever went back before it comes home to today.
func restore(t: TraceThing) -> void:
	if held and held != t and is_instance_valid(held) and not held.fixed:
		held.go_back(false)
	held = t
	t.go_back(true)

func say(lines: Array) -> void:
	if _talking:
		_queue.append(lines)
		return
	_talking = true
	wanderer.frozen = true
	$Interactor.blocked = true
	$UI/TouchControls.visible = false
	$UI/DialogueBox.open(lines)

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

func talking() -> bool:
	return _talking

func _on_record_read() -> void:
	say(DialogueLines.YESTERDAY_RECORD)
	if not ProgressManager.book(book_id).completed:
		ProgressManager.book(book_id).completed = true
		set_event("record")
		ProgressManager.save_game()

## Through the doorway the door was whole; the sound of its breaking reaches him only now.
func _door_heard() -> void:
	await get_tree().create_timer(1.6).timeout
	Sound.play(&"floor_break", wanderer.global_position + Vector2(-120, -60), 0.02, 2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shake(5.0)
		fx.shards(Rect2(Vector2(880, 400), Vector2(40, 200)), 14, Color(0.3, 0.22, 0.16))
	await get_tree().create_timer(0.7).timeout
	say(DialogueLines.YESTERDAY_DOOR)

func _process(delta: float) -> void:
	var at := wanderer.global_position
	if not solved(0) and at.x > DOOR_PAST and wanderer.is_on_floor():
		mark(0)
		$Door.fix()
		_door_heard()
	if not solved(1) and RAMP_TOP.has_point(at) and wanderer.is_on_floor():
		mark(1)
		for n in ["Ladder", "Plank", "Cart"]:
			get_node(n).fix()
	if not solved(i_of("record")) and $Record.open:
		mark(i_of("record"))
	if not solved(place()):
		waited[place()] += delta
	if place() != _place:
		_place = place()
		$UI/HUD.show_title(PLACES[_place][1])
		# the corridor is read print by print, so the view comes closer there; the room of cracks is planned
		# as a whole, so its floor is lifted clear of the touch buttons
		var key: String = PLACES[_place][2]
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tw.tween_property(wanderer.get_node("Camera"), "zoom", Vector2.ONE * (1.4 if key == "traces" else 1.0), 0.8)
		tw.tween_property(wanderer.get_node("Camera"), "offset:y", 75.0 if key == "cracks" else 0.0, 0.8)
		if _place == 0 and not event("arrived") and not _talking:
			set_event("arrived")
			say(DialogueLines.YESTERDAY_ARRIVE)

func i_of(key: String) -> int:
	for i in PLACES.size():
		if PLACES[i][2] == key:
			return i
	return -1

func _draw() -> void:
	# the boards and their seams are in the wood itself (Textures); here the sunlit lip and the dust
	var sk := Sketch.new()
	var lips := Sketch.new()
	for r in ground:
		Textures.rect(self, r, ground_colour, 0.6, sk)
		if r.size.x < 70.0 and r.size.y > 200.0:
			continue                                   # walls stay plain
		lips.rect(Rect2(r.position, Vector2(r.size.x, 4)), edge_colour.darkened(0.3))
		lips.line(r.position, Vector2(r.end.x, r.position.y), edge_colour, 2.0)
		# dust gathers along each edge: the town has stood still since yesterday
		var x := r.position.x + 6.0
		var k := 0
		while x < r.end.x - 6.0:
			var h := 1.5 + fmod(sin(x * 0.37) * 43758.5, 1.0) * 2.5
			lips.line(Vector2(x, r.position.y + 2), Vector2(x + 7, r.position.y + 2), Color(TRACE, 0.08 + 0.04 * (k % 3)), absf(h))
			x += 11.0
			k += 1
	sk.flush(self, "ground")
	lips.flush(self, "lips")
