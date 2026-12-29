class_name ChildBed
extends SideRoom
## The child's bed. Over it hang the five pictures of what the child fears to lose, lying over one another. The one pulled
## comes to lie on top, and only one order shows the tale as it was. Kept in a tale that can be gone back to, the child sleeps.

const PULLS := [240.0, 360.0, 480.0, 800.0, 920.0]
const BED := 640.0
const UNIT := 38.0
const WIDE := 8
const HIGH := 5
const INK := Sleepers.INK
const RECTS: Array[Rect2i] = [Rect2i(0, 0, 4, 3), Rect2i(2, 1, 4, 3), Rect2i(4, 0, 4, 3), Rect2i(1, 2, 3, 3), Rect2i(3, 2, 4, 3)]
const ANSWER := [2, 4, 1, 0, 3]                    ## the one lying lowest first
var order: Array = [3, 4, 0, 1, 2]
var _spots: Array[Interactable] = []
var _page: Interactable

func _build() -> void:
	guide("child_bed", 60.0)
	if is_solved():
		order = ANSWER.duplicate()
	for i in PULLS.size():
		_spots.append(spot(Vector2(PULLS[i], 0), "احكِها من جديد", func(): pull(i), 40.0))
	_page = spot(Vector2(BED, 0), "احفظ الحكاية", func(): (world as SleeplessChild).end(), 60.0)

func pull(i: int) -> void:
	if is_solved() or order[-1] == i:
		return
	Sound.play(&"page", _spots[i].global_position, 0.1)
	order.erase(i)
	order.append(i)
	if range(WIDE * HIGH).all(func(k): return top(order, k) == top(ANSWER, k)):
		solve()

## whose picture shows in a square, or -1
static func top(of: Array, k: int) -> int:
	for i in range(of.size() - 1, -1, -1):
		if RECTS[of[i]].has_point(Vector2i(k % WIDE, floori(k / float(WIDE)))):
			return of[i]
	return -1

func _tick(_delta: float) -> void:
	for i in _spots.size():
		_spots[i].enabled = not is_solved() and order[-1] != i
	_page.enabled = is_solved() and not ProgressManager.book(world.book_id).completed

func _draw() -> void:
	SoftGlow.paint(self, Vector2(BED, -60), 260.0, Color(1.0, 0.8, 0.5, 0.3 + 0.3 * joined))
	_cards(Vector2(400, -365), order, 1.0)
	_cards(Vector2(760, -365), ANSWER, 0.62)
	Painted.stand(self, Painted.of(SleeplessChild.ART, "bed"), Vector2(BED, 4), 130.0)
	var done: bool = ProgressManager.book(world.book_id).completed
	Painted.stand(self, Painted.of(SleeplessChild.ART, "child_asleep" if done else "child"), Vector2(BED - 14, -44 + (0.0 if done else 2.0 * sin(_t * 2.4))), 54.0)
	for i in PULLS.size():
		var p := Vector2(PULLS[i], 0)
		SoftGlow.paint(self, p + Vector2(0, -30), 60.0, Color(ToldRoom.TINTS[i].lightened(0.3), 0.7 if _spots[i].highlighted else 0.2))
		Painted.stand(self, Painted.of(SleeplessChild.ART, ToldRoom.TOYS[i]), p + Vector2(0, 2), 56.0, Color(0.6, 0.6, 0.65) if order[-1] == i else Color.WHITE)
	if joined > 0.0:
		sheet(Vector2(BED + 72, -84))

## the pictures lying over one another; the smaller lot is the tale as it was
func _cards(o: Vector2, of: Array, k: float) -> void:
	var u := UNIT * k
	var all := Rect2(o, Vector2(WIDE, HIGH) * u).grow(9)
	draw_line(all.position + Vector2(20, 0), all.position + Vector2(20, -420), Color(Sleepers.PALE, 0.5), 2.0)
	draw_line(Vector2(all.end.x - 20, all.position.y), Vector2(all.end.x - 20, all.position.y - 420), Color(Sleepers.PALE, 0.5), 2.0)
	draw_rect(all.grow(3), INK)
	draw_rect(all, Color(0.62, 0.44, 0.36) if k == 1.0 else Color(0.95, 0.78, 0.46))
	draw_rect(Rect2(o, Vector2(WIDE, HIGH) * u), Color(0.1, 0.09, 0.17))
	for i: int in of:
		var r := Rect2(o + Vector2(RECTS[i].position) * u, Vector2(RECTS[i].size) * u)
		draw_rect(r, ToldRoom.TINTS[i].darkened(0.12))
		draw_rect(r.grow(-2), INK, false, 2.0)
		Painted.mid(self, Painted.of(SleeplessChild.ART, ToldRoom.TOYS[i]), r.get_center(), u * 1.9)
