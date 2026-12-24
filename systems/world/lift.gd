class_name Lift
extends Node2D
## An old lift: a platform that rides a shaft between stops. Standing on it, the interact button rides
## to the next stop; a call panel beside the shaft at each stop brings it there.

signal arrived(stop: int)

@export var stops: Array[float] = []   # floor lines, top first
@export var width := 120.0
@export var speed := 280.0

var at := 0            # the stop it stands at, or is heading to
var moving := false
var _going_down := true
var _body: AnimatableBody2D
var _ride: Interactable
var _panels: Array[Interactable] = []

func _ready() -> void:
	_body = AnimatableBody2D.new()
	_body.sync_to_physics = true
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width, 14)
	c.shape = r
	c.position = Vector2(0, 7)
	_body.add_child(c)
	_body.position = Vector2(0, stops[at])
	add_child(_body)
	_ride = Interactable.new()
	_ride.reach = width * 0.5
	_ride.reach_up = 50.0
	_ride.position = Vector2(0, 0)
	_ride.used.connect(func(_by): ride())
	_body.add_child(_ride)
	for i in stops.size():
		var p := Interactable.new()
		p.prompt = "نادِ المصعد"
		p.reach = 50.0
		p.position = Vector2(-width * 0.5 - 50.0, stops[i])
		p.used.connect(func(_by): call_to(i))
		add_child(p)
		_panels.append(p)
	_update_prompts()

func _next() -> int:
	if at == stops.size() - 1:
		_going_down = false
	elif at == 0:
		_going_down = true
	return at + (1 if _going_down else -1)

func _update_prompts() -> void:
	_ride.enabled = not moving
	var n := _next() if not moving else at
	_ride.prompt = "انزل" if n > at else "اصعد"
	for i in _panels.size():
		_panels[i].enabled = not moving and i != at

func ride() -> void:
	if not moving:
		await go(_next())

func call_to(i: int) -> void:
	if not moving and i != at:
		await go(i)

func go(i: int) -> void:
	moving = true
	var chains := Sound.attach_loop(&"lift_loop", _body)
	Sound.play(&"lift_stop", _body.global_position, 0.05, -6.0)
	_going_down = i > at
	at = i
	_update_prompts()
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_body, "position:y", stops[i], absf(stops[i] - _body.position.y) / speed)
	await t.finished
	moving = false
	chains.queue_free()
	Sound.play(&"lift_stop", _body.global_position)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		for side in [-0.5, 0.5]:
			var at := _body.global_position + Vector2(width * side, 4)
			fx.sparks(at, Vector2(-side, -1), 6)
			fx.land(at, 500.0)
		fx.shake(3.0)
	_update_prompts()
	arrived.emit(i)

func platform_y() -> float:
	return _body.global_position.y

func _process(_delta: float) -> void:
	if OnScreen.near(self, 800.0, Vector2(0.0, _body.position.y)):
		queue_redraw()

func _draw() -> void:
	var wood := Color(0.16, 0.12, 0.09)
	var brass := Color(0.75, 0.58, 0.32)
	# the shaft's guide rails and chains
	var top := stops[0] - 340.0
	var bottom := stops[stops.size() - 1]
	for x in [-width * 0.5 - 6.0, width * 0.5 + 2.0]:
		draw_rect(Rect2(Vector2(x, top), Vector2(4, bottom - top)), Color(0.22, 0.19, 0.16))
	var py := _body.position.y
	draw_line(Vector2(-30, top), Vector2(-30, py - 110), brass.darkened(0.4), 2.0)
	draw_line(Vector2(30, top), Vector2(30, py - 110), brass.darkened(0.4), 2.0)
	# the cage: a floor, a frame and a little roof
	draw_rect(Rect2(Vector2(-width * 0.5, py), Vector2(width, 14)), wood)
	draw_line(Vector2(-width * 0.5, py), Vector2(width * 0.5, py), brass, 2.0)
	for x in [-width * 0.5, width * 0.5 - 4.0]:
		draw_rect(Rect2(Vector2(x, py - 110), Vector2(4, 110)), brass.darkened(0.3))
	draw_rect(Rect2(Vector2(-width * 0.5 - 4, py - 116), Vector2(width + 8, 8)), wood)
	# call panels at each stop
	for i in stops.size():
		var p := Vector2(-width * 0.5 - 50.0, stops[i])
		draw_rect(Rect2(p + Vector2(-8, -64), Vector2(16, 26)), Color(0.2, 0.17, 0.14))
		draw_circle(p + Vector2(0, -51), 4.0, brass if i == at else brass.darkened(0.6))
