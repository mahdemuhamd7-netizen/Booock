class_name CityGate
extends Interactable
## The city's own gate, and pinned on it the proof that the worlds were set apart on purpose.

func _ready() -> void:
	prompt = "اقرأ الصفحة"
	reach = 70.0

func use(by: Node) -> void:
	enabled = false
	Sound.play(&"secret", global_position + Vector2(0, -140))
	(get_parent() as SleepingCity).end()
	used.emit(by)

func _process(_delta: float) -> void:
	enabled = not ProgressManager.book((get_parent() as SleepingCity).book_id).completed
	if OnScreen.near(self, 500.0):
		queue_redraw()

func _draw() -> void:
	SoftGlow.paint(self, Vector2(0, -130), 230.0, Color(1.0, 0.9, 0.62, 0.5 if highlighted else 0.3))
	Painted.stand(self, Painted.of(SleepingCity.ART, "gate"), Vector2(0, 4), 420.0)
	Painted.mid(self, Painted.of(SleepingCity.ART, "proof"), Vector2(0, -112 + 2.0 * sin(Time.get_ticks_msec() * 0.0015)), 96.0)
