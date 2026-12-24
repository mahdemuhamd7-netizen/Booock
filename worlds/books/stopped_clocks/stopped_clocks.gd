class_name StoppedClocks
extends BookWorld
## Book 1, "الساعات المتوقفة": a city whose clocks stopped at five to midnight. Each clock put right sets
## its own quarter moving again. Built so far: all but the great clock (docs/BOOK1_STOPPED_CLOCKS.md).

const BRONZE := Color(0.92, 0.68, 0.36)
## where each quarter begins, its name, and the puzzle that wakes it
const QUARTERS := [[0.0, "بوابة المدينة", "clock_gate"], [1560.0, "ساحة الظل", "clock_shadow"],
	[3060.0, "غرف الرمل", "clock_sand"], [6130.0, "برج الأجراس", "clock_bells"]]
const HINT_AFTER := 90.0     # seconds in a quarter before the picture itself begins to help

var waited := [0.0, 0.0, 0.0, 0.0]     # seconds spent in each quarter while its puzzle stands
var awake := [0.0, 0.0, 0.0, 0.0]      # 0 still, 1 moving: eases up once a quarter's clock is right
var _quarter := -1

func _ready() -> void:
	super()
	wanderer.get_node("Camera").zoom = Vector2.ONE      # a city needs more room than a test page
	for i in QUARTERS.size():
		awake[i] = 1.0 if solved(i) else 0.0

func solved(i: int) -> bool:
	return ProgressManager.has(book_id, "puzzles", QUARTERS[i][2])

func quarter() -> int:
	var i := QUARTERS.size() - 1
	while i > 0 and wanderer.global_position.x < QUARTERS[i][0]:
		i -= 1
	return i

func hinting(i: int) -> bool:
	return waited[i] > HINT_AFTER and not solved(i)

func _process(delta: float) -> void:
	for i in QUARTERS.size():
		awake[i] = move_toward(awake[i], 1.0 if solved(i) else 0.0, delta * 0.6)
	if not solved(quarter()):
		waited[quarter()] += delta
	if quarter() != _quarter:
		_quarter = quarter()
		$UI/HUD.show_title(QUARTERS[_quarter][1])

func _draw() -> void:
	for r in ground:
		draw_rect(r, ground_colour)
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
