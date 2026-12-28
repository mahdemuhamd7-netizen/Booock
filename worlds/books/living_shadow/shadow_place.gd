class_name ShadowPlace
extends Node2D
## One place in the town that does not trust the light. Each builds its lamps, plates and doors in _build(),
## says in _rules() (every physics tick) what holds what open, and draws its own street in _paint().

const WALL := Color(0.15, 0.125, 0.2)

@export var place := 0
var world: LivingShadow
var _t := 0.0

func _ready() -> void:
	world = get_parent() as LivingShadow
	_build()

func _build() -> void:
	pass

func _rules() -> void:
	pass

func _paint() -> void:
	pass

func put(n: Node2D) -> Node2D:
	add_child(n)
	return n

func guide(topic: String, x: float) -> void:
	var g := GuideNote.new()
	g.topic = topic
	g.position = Vector2(x, 0)
	add_child(g)

func _say(lines: Array) -> void:
	world.say(lines)

func is_solved() -> bool:
	return world.solved(place)

func solve() -> void:
	if is_solved():
		return
	world.mark(place)
	var at := world.wanderer.global_position + Vector2(0, -60)
	Sound.play(&"reveal", at)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(at, 24, LivingShadow.LAMP, 60.0)

## where the Wanderer stands, from here
func at() -> Vector2:
	return world.wanderer.global_position - global_position

func _physics_process(_delta: float) -> void:
	_rules()

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self, 1600.0, Vector2(1200, -200)):
		queue_redraw()

func _draw() -> void:
	_paint()

## a line of light sunk in the street from a stone to what it opens
func wire(from: Vector2, to: Vector2, on: bool) -> void:
	var col := Color(LivingShadow.SHADE, 0.85 if on else 0.22)
	var y := maxf(from.y, to.y) + 14.0
	draw_polyline(PackedVector2Array([from, Vector2(from.x, y), Vector2(to.x, y), to]), col, 2.5)
