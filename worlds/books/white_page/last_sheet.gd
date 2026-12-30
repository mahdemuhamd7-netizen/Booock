class_name LastSheet
extends SideRoom
## The page itself, at the end: what it bears shows once the worlds hang together again.

const PAGE := 560.0
var _page: Interactable

func _build() -> void:
	_page = spot(Vector2(PAGE, 0), "اقرأ الصفحة", read, 70.0)

func read() -> void:
	solve()
	world.call("end")

func _tick(_delta: float) -> void:
	_page.enabled = not world.call("talking")

func _draw() -> void:
	SoftGlow.paint(self, Vector2(PAGE, -130), 320.0, Color(1.0, 0.86, 0.5, 0.7 if _page.highlighted else 0.45))
	Painted.stand(self, Painted.of(WhitePage.ART, "page"), Vector2(PAGE, 4), 260.0)
