class_name StoppedClocks
extends BookWorld
## Book 1, "الساعات المتوقفة": a city whose clocks stopped at five to midnight. Each clock put right sets
## its own quarter moving again. In the square of the moment three townsfolk repeat one movement; noticing
## how each one differs opens the way to the bell tower, and the torn page at its top ends the book
## (docs/BOOK1_STOPPED_CLOCKS.md). The narrator's lines are the story file's own sentences.

const BRONZE := Color(0.92, 0.68, 0.36)
## where each quarter begins, its name, and the puzzle that wakes it
const QUARTERS := [[0.0, "بوابة المدينة", "clock_gate"], [1560.0, "ساحة الظل", "clock_shadow"],
	[3060.0, "غرف الرمل", "clock_sand"], [6130.0, "ساحة اللحظة", "clock_moments"],
	[7130.0, "القناة الساكنة", "bridge"], [8130.0, "جدار العتبات", "wall_beams"],
	[8830.0, "ساحة البرج", "fountain_drops"], [9630.0, "برج الأجراس", "clock_bells"],
	[11160.0, "قاعة الرقّاص", "pendulum"], [11960.0, "غرفة التروس", "gear_chain"],
	[12760.0, "غرفة ضوء القمر", "moon_mirrors"], [13560.0, "وجه الساعة", "clock_face"]]
const BELLS := 7             # the bell tower's quarter
const BRIDGE_DONE_X := 7800.0   # the far bank of the canal
const HINT_AFTER := 75.0     # seconds in a quarter before help begins: a stir, then a trail, then the answer drawn

var waited: Array[float] = []     # seconds spent in each quarter while its puzzle stands
var awake: Array[float] = []      # 0 still, 1 moving: eases up once a quarter's clock is right
var _quarter := -1

var _talking := false

func _ready() -> void:
	super()
	wanderer.get_node("Camera").zoom = Vector2.ONE      # a city needs more room than a test page
	waited.resize(QUARTERS.size())
	awake.resize(QUARTERS.size())
	for i in QUARTERS.size():
		awake[i] = 1.0 if solved(i) else 0.0
	for n in ["Moment1", "Moment2", "Moment3"]:
		get_node(n).noticed.connect(_on_noticed)
	$TornPage.read.connect(_on_page_read)
	$Bells.solved.connect(_late_page)
	$UI/DialogueBox.finished.connect(_on_talk_finished)
	$Watch.used.connect(func(_by): $UI/HUD.show_title("لگيت ساعة جيب: إيقاف الزمن"))
	_late_page()

## The secret: back at the city gate once the bells have set time going, a page lies where nothing was.
func _late_page() -> void:
	var p := get_node_or_null("LatePage")
	if p == null:
		return
	var here := solved(BELLS)
	p.visible = here
	p.monitoring = here
	p.set_meta("secret", true)

func noticed_count() -> int:
	var n := 0
	for k in ["moment_1", "moment_2", "moment_3"]:
		n += int(ProgressManager.has(book_id, "puzzles", k))
	return n

func _event(key: String) -> bool:
	return ProgressManager.book(book_id).events.get(key, false)

func _on_noticed(_id: String) -> void:
	$UI/HUD.show_title(tr("لاحظت اختلافاً: %d من %d") % [noticed_count(), 3])
	if noticed_count() == 3 and not solved(3):
		ProgressManager.mark(book_id, "puzzles", "clock_moments")
		_say(DialogueLines.STOPPED_CLOCKS_NOTICED)

func _on_page_read() -> void:
	_say(DialogueLines.STOPPED_CLOCKS_PAGE)
	if not ProgressManager.book(book_id).completed:
		ProgressManager.book(book_id).completed = true
		ProgressManager.set_event(book_id, "torn_page", true)
		ProgressManager.save_game()

func _say(lines: Array) -> void:
	_talking = true
	wanderer.frozen = true
	$Interactor.blocked = true
	$UI/TouchControls.visible = false
	$UI/DialogueBox.open(lines)

func _on_talk_finished() -> void:
	await get_tree().create_timer(0.25).timeout
	_talking = false
	wanderer.frozen = false
	$Interactor.blocked = false
	$UI/TouchControls.visible = true
	if ProgressManager.book(book_id).completed and wanderer.global_position.x > QUARTERS[BELLS][0]:
		$UI/HUD.show_title("اكتمل الكتاب")

func solved(i: int) -> bool:
	return ProgressManager.has(book_id, "puzzles", QUARTERS[i][2])

func quarter() -> int:
	var i := QUARTERS.size() - 1
	while i > 0 and wanderer.global_position.x < QUARTERS[i][0]:
		i -= 1
	return i

func hinting(i: int) -> bool:
	return hint_level(i) >= 3

func hint_level(i: int) -> int:
	return help_level(waited[i], solved(i), HINT_AFTER)

func hint_place() -> int:
	return quarter()

## what each quarter's puzzle turns on, where the help points
const HINT_AT := [["Lever", Vector2.ZERO], ["HourWheel", Vector2.ZERO], ["SandLever", Vector2.ZERO], ["Moment2", Vector2.ZERO],
	["Canal", Vector2(290, 160)], ["WallMachine", Vector2.ZERO], ["Fountain", Vector2.ZERO], ["Bells", Vector2.ZERO],
	["Pendulum", Vector2(0, 500)], ["Gears", Vector2.ZERO], ["Mirrors", Vector2(400, 0)], ["Dial", Vector2.ZERO]]

func hint_target(i: int) -> Vector2:
	var n := get_node_or_null(String(HINT_AT[i][0])) as Node2D
	return (n.global_position if n else Vector2(QUARTERS[i][0] + 300.0, 600.0)) + HINT_AT[i][1]

func _process(delta: float) -> void:
	# across the canal on the plates, the machine is set right and the plates stay up
	var at := wanderer.global_position
	if not solved(4) and at.x > BRIDGE_DONE_X and at.x < BRIDGE_DONE_X + 300.0 and at.y < 610.0:
		ProgressManager.mark(book_id, "puzzles", "bridge")
	# up the wall of ledges: once he stands on its top, the ledges stay out for good
	if not solved(5) and at.x > 8455.0 and at.x < 8505.0 and at.y < 142.0 and wanderer.is_on_floor():
		ProgressManager.mark(book_id, "puzzles", "wall_beams")
	for i in QUARTERS.size():
		awake[i] = move_toward(awake[i], 1.0 if solved(i) else 0.0, delta * 0.6)
	if not solved(quarter()):
		waited[quarter()] += delta
	if quarter() != _quarter:
		_quarter = quarter()
		$UI/HUD.show_title(QUARTERS[_quarter][1])
		if _quarter == 3 and not _event("arrived") and not _talking:   # the townsfolk are here: the story's opening
			ProgressManager.set_event(book_id, "arrived", true)
			_say(DialogueLines.STOPPED_CLOCKS_ARRIVE)

func _draw() -> void:
	for r in ground:
		Textures.rect(self, r, ground_colour)
		if r.size.y > 300.0 and r.size.x < 100.0:
			continue                                     # the walls at the ends stay plain
		# paving: a bright worn lip, then courses of stone
		draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), edge_colour.darkened(0.35))
		draw_line(r.position, Vector2(r.end.x, r.position.y), edge_colour, 2.0)
		var y := r.position.y + 34.0
		var row := 0
		while y < minf(r.end.y, 800.0):
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), ground_colour.lightened(0.09), 1.5)
			var x := r.position.x + 40.0 + 40.0 * (row % 2)
			while x < r.end.x:
				draw_line(Vector2(x, y - 34.0), Vector2(x, y), ground_colour.lightened(0.06), 1.5)
				x += 80.0
			y += 34.0
			row += 1
