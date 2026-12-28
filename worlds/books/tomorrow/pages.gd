extends MorrowPlace
## 7. The last room. Three lecterns, and on them three pages with pictures of the library that do not agree.
## The first lies there on any day: a library shut, where nothing changes. The second is only there
## tomorrow: a library open, and in danger. The third is there tomorrow only if the loose leaves scattered on
## the floor are gathered today, and only after the first two are read: a library being built again, by new rules. Read, each gives the story's own
## words; nothing is decided here.

const STANDS := [200.0, 420.0, 640.0]
var gathered := false
var _read := [false, false, false]
var _reads: Array[Interactable] = []

func _build() -> void:
	for i in 3:
		var k := i
		var t := Interactable.new()
		t.prompt = "اقرأ"
		t.reach = 44.0
		t.position = Vector2(STANDS[i], 0)
		add_child(t)
		t.used.connect(func(_by): _read_page(k))
		_reads.append(t)
	var leaves := choice(Vector2(530, 0), "اجمع الأوراق", func(): _gather())
	leaves.set_meta("leaves", true)
	arch(Vector2(90, 0))
	for i in 3:
		_read[i] = world.event("page%d" % (i + 1))

func _gather() -> void:
	gathered = true
	Sound.play(&"page", global_position + Vector2(530, -10), 0.05, -2.0)
	for c in _choices:
		if c.has_meta("leaves"):
			c.visible = false

func there(i: int) -> bool:
	match i:
		0: return true
		1: return ahead() or _read[1]
		_: return (ahead() and gathered and _read[0] and _read[1]) or _read[2]

func _read_page(i: int) -> void:
	var lines: Array = []
	if not world.event("room"):
		world.set_event("room")
		lines.append_array(DialogueLines.TOMORROW_ROOM)
	lines.append_array([DialogueLines.TOMORROW_PAGE1, DialogueLines.TOMORROW_PAGE2, DialogueLines.TOMORROW_PAGE3][i])
	_read[i] = true
	world.set_event("page%d" % (i + 1))
	if _read[0] and _read[1] and _read[2] and not is_solved():
		lines.append_array(DialogueLines.TOMORROW_END)
		solve()
		ProgressManager.book(world.book_id).completed = true
		ProgressManager.save_game()
	world.say(lines)

func _tick(_delta: float) -> void:
	for i in 3:
		_reads[i].enabled = there(i)

func hint_spot() -> Vector2:
	for i in 3:
		if not _read[i]:
			if there(i):
				return global_position + Vector2(STANDS[i], -60)
			if i == 2 and not gathered:
				return global_position + Vector2(530, -20)
			return global_position + Vector2(90, -60)
	return global_position + Vector2(700, -40)

func _picture(i: int, r: Rect2) -> void:
	var ink := Color(0.24, 0.17, 0.12)
	var b := Rect2(r.position + Vector2(8, 16), Vector2(r.size.x - 16, r.size.y - 24))
	draw_colored_polygon(PackedVector2Array([Vector2(b.position.x - 4, b.position.y), Vector2(b.end.x + 4, b.position.y), Vector2(b.get_center().x, b.position.y - 12)]), ink)
	draw_rect(b, Color(ink, 0.15))
	draw_rect(b, ink, false, 1.5)
	var door := Rect2(b.get_center().x - 6, b.end.y - 16, 12, 16)
	match i:
		0:
			# shut: the door barred, a chain across it
			draw_rect(door, ink)
			draw_line(Vector2(b.position.x + 4, b.end.y - 8), Vector2(b.end.x - 4, b.end.y - 8), Color(0.5, 0.42, 0.3), 2.0)
		1:
			# open, and in danger: the door open, white gaps eating at its walls
			draw_rect(door, Color(1, 0.95, 0.8))
			for k in 3:
				draw_line(b.position + Vector2(4 + k * 10, 4 + k * 6), b.position + Vector2(10 + k * 10, 16 + k * 6), Color(1, 1, 1, 0.9), 3.0)
		_:
			# being built again: a scaffold up its side, a new roof line
			draw_rect(door, ink)
			for k in 3:
				draw_line(Vector2(b.end.x + 2 + k * 3, b.position.y - 6), Vector2(b.end.x + 2 + k * 3, b.end.y), ink, 1.0)
			draw_line(Vector2(b.position.x - 8, b.position.y - 16), Vector2(b.end.x + 8, b.position.y - 16), Color(0.7, 0.5, 0.3), 1.5)

func _draw() -> void:
	# the room: a high wall with a tall window letting in the dawn
	Textures.rect(self, Rect2(-20, -440, 860, 440), Color(0.2, 0.17, 0.22), 0.3)
	var big := Rect2(330, -420, 140, 200)
	draw_rect(big, Color(0.98, 0.78, 0.55, 0.5 if ahead() else 0.18))
	SoftGlow.paint(self, big.get_center(), 220.0, Color(DAWN, 0.18 if ahead() else 0.06))
	for i in 3:
		var x: float = STANDS[i]
		draw_colored_polygon(PackedVector2Array([Vector2(x - 8, 0), Vector2(x + 8, 0), Vector2(x + 4, -60), Vector2(x - 4, -60)]), WOOD.darkened(0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 28, -60), Vector2(x + 28, -60), Vector2(x + 22, -72), Vector2(x - 22, -72)]), WOOD)
		if there(i):
			var r := Rect2(x - 26, -140, 52, 66)
			draw_rect(r, PAPER)
			draw_rect(r, PAPER.darkened(0.3), false, 1.0)
			_picture(i, r)
			if not _read[i]:
				SoftGlow.paint(self, r.get_center(), 50.0, Color(DAWN, 0.18 + 0.06 * sin(_t * 2.0 + i)))
			if _reads[i].highlighted:
				SoftGlow.paint(self, r.get_center(), 60.0, Color(DAWN, 0.3))
	# the loose leaves on the floor, until gathered
	if not gathered and not _read[2]:
		for k in 7:
			var p := Vector2(470 + k * 22.0 + sin(k * 1.9) * 8.0, -3.0 - fmod(k * 3.0, 4.0))
			draw_set_transform(p, sin(k * 2.3) * 0.6, Vector2.ONE)
			draw_rect(Rect2(-9, -3, 18, 6), PAPER.darkened(0.15))
			draw_set_transform(Vector2.ZERO)
	if world.hinting(place):
		draw_arc(hint_spot() - global_position, 26.0, 0.0, TAU, 18, Color(DAWN, 0.7), 2.0, true)
