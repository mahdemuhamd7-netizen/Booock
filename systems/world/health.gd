class_name Health
extends Control
## What the Wanderer can still take, as leaves in the corner under the name of the place. Only a boss needs it.

signal spent

const MOST := 5
const SPARED := 1.3          # seconds after a blow in which nothing else touches him
var left := MOST
var _spared := 0.0
var _w: Wanderer

func _init(w: Wanderer) -> void:
	_w = w
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func heal(n: int) -> void:
	left = mini(left + n, MOST)
	queue_redraw()

## A blow from `x`. The dash slips through it. True if it landed.
func hurt(x: float) -> bool:
	if _spared > 0.0 or left <= 0 or _w.frozen or _w.state == Wanderer.State.DASH:
		return false
	left -= 1
	_spared = SPARED
	_w.velocity = Vector2(420.0 * (1.0 if _w.global_position.x >= x else -1.0), -260.0)
	Sound.play(&"land_hard", _w.global_position)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shake(9.0)
		fx.scatter(_w.global_position, 50.0, 8)
	queue_redraw()
	if left == 0:
		spent.emit()
	return true

func _physics_process(delta: float) -> void:
	_spared -= delta
	_w.modulate.a = 0.35 if _spared > 0.0 and fmod(_spared, 0.2) > 0.1 else 1.0

func _draw() -> void:
	var leaf := Painted.of("res://worlds/books/severed_tale/art/%s.png", "leaf")
	for k in MOST:
		Painted.mid(self, leaf, Vector2(Settings.safe_insets().x + 50.0 + k * 36.0, 118.0), 38.0, Color.WHITE if k < left else Color(0.12, 0.08, 0.08, 0.7))
