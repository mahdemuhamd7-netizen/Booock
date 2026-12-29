class_name TurnedLighthouse
extends Interactable
## The turned lighthouse, hung from the sea, and under its light the record of why the worlds must touch.

func _ready() -> void:
	prompt = "اقرأ السجل"
	reach = 70.0

func use(by: Node) -> void:
	enabled = false
	Sound.play(&"secret", global_position + Vector2(0, -140))
	(get_parent() as TurnedSea).end()
	used.emit(by)

func _process(_delta: float) -> void:
	enabled = not ProgressManager.book((get_parent() as TurnedSea).book_id).completed
	if OnScreen.near(self, 500.0):
		queue_redraw()

func _draw() -> void:
	var low := -128.0
	SoftGlow.paint(self, Vector2(0, low - 60), 260.0, Color(1.0, 0.9, 0.62, 0.7 if highlighted else 0.45))
	Painted.stand(self, Painted.of(TurnedSea.ART, "lighthouse"), Vector2(0, low), 480.0)
	Painted.slab(self, Rect2(-26, -44, 52, 44), Color(0.62, 0.46, 0.44))
	var p := Vector2(0, -62 + 2.0 * sin(Time.get_ticks_msec() * 0.0015))      # the record, open in the light
	for s: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, 10), p + Vector2(s * 34, 2), p + Vector2(s * 34, -20), p + Vector2(0, -12)]), Sleepers.PALE.darkened(0.06 if s > 0 else 0.0))
		draw_polyline(PackedVector2Array([p + Vector2(0, 10), p + Vector2(s * 34, 2), p + Vector2(s * 34, -20), p + Vector2(0, -12), p + Vector2(0, 10)]), Sleepers.INK, 2.0, true)
		for k in 2:
			draw_line(p + Vector2(s * 6, -6 + k * 7), p + Vector2(s * 28, -12 + k * 7), Color(Sleepers.INK, 0.6), 1.5)
