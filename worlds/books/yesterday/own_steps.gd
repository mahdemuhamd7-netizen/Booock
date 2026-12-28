class_name OwnSteps
extends Node2D
## The last room of the corridor of traces. The prints in the dust here are the Wanderer's own, left before
## he has walked them: the trace comes before the event. Walk them as they lie, in the order they were
## made, and the event catches up with its trace: the door at the end stands open, as he left it. A foot
## set down where no print is, or a stop left out, and the walk was not this one: back to its first step.

const KEY := TraceCorridor.KEY
const FROM := 24.0
const DOOR_X := 690.0
const TOL := 26.0
const REST := 0.8
const GAIT := {}                    # he is not lame and has no cane
const LEDGES := [Rect2(310, -90, 95, 14), Rect2(500, -90, 100, 14)]
## the walk, leg by leg: height, from, to, and whether he stood a while at its end
const LEGS := [[0.0, 40.0, 150.0, false], [0.0, 250.0, 490.0, true], [0.0, 490.0, 430.0, false],
	[-90.0, 390.0, 325.0, false], [-90.0, 325.0, 395.0, false], [-90.0, 510.0, 590.0, false], [0.0, 620.0, 665.0, false]]
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK

var leg := 0
var done := false           ## this leg walked to its end
var rested := 0.0
var open := 0.0
var _door: CollisionShape2D
var _t := 0.0
@onready var world: Yesterday = get_parent()

func _ready() -> void:
	var body := StaticBody2D.new()
	add_child(body)
	for r in LEDGES + [Rect2(DOOR_X, -110, 30, 110)]:
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = r.size
		c.shape = s
		c.position = r.get_center()
		body.add_child(c)
		_door = c                    # the last one is the door
	if is_solved():
		open = 1.0
		_door.disabled = true

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func _on_leg(i: int, l: Vector2) -> bool:
	var g: Array = LEGS[i]
	return absf(l.y - g[0]) < 4.0 and l.x > minf(g[1], g[2]) - TOL and l.x < maxf(g[1], g[2]) + TOL

func _physics_process(delta: float) -> void:
	var w := world.wanderer
	var l := w.global_position - global_position
	if is_solved() or not w.is_on_floor() or l.x < 0.0 or l.x > DOOR_X or absf(l.y + 45.0) > 60.0:
		return
	# standing at the threshold, before the first print, nothing is written yet
	if leg == 0 and l.x < LEGS[0][1]:
		return
	if _on_leg(leg, l):
		var g: Array = LEGS[leg]
		var dir := signf(g[2] - g[1])
		if (g[2] - l.x) * dir <= 12.0:
			rested = rested + delta if absf(w.velocity.x) < 10.0 else 0.0
			if not done and (not g[3] or rested >= REST):
				done = true
				Sound.play(&"tap", w.global_position, 0.08, -8.0)
				if leg == LEGS.size() - 1:
					_finish()
					return
	if done and _on_leg(leg + 1, l):
		leg += 1
		done = false
		rested = 0.0
	elif not _on_leg(leg, l):
		_stray(w)

## he set a foot where he never set one
func _stray(w: Wanderer) -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(w.global_position + Vector2(0, -10), 18, TRACE, 40.0)
	Sound.play(&"flutter", w.global_position, 0.05, -4.0)
	leg = 0
	done = false
	rested = 0.0
	w.global_position = global_position + Vector2(FROM, 0)
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	if fx:
		fx.flash(w.global_position + Vector2(0, -40), 70.0, TRACE, 0.3)

func _finish() -> void:
	ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
	_door.set_deferred("disabled", true)
	Sound.play(&"gate", global_position + Vector2(DOOR_X, -50))
	Sound.play(&"reveal", global_position + Vector2(DOOR_X, -50))
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(global_position + Vector2(DOOR_X, -50), 24, DUSK, 80.0)

func hint_spot() -> Vector2:
	var g: Array = LEGS[mini(leg + (1 if done else 0), LEGS.size() - 1)]
	return global_position + Vector2(g[1], g[0] - 30.0)

func _process(delta: float) -> void:
	_t += delta
	open = move_toward(open, 1.0 if is_solved() else 0.0, delta * 1.2)
	if OnScreen.near(self, 900.0, Vector2(360, -100)):
		queue_redraw()

func _draw() -> void:
	SoftGlow.paint(self, Vector2(340, -220), 240.0, Color(DUSK, 0.12))
	TraceCorridor.band(self, 20.0, DOOR_X, 0.0)
	for r in LEDGES:
		TraceCorridor.band(self, r.position.x, r.end.x, r.position.y)
		draw_rect(r, Color(0.22, 0.16, 0.12))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color(DUSK, 0.45))
	var solved := is_solved()
	for i in LEGS.size():
		var g: Array = LEGS[i]
		var dir := signf(g[2] - g[1])
		var walked := solved or i < leg or (i == leg and done)
		var col := Color(1.0, 0.8, 0.45) if walked else Color(0.09, 0.06, 0.05)
		# the way back falls between the prints of the way there, so both can be read
		var shift := 0.0 if dir > 0.0 else (-12.0 if g[0] == 0.0 else 4.0)
		for k in int(absf(g[2] - g[1]) / TraceCorridor.STRIDE) + 1:
			TraceCorridor.step(self, Vector2(g[1] + shift + k * TraceCorridor.STRIDE * dir, g[0]), dir, "R" if k % 2 == 0 else "L", GAIT, col)
		if g[3]:
			# he stood here: both feet together, sunk deep, the dust settled round them in a ring
			for f in ["L", "R"]:
				TraceCorridor.step(self, Vector2(g[2] + 6, g[0]), dir, f, {"deep": true}, col)
			draw_set_transform(Vector2(g[2] + 6, g[0] - 17), 0.0, Vector2(1.0, 0.55))
			draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 24, TRACE, 2.5)
			if i == leg and not done and rested > 0.0:
				draw_arc(Vector2.ZERO, 26.0, -PI * 0.5, -PI * 0.5 + TAU * minf(rested / REST, 1.0), 24, Color(1.0, 0.72, 0.42), 4.0)
			draw_set_transform(Vector2.ZERO)
	# the door at the end: the wall over it, the leaf drawn up as it opens
	Textures.rect(self, Rect2(DOOR_X, -330, 30, 220), Color(0.2, 0.15, 0.14), 0.4)
	draw_rect(Rect2(DOOR_X, -110, 30, 110), Color(0.03, 0.025, 0.03))
	var h := 110.0 * (1.0 - open)
	if h > 1.0:
		Textures.rect(self, Rect2(DOOR_X + 4, -110, 22, h), Color(0.36, 0.25, 0.17), 0.4)
	if world.hinting(TraceCorridor.PLACE) and not solved and world.wanderer.global_position.x > global_position.x:
		draw_arc(hint_spot() - global_position, 24.0, 0.0, TAU, 18, Color(DUSK, 0.6 + 0.2 * sin(_t * 3.0)), 2.0, true)
