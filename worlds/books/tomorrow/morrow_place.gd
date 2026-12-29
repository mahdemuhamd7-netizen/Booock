class_name MorrowPlace
extends Node2D
## One place in the book of tomorrow. It holds the things that stand otherwise today and tomorrow, the
## small choices that can be made today, and the dawn windows that show a little of tomorrow. Each place
## builds its own in _build() and answers when the Wanderer crosses between the days in _turned().

const DAWN := Tomorrow.DAWN
const NIGHT := Tomorrow.NIGHT
const WOOD := Color(0.34, 0.24, 0.17)
const STONE := Color(0.3, 0.28, 0.32)
const PAPER := Color(0.9, 0.84, 0.72)

@export var place := 0
var world: Tomorrow
var _t := 0.0
var _choices: Array = []        # [Interactable] that only work today

func _ready() -> void:
	world = get_parent() as Tomorrow
	_build()
	world.turned.connect(_turned)
	_turned.call_deferred(world.ahead)

func _build() -> void:
	pass

func _turned(_ahead: bool) -> void:
	pass

func is_solved() -> bool:
	return world.solved(place)

func solve() -> void:
	if is_solved() or world.wanderer.global_position.x > world.width:      # nor from a room off the way
		return
	world.mark(place)
	Sound.play(&"reveal", world.wanderer.global_position + Vector2(0, -60))
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(world.wanderer.global_position + Vector2(0, -60), 24, DAWN, 60.0)
	_solved()

func _solved() -> void:
	pass

func ahead() -> bool:
	return world.ahead

func _say(lines: Array) -> void:
	world.say(lines)

## where the Wanderer stands, from here
func at() -> Vector2:
	return world.wanderer.global_position - global_position

func on_floor_at(y: float) -> bool:
	return world.wanderer.is_on_floor() and absf(at().y - y) < 6.0

func back_to(p: Vector2) -> void:
	var w := world.wanderer
	w.global_position = global_position + p
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	Sound.play(&"shuffle", w.global_position, 0.05, -4.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(w.global_position + Vector2(0, -40), 12, DAWN if ahead() else NIGHT, 30.0)

## solid boxes (local), all turned on or off together
func solids(rects: Array, one_way := false) -> Array[CollisionShape2D]:
	var body := StaticBody2D.new()
	add_child(body)
	var out: Array[CollisionShape2D] = []
	for r: Rect2 in rects:
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = r.size
		c.shape = s
		c.position = r.get_center()
		c.one_way_collision = one_way
		body.add_child(c)
		out.append(c)
	return out

func stand(shapes: Array[CollisionShape2D], on: bool) -> void:
	for c in shapes:
		c.set_deferred("disabled", not on)

## a small choice that can only be made today
func choice(pos: Vector2, prompt: String, fn: Callable, reach := 50.0) -> Interactable:
	var t := Interactable.new()
	t.prompt = prompt
	t.reach = reach
	t.position = pos
	add_child(t)
	t.used.connect(func(_by): fn.call())
	_choices.append(t)
	return t

func arch(pos: Vector2) -> DawnArch:
	var a := DawnArch.new()
	a.position = pos
	add_child(a)
	return a

func guide(topic: String, pos: Vector2) -> void:
	var g := GuideNote.new()
	g.topic = topic
	g.position = pos
	add_child(g)

func _process(delta: float) -> void:
	_t += delta
	for c in _choices:
		c.enabled = not ahead() and not is_solved() and c.visible
	_tick(delta)
	if OnScreen.near(self, 1100.0, Vector2(600, -200)):
		queue_redraw()

func _tick(_delta: float) -> void:
	pass

## A dawn window: a small frame on a wall that shows tomorrow's light, and inside it whatever the place
## draws of tomorrow. Returns the inner rect.
func window(r: Rect2) -> Rect2:
	var inner := r.grow(-5.0)
	Painted.beam(self, r, WOOD.darkened(0.3))
	draw_polygon(PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]),
		PackedColorArray([Color(0.98, 0.72, 0.5), Color(0.98, 0.72, 0.5), Color(1.0, 0.9, 0.7), Color(1.0, 0.9, 0.7)]))
	SoftGlow.paint(self, r.get_center(), r.size.length() * 0.7, Color(DAWN, 0.18 + 0.05 * sin(_t * 1.6)))
	draw_rect(r, WOOD, false, 3.0)
	draw_arc(Vector2(r.get_center().x, r.position.y), r.size.x * 0.5, PI, TAU, 14, WOOD, 3.0)
	return inner

## a figure standing, as small shapes, for the windows (his own silhouette or the town's people)
func figure(feet: Vector2, h: float, col: Color) -> void:
	draw_circle(feet + Vector2(0, -h * 0.85), h * 0.13, col)
	Painted.cut(self, PackedVector2Array([feet + Vector2(-h * 0.18, 0), feet + Vector2(h * 0.18, 0), feet + Vector2(h * 0.08, -h * 0.72), feet + Vector2(-h * 0.08, -h * 0.72)]), col)
