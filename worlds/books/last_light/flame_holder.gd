class_name FlameHolder
extends Interactable
## A bronze holder, or one of a door's own lanterns. A flame gives light only while it stands in one.

var floor: LightFloor
var lit := false
var lantern := false
var glow := 0.0               ## how much of its light is showing, for the drawing

func _init(f: LightFloor, at: Vector2, is_lantern := false) -> void:
	floor = f
	position = at
	lantern = is_lantern
	reach = 24.0              # inside its own cell, so nothing he stands on can go from under him
	reach_up = 60.0

func offer() -> void:
	enabled = not floor.is_solved() and lit != floor.hand
	prompt = "خذ الشعلة" if lit else "ضع الشعلة"

func use(by: Node) -> void:
	floor.swap(self)
	used.emit(by)

func _physics_process(_delta: float) -> void:
	offer()

func _process(delta: float) -> void:
	var on := lit or floor.is_solved()
	glow = move_toward(glow, 1.0 if on else 0.0, delta * 5.0)
	if OnScreen.near(self, 300.0):
		queue_redraw()

## where the flame itself burns
func wick() -> Vector2:
	return Vector2(0, -68)

func _draw() -> void:
	if highlighted:
		SoftGlow.paint(self, wick(), 60.0, Color(LastLight.FLAME, 0.35))
	Painted.stand(self, Painted.of(LastLight.ART, "lantern" if lantern else "holder"), Vector2(0, 2), 128.0 if lantern else 64.0)
	if glow > 0.0:
		LastLight.flame(self, wick(), glow * (1.0 if lantern else 1.25), position.x)
