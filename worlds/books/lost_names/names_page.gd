class_name NamesPage
extends Interactable
## The page at the book's end: the names of those who came into the library and left no trace.

func _ready() -> void:
	prompt = "اقرأ الصفحة"
	reach = 70.0

func use(by: Node) -> void:
	enabled = false
	Sound.play(&"secret", global_position + Vector2(0, -140))
	(get_parent() as LostNames).end()
	used.emit(by)

func _process(_delta: float) -> void:
	var w := get_parent() as LostNames
	enabled = not ProgressManager.book(w.book_id).completed
	if OnScreen.near(self, 400.0):
		queue_redraw()

func _draw() -> void:
	SoftGlow.paint(self, Vector2(0, -150), 240.0, Color(1.0, 0.82, 0.62, 0.45 if highlighted else 0.3))
	Painted.stand(self, Painted.of(LostNames.ART, "stone3"), Vector2(0, 4), 300.0)
	Painted.mid(self, Painted.of(LostNames.ART, "page"), Vector2(0, -156 + 3.0 * sin(Time.get_ticks_msec() * 0.0015)), 200.0)
