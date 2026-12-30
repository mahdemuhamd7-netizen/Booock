class_name WayDoor
extends Interactable
## A small stone door that leads somewhere else in the same book. One kind stands beside a hard puzzle and
## leads to another puzzle, whose far door comes out behind what the hard one holds shut. The other kind is
## sealed: it has a slot for each of the book's hidden pages, and opens once they have all been found.

const STONE := Color(0.24, 0.21, 0.2)
const GOLD := Color(0.97, 0.74, 0.44)

@export var to := Vector2.ZERO                ## where he comes out
@export var view := Vector2.ZERO              ## the camera's left and right limits there
@export var items: PackedStringArray = []     ## the hidden pages it waits for
@export var needs := ""                       ## the puzzle it waits for
@export var says := "ادخل"
var _t := 0.0

func _ready() -> void:
	reach = 34.0
	prompt = says if is_open() else "اقرأ"

func _has(list: String, key: String) -> bool:
	return ProgressManager.has(WorldManager.current_id(), list, key)

func is_open() -> bool:
	return (needs == "" or _has("puzzles", needs)) and Array(items).all(func(k): return _has("items", k))

## what a shut one says of itself, as the seals of the wings do
func why() -> String:
	if not items.is_empty():
		return tr("ينفتح بعد أن تجد الصفحات المخفية في هذا الكتاب. وجدت %d من %d.") % [Array(items).filter(func(k): return _has("items", k)).size(), items.size()]
	return "طريق مختصر بين أول الكتاب ووسطه. ينفتح وحده حين تبلغ وسط الكتاب." if name in [&"ShortIn", &"ShortOut"] else "مغلق حتى يُحلّ ما هنا."

func use(by: Node) -> void:
	var w := by as Wanderer
	if w == null:
		return
	if not is_open():
		var book := get_parent()
		book.call("say" if book.has_method("say") else "_say", [{"who": "", "text": why()}])
		return
	w.global_position = to
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	var cam := w.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.limit_left = int(view.x)
		cam.limit_right = int(view.y)
		cam.reset_smoothing.call_deferred()
	Sound.play(&"gate", to, 0.05, -4.0)
	used.emit(by)

func _process(delta: float) -> void:
	_t += delta
	prompt = says if is_open() else "اقرأ"
	if OnScreen.near(self, 500.0):
		queue_redraw()

func _draw() -> void:
	var on := is_open()
	var arch := PackedVector2Array()
	for i in 13:
		arch.append(Vector2(0, -76) + Vector2.from_angle(PI + i * PI / 12.0) * 22.0)
	arch.append(Vector2(22, 0))
	arch.append(Vector2(-22, 0))
	Painted.cut(self, arch, Color(0.03, 0.025, 0.03))
	if on:
		SoftGlow.paint(self, Vector2(0, -46), 60.0 + (16.0 if highlighted else 0.0), Color(GOLD, 0.24 + 0.05 * sin(_t * 1.8)))
		for k in 3:       # the first steps of a stair going in
			Painted.slab(self, Rect2(-18 + k * 4, -6.0 - k * 7.0, 36 - k * 8, 4), STONE.lightened(0.12 - k * 0.04))
	else:
		Painted.slab(self, Rect2(-20, -74, 40, 74), STONE.darkened(0.35))
		draw_line(Vector2(0, -96), Vector2(0, 0), STONE.darkened(0.6), 2.0)
	Painted.stand(self, Painted.city("arch"), Vector2(0, 2), 128.0)
	# one slot for each hidden page, filled as it is found
	for i in items.size():
		var a := PI + (i + 0.5) * PI / items.size()
		var c := Vector2(0, -76) + Vector2.from_angle(a) * 42.0
		var got := _has("items", items[i])
		if got:
			SoftGlow.paint(self, c, 20.0, Color(GOLD, 0.35))
		Painted.slab(self, Rect2(c - Vector2(5, 7), Vector2(10, 14)), Color(0.93, 0.89, 0.8) if got else Color(0.05, 0.04, 0.05))
		draw_rect(Rect2(c - Vector2(5, 7), Vector2(10, 14)), STONE.lightened(0.2), false, 1.5)
