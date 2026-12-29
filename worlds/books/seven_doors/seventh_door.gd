class_name SeventhDoor
extends SideRoom
## Behind the seventh door lies the manuscript. Once it is read, the last door leads to the Severed Tale.

const DESK := 420.0
const DOOR := 860.0
const ARENA := "res://worlds/books/severed_tale/severed_tale.tscn"
var _desk: Interactable
var _door: Interactable

func _build() -> void:
	_desk = spot(Vector2(DESK, 0), "اقرأ المخطوطة", read, 60.0)
	_door = spot(Vector2(DOOR, 0), "ادخل", func(): go(), 50.0)

func read() -> void:
	world.call("say", DialogueLines.DOORS_SCRIPT)
	solve()

func go() -> void:
	SceneManager.goto(ARENA)

func _tick(_delta: float) -> void:
	_door.enabled = is_solved() and not world.call("talking")

func _draw() -> void:
	SoftGlow.paint(self, Vector2(DESK, -70), 200.0, Color(1.0, 0.84, 0.55, 0.45 if _desk.highlighted else 0.3))
	Painted.stand(self, Painted.of(SevenDoors.ART, "script"), Vector2(DESK, 4), 120.0)
	SoftGlow.paint(self, Vector2(DOOR, -90), 220.0, Color(0.95, 0.3, 0.22, (0.5 if _door.highlighted else 0.3) * joined))
	Painted.stand(self, Painted.of(SevenDoors.ART, "door_open" if is_solved() else "door"), Vector2(DOOR, 4), 210.0, Color(1.0, 0.62, 0.55) if is_solved() else Color(0.6, 0.5, 0.5))
