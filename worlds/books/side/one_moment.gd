extends SideRoom
## The hidden room of the sleeping city: eight bells, each to be rung once, and the whole city awake at the end of
## them, all together (tools/find_one_moment.py). Otherwise it goes back to sleep.

const SPOTS := 270.0
const GAP := 96.0
@export var bells: Array = []
@export var most: Array = []
@export var shout := {}
var houses: Sleepers
var rung: Array[int] = []
var _over := 0.0
var _spots: Array[Interactable] = []

func _build() -> void:
	gaze = 60.0
	houses = Sleepers.new(most, shout)
	guide("one_moment", 130.0)
	spot(Vector2(196, 0), "ابدأ من جديد", again, 30.0)
	for i in bells.size():
		_spots.append(spot(Vector2(SPOTS + i * GAP, 0), "دق الجرس", func(): ring(i), 36.0))

func again() -> void:
	if not is_solved():
		houses.rest()
		rung.clear()
		_over = 0.0

func ring(i: int) -> void:
	if is_solved() or i in rung or _over > 0.0:
		return
	rung.append(i)
	Sound.play([&"bell_a", &"bell_b", &"bell_c", &"bell_d", &"bell_e"][bells[i][0]], global_position + Vector2(SPOTS + i * GAP, -50))
	houses.noise(bells[i])
	if rung.size() == bells.size():
		if range(most.size()).all(func(h): return houses.awake(h)):
			solve()
		else:
			_over = 1.6

func _tick(delta: float) -> void:
	for i in _spots.size():
		_spots[i].enabled = not is_solved() and _over <= 0.0 and not i in rung
	if _over > 0.0:
		_over -= delta
		if _over <= 0.0:
			Sound.play(&"shuffle", global_position + Vector2(640, -200))
			again()
	if is_solved():
		houses.lit.assign(most)

func _paint() -> void:
	houses.paint(self, Vector2(SPOTS + GAP * 3.5, -330), _t)
	for i in bells.size():
		var p := Vector2(SPOTS + i * GAP, 0)
		var done := i in rung or is_solved()
		SoftGlow.paint(self, p + Vector2(0, -44), 56.0, Color(1.0, 0.85, 0.5, 0.5 if _spots[i].highlighted else 0.0))
		Painted.stand(self, Painted.of(SleepingCity.ART, "bell"), p + Vector2(0, 2), 80.0, Color(0.5, 0.48, 0.5) if done else Color.WHITE)
		Sleepers.marks(self, bells[i], p + Vector2(0, -96), 8.0)
		var k := rung.find(i)
		for d in k + 1:                       # when it was rung, told in strokes
			draw_line(p + Vector2(-16 + d * 4.6, -122), p + Vector2(-16 + d * 4.6, -132), Sleepers.PALE, 2.5)
	Painted.slab(self, Rect2(192, -46, 8, 46), Color(0.5, 0.4, 0.38))
	draw_arc(Vector2(196, -56), 9.0, 0.6, TAU, 16, Sleepers.PALE, 3.5, true)
	sheet(Vector2(length - 110.0, -110))
