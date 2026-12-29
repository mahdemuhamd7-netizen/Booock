class_name WaitingSeat
extends SideRoom
## The seat at the heart of the garden, where someone waited for another to come back. What stood round it is out of its
## place. A board over each place keeps the marks of what stood there at one time or another; only one laying out of the
## things agrees with them all. Then the page shows.

const THINGS := ["lamp", "cup", "tome", "case", "pot", "watch"]
const PLACES := [180.0, 300.0, 420.0, 760.0, 880.0, 1000.0]
const SEAT := 590.0
const MARK := Color(1.0, 0.95, 0.76)
## the marks in each place, by thing
const MARKS := [[0, 1, 2, 3], [0, 2, 4, 5], [5], [0, 3, 4, 5], [0, 5], [0, 3, 5]]
const ANSWER := [1, 2, 5, 4, 0, 3]
var order: Array = [3, 0, 1, 2, 5, 4]
var held := -1
var _spots: Array[Interactable] = []
var _page: Interactable

func _build() -> void:
	guide("waiting", 60.0)
	if is_solved():
		order = ANSWER.duplicate()
	for i in PLACES.size():
		_spots.append(spot(Vector2(PLACES[i], 0), "بدّل مكانه", func(): swap(i), 40.0))
	_page = spot(Vector2(SEAT, 0), "اقرأ الصفحة", func(): (world as LastGarden).end(), 60.0)

func swap(i: int) -> void:
	if is_solved():
		return
	Sound.play(&"tap", _spots[i].global_position, 0.05)
	if held < 0:
		held = i
		return
	var a: int = order[held]
	order[held] = order[i]
	order[i] = a
	held = -1
	if range(6).all(func(k): return order[k] in MARKS[k]):
		solve()

func _tick(_delta: float) -> void:
	for s in _spots:
		s.enabled = not is_solved()
	_page.enabled = is_solved() and not ProgressManager.book(world.book_id).completed

func _draw() -> void:
	SoftGlow.paint(self, Vector2(SEAT, -90), 240.0, Color(1.0, 0.94, 0.7, 0.3 + 0.3 * joined))
	Painted.stand(self, Painted.of(LastGarden.ART, "seat"), Vector2(SEAT, 4), 170.0)
	for i in PLACES.size():
		var p := Vector2(PLACES[i], 0)
		SoftGlow.paint(self, p + Vector2(0, -36), 58.0, Color(1.0, 0.9, 0.66, 0.6 if _spots[i].highlighted else 0.0))
		draw_rect(Rect2(p + Vector2(-46, -190), Vector2(92, 74)), Color(0.1, 0.13, 0.15, 0.94))
		draw_rect(Rect2(p + Vector2(-46, -190), Vector2(92, 74)), Color(MARK, 0.6), false, 2.0)
		for t: int in MARKS[i]:
			_mark(t, p + Vector2(0, -153))
		Painted.stand(self, Painted.of(LastGarden.ART, THINGS[order[i]]), p + Vector2(0, 3 - (26 if held == i else 0)), 72.0)
	if joined > 0.0:
		sheet(Vector2(SEAT, -92))

## the mark a thing leaves under it, all of them laid over one another in a place
func _mark(t: int, p: Vector2) -> void:
	var c := Color(MARK, 0.9)
	match t:
		0: draw_arc(p, 31.0, 0, TAU, 32, c, 2.5, true)                                  # the lamp: a wide ring
		1: draw_arc(p, 10.0, 0, TAU, 20, c, 2.5, true)                                  # the cup: a small one
		2: draw_rect(Rect2(p - Vector2(34, 11), Vector2(68, 22)), c, false, 2.5)         # the book: a long flat box
		3: draw_polyline(PackedVector2Array([p + Vector2(-26, -26), p + Vector2(26, -26), p + Vector2(26, 26), p + Vector2(-26, 26), p + Vector2(-26, -26)]), c, 2.5, true)   # the case: a square
		4: draw_polyline(PackedVector2Array([p + Vector2(0, -31), p + Vector2(31, 0), p + Vector2(0, 31), p + Vector2(-31, 0), p + Vector2(0, -31)]), c, 2.5, true)          # the pot: a square on its corner
		5:                                                                              # the watch: a dot and its chain
			draw_circle(p + Vector2(-22, 0), 5.0, c)
			for k in 5:
				draw_circle(p + Vector2(-10 + k * 9, 0), 2.2, c)
