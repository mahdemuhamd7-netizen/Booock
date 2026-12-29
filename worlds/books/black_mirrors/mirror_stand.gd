class_name MirrorStand
extends Interactable
## Where a black mirror can be set down: upright, looking at whoever set it there, or lying on its back.

var hall: MirrorHall
var index := 0
var cell := Vector2i.ZERO
var flat := false

func _init(h: MirrorHall, i: int, at: Vector2i, lying: bool) -> void:
	hall = h
	index = i
	cell = at
	flat = lying
	position = Vector2((at.x + 0.5) * MirrorHall.CELL, -MirrorHall.UP * at.y)
	reach = 24.0              # inside its own cell
	reach_up = 60.0

func use(by: Node) -> void:
	hall.swap(self)
	used.emit(by)

func _physics_process(_delta: float) -> void:
	var there := not hall.on_stand(index).is_empty()
	enabled = not hall.is_solved() and there == hall.in_hand().is_empty()
	prompt = "خذ المرآة" if there else "ضع المرآة"

func _process(_delta: float) -> void:
	if OnScreen.near(self, 300.0):
		queue_redraw()

func _draw() -> void:
	if highlighted:
		SoftGlow.paint(self, Vector2(0, -40), 70.0, Color(BlackMirrors.ROSE, 0.4))
	var m := hall.on_stand(index)
	if not m.is_empty():
		var t := Painted.of(BlackMirrors.ART, "mirror" if m.kind == "m" else "blank")
		if flat:
			draw_set_transform(Vector2(0, -18), PI * 0.5)
			Painted.mid(self, t, Vector2.ZERO, 96.0)
			draw_set_transform(Vector2.ZERO)
		else:
			Painted.stand(self, t, Vector2(0, -8), 116.0, Color.WHITE, m.way == 0)
	Painted.stand(self, Painted.of(BlackMirrors.ART, "rest" if flat else "stand"), Vector2(0, 2), 26.0)
