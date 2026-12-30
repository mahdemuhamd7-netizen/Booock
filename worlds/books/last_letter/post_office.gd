class_name PostOffice
extends Interactable
## The post office itself, and in its door the last letter, whole.

func _ready() -> void:
	prompt = "اقرأ الرسالة"
	reach = 70.0

func use(by: Node) -> void:
	enabled = false
	Sound.play(&"secret", global_position + Vector2(0, -140))
	(get_parent() as LastLetter).end()
	used.emit(by)

func _process(_delta: float) -> void:
	enabled = not ProgressManager.book((get_parent() as LastLetter).book_id).completed
	if OnScreen.near(self, 500.0):
		queue_redraw()

func _draw() -> void:
	SoftGlow.paint(self, Vector2(0, -130), 230.0, Color(1.0, 0.9, 0.62, 0.5 if highlighted else 0.3))
	Painted.stand(self, Painted.of(LastLetter.ART, "office"), Vector2(0, 4), 400.0)
	Painted.mid(self, Painted.of(LastLetter.ART, "letter"), Vector2(0, -108 + 2.0 * sin(Time.get_ticks_msec() * 0.0015)), 96.0)
