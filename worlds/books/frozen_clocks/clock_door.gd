class_name ClockDoor
extends StaticBody2D
## A door under a street clock. While the clock's machine runs its minute hand goes round, and the door
## stands open only while the hand passes the top. Stop the machine then and it stays open. Once the
## Wanderer has gone through, the door is saved open.

signal passed

const PERIOD := 5.0                 # one turn of the minute hand while the machine runs
const OPEN_FROM := -0.02            # the part of the turn, from the top, when the door is up
const OPEN_TO := 0.11
const WOOD := Color(0.15, 0.11, 0.085)
const IRON := Color(0.2, 0.21, 0.26)
const BRASS := Color(0.66, 0.54, 0.36)
const FROST := Color(0.72, 0.84, 0.95)

@export var switch_path: NodePath
@export var key := "street_door"
@export var size := Vector2(40, 200)
var lift := 0.0
var _switch: TimeSwitch
var _shape: CollisionShape2D

func _ready() -> void:
	_switch = get_node_or_null(switch_path) as TimeSwitch
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.position = Vector2(0, -size.y * 0.5)
	add_child(_shape)
	if is_saved():
		lift = 1.0
		_shape.disabled = true

func is_saved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", key)

## where the minute hand is, as a part of its turn from the top (the town stopped at five to)
func turn() -> float:
	return fposmod(-5.0 / 60.0 + (_switch.clock if _switch else 0.0) / PERIOD, 1.0)

func hand_at_top() -> bool:
	var u := turn()
	return u >= fposmod(OPEN_FROM, 1.0) or u <= OPEN_TO

func _physics_process(delta: float) -> void:
	var want := 1.0 if is_saved() or hand_at_top() else 0.0
	var was := lift
	lift = move_toward(lift, want, delta * 3.5)
	if was < 0.5 and lift >= 0.5 or was >= 0.5 and lift < 0.5:
		Sound.play(&"gate", global_position, 0.05, -4.0)
	var w := get_tree().get_first_node_in_group("wanderer") as Node2D
	var under := w != null and absf(w.global_position.x - global_position.x) < size.x * 0.5 + 14.0
	# never shut down onto the Wanderer
	_shape.disabled = lift > 0.6 or (under and _shape.disabled)
	if not is_saved() and lift > 0.6 and w and w.global_position.x > global_position.x + 40.0:
		ProgressManager.mark(WorldManager.current_id(), "puzzles", key)
		passed.emit()
	if OnScreen.near(self, 800.0):
		queue_redraw()

func _draw() -> void:
	# the door rises into the house front
	var h := size.y * (1.0 - lift)
	draw_rect(Rect2(-size.x * 0.5 - 6, -size.y - 6, size.x + 12, 6), IRON)
	if h > 1.0:
		var top := -h
		draw_rect(Rect2(-size.x * 0.5, top - (size.y - h), size.x, size.y), WOOD.darkened(0.25))
		draw_rect(Rect2(-size.x * 0.5, -size.y, size.x, h), WOOD)
		for k in 3:
			draw_line(Vector2(-size.x * 0.5 + 10 + k * 10, -size.y), Vector2(-size.x * 0.5 + 10 + k * 10, -size.y + h), WOOD.darkened(0.35), 1.5)
		for y in [0.25, 0.7]:
			draw_rect(Rect2(-size.x * 0.5, -size.y + h * y, size.x, 5), IRON)
	# the street clock over the door; its hands are the puzzle
	var c := Vector2(0, -size.y - 70)
	var minute := turn() * 60.0
	var hour := 11.0 if minute > 30.0 else 12.0
	if hand_at_top():
		draw_circle(c, 70.0, Color(FROST, 0.08))
	ClockFace.draw_on(self, c, 50.0, BRASS, Color(0.11, 0.12, 0.16), hour, minute)
	# a mark at the top shows where the hand opens the door
	draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -58), c + Vector2(6, -58), c + Vector2(0, -50)]), FROST if hand_at_top() else BRASS.darkened(0.2))
