class_name QueensPalace
extends Interactable
## The queen's palace, empty, and in its door the records of how the barriers were made.

func _ready() -> void:
	prompt = "اقرأ السجلات"
	reach = 70.0

func use(by: Node) -> void:
	enabled = false
	Sound.play(&"secret", global_position + Vector2(0, -140))
	(get_parent() as GlassKingdom).end()
	used.emit(by)

func _process(_delta: float) -> void:
	enabled = not ProgressManager.book((get_parent() as GlassKingdom).book_id).completed
	if OnScreen.near(self, 500.0):
		queue_redraw()

func _draw() -> void:
	SoftGlow.paint(self, Vector2(0, -130), 230.0, Color(1.0, 0.9, 0.62, 0.5 if highlighted else 0.3))
	Painted.stand(self, Painted.of(GlassKingdom.ART, "palace"), Vector2(0, 4), 460.0)
	Painted.mid(self, Painted.of(GlassKingdom.ART, "record"), Vector2(0, -84 + 2.0 * sin(Time.get_ticks_msec() * 0.0015)), 96.0)
