class_name BlackMirrors
extends BookWorld
## Book 6, "المرايا السوداء": halls of black glass, one after another. What stands before a black mirror is made
## real behind it (docs/BOOK6_BLACK_MIRRORS.md). The narrator's lines are the story file's own sentences.

const ART := "res://worlds/books/black_mirrors/art/%s.png"
const SILVER := Color(0.72, 0.76, 0.84)
const ROSE := Color(0.95, 0.42, 0.52)
const INK := Color(0.02, 0.017, 0.03)
## each hall's name, and the puzzle that settles it
const PLACES := [["ما أمام المرآة", "before"], ["وجه المرآة", "face"], ["مرآتان", "two"], ["الطريق الآخر", "road"],
	["المرآة النائمة", "lying"], ["المرآة الفارغة", "blank"], ["الصورة الواحدة", "ending"]]
const LAST := 6
const FIRST := 500.0           # where the first hall begins, and from each to the next
const STEP := 2500.0

var _place := -1
var _talking := false
var _done := false
var _queue: Array = []

func _ready() -> void:
	super()
	wanderer.get_node("Camera").zoom = Vector2.ONE
	$UI/DialogueBox.finished.connect(_on_talk_finished)

func region() -> Strata.Kind:
	return Strata.Kind.GLASS

func stations() -> Array:
	return range(PLACES.size()).map(func(k): return [Vector2(FIRST + k * STEP - 60.0, 598), PLACES[k][1]])

func solved(i: int) -> bool:
	return ProgressManager.has(book_id, "puzzles", PLACES[i][1])

func mark(i: int) -> void:
	ProgressManager.mark(book_id, "puzzles", PLACES[i][1])

func event(k: String) -> bool:
	return ProgressManager.book(book_id).events.get(k, false)

func set_event(k: String) -> void:
	ProgressManager.set_event(book_id, k, true)

## which hall he is in, the pier before it counted with it
func place() -> int:
	return clampi(floori((wanderer.global_position.x - FIRST + 200.0) / STEP), 0, LAST)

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

func opened(_i: int) -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shake(3.0)

func end() -> void:
	say(DialogueLines.MIRRORS_END)
	if not ProgressManager.book(book_id).completed:
		ProgressManager.book(book_id).completed = true
		ProgressManager.save_game()
		_done = true

## the dark under the floor gives him back beside the mirror's stand at `to`
func back(to: Vector2) -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(wanderer.global_position + Vector2(0, -30), 16, ROSE, 30.0)
	wanderer.global_position = to + Vector2(0, -2)
	wanderer.velocity = Vector2.ZERO
	wanderer.reset_physics_interpolation()
	Sound.play(&"shuffle", to, 0.05, -2.0)

func _process(_delta: float) -> void:
	if wanderer.global_position.x > width:          # in a room off the way: it names itself (SideRoom)
		_place = -1
		return
	if place() == _place or not wanderer.is_on_floor():
		return
	_place = place()
	$UI/HUD.show_title(PLACES[_place][0])
	var lines: Dictionary = {0: DialogueLines.MIRRORS_ARRIVE, 3: DialogueLines.MIRRORS_ROAD, 4: DialogueLines.MIRRORS_PAGE, 5: DialogueLines.MIRRORS_BLANK, 6: DialogueLines.MIRRORS_LAST}
	if lines.has(_place) and not event("place%d" % _place):
		set_event("place%d" % _place)
		say(lines[_place])

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	Painted.tile(self, Painted.of(ART, "back"), Rect2(0, -400, width, 1400), Color(1.25, 1.2, 1.3))
	var x := 190.0
	var n := 0
	while x < width - 300.0:                       # the great mirrors along the walls, no two next to each other alike
		if [$Road, $Page, $Nothing, $GreatMirror].any(func(v): return absf(v.position.x - x) < 210.0):
			x += 330.0
			continue
		var k := n % 3
		SoftGlow.paint(self, Vector2(x, 260), 260.0, Color(0.45, 0.4, 0.62, 0.10))
		Painted.stand(self, Painted.of(ART, "tall%d" % k), Vector2(x, 596), [440.0, 380.0, 410.0][k], Color(0.62, 0.6, 0.7), n % 2 == 1)
		x += 330.0
		n += 1
	for i in PLACES.size() + 1:                    # columns of glass at each hall's two ends
		for off: float in [-46.0, STEP - 354.0]:
			var r := Rect2(FIRST + i * STEP + off - 14, -400, 28, 1000)
			if off > 0.0 or r.position.x < width:
				Painted.tile(self, Painted.of(ART, "slab"), r, Color(0.6, 0.58, 0.68))
				draw_rect(Rect2(r.position, Vector2(2, r.size.y)), Color(SILVER, 0.4))
	draw_polygon(PackedVector2Array([Vector2(0, -400), Vector2(width, -400), Vector2(width, 160), Vector2(0, 160)]), PackedColorArray([Color(INK, 0.9), Color(INK, 0.9), Color(INK, 0), Color(INK, 0)]))
	for r in ground:
		if r.size.x > 60.0:
			Strata.lay(self, r, region())
