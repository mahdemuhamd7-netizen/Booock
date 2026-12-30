class_name HeartDoor
extends SideRoom
## The end of the garden: the way back to the heart of the library, where the Keeper of the Index waits.

const DOOR := 560.0
const HEART := "res://worlds/books/index_keeper/index_keeper.tscn"
var _door: Interactable

func _build() -> void:
	_door = spot(Vector2(DOOR, 0), "ادخل قلب المكتبة", go, 60.0)

func go() -> void:
	solve()
	SceneManager.goto(HEART)

func _tick(_delta: float) -> void:
	_door.enabled = not world.call("talking")

func _draw() -> void:
	SoftGlow.paint(self, Vector2(DOOR, -110), 300.0, Color(1.0, 0.8, 0.45, 0.7 if _door.highlighted else 0.4))
	Painted.stand(self, Painted.of(InkSeed.ART, "heart_door"), Vector2(DOOR, 4), 250.0)
