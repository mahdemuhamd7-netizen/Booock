class_name Lever
extends Interactable
## A lever: pulled once, it stays pulled, and its puzzle key is saved for this book.

signal pulled

@export var key := "lever"
var _angle := -0.6

func _ready() -> void:
	prompt = "اسحب"
	reach = 44.0
	if is_on():
		_angle = 0.6
		enabled = false

func is_on() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", key)

func use(by: Node) -> void:
	if is_on():
		return
	ProgressManager.mark(WorldManager.current_id(), "puzzles", key)
	enabled = false
	create_tween().tween_property(self, "_angle", 0.6, 0.35).set_trans(Tween.TRANS_BACK)
	Sound.play(&"lever", global_position)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.sparks(global_position + Vector2(0, -10), Vector2.UP, 10)
		fx.flash(global_position + Vector2(0, -16), 60.0)
	pulled.emit()
	used.emit(by)

func _process(_delta: float) -> void:
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	var lit := Color(1.25, 1.2, 1.1) if highlighted or is_on() else Color(0.85, 0.85, 0.85)
	draw_set_transform(Vector2(0, -12), _angle)
	Painted.stand(self, Painted.city("handle"), Vector2.ZERO, 36.0, lit)
	draw_set_transform(Vector2.ZERO)
	Painted.stand(self, Painted.city("lever"), Vector2(0, 1), 26.0, lit)
