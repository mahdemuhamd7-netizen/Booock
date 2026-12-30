class_name MirrorShard
extends Interactable
## A shard of the broken mirror, or its reflection: one is as good as the other to the hand.

var hall: MirrorHall
var index := -1
var cell := Vector2i.ZERO
var _t := 0.0

func _init(h: MirrorHall) -> void:
	hall = h
	reach = 30.0
	reach_up = 60.0
	prompt = "خذ الشظية"

## put at a cell; -1 puts it away
func lay(i: int, p: Vector2i) -> void:
	index = i
	cell = p
	position = Vector2((p.x + 0.5) * MirrorHall.CELL, -MirrorHall.UP * p.y)
	visible = i >= 0
	reset_physics_interpolation()

func _physics_process(_delta: float) -> void:
	enabled = index >= 0 and hall.here() == cell

func use(by: Node) -> void:
	hall.take(index, global_position)
	used.emit(by)

func _process(delta: float) -> void:
	_t += delta
	if visible and OnScreen.near(self, 200.0):
		queue_redraw()

func _draw() -> void:
	var image := hall.shards[index] != cell if index >= 0 else false
	var c := Vector2(0, -46.0 + 4.0 * sin(_t * 2.0))
	SoftGlow.paint(self, c, 60.0 if highlighted else 42.0, Color(BlackMirrors.ROSE, 0.55 if highlighted else 0.35))
	Painted.mid(self, Painted.of(BlackMirrors.ART, "shard%d" % (index % 4)), c, 40.0, Color(1.0, 0.72, 0.8, 0.75) if image else Color.WHITE, image)
