class_name WritersDesk
extends SideRoom
## Past the last page stands the desk of whoever made the library. What was gathered is read there, and no name is on it.

const DESK := 560.0
var _desk: Interactable

func _build() -> void:
	_desk = spot(Vector2(DESK, 0), "اقرأ آخر الأدلة", read, 70.0)

func read() -> void:
	solve()
	world.call("end")

func _tick(_delta: float) -> void:
	_desk.enabled = not world.call("talking")

func _draw() -> void:
	SoftGlow.paint(self, Vector2(DESK, -90), 260.0, Color(1.0, 0.9, 0.66, 0.6 if _desk.highlighted else 0.4))
	Painted.stand(self, Painted.of(UnknownWriter.ART, "desk"), Vector2(DESK, 4), 190.0)
