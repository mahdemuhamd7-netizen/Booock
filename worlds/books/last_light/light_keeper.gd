class_name LightKeeper
extends Node2D
## The keeper of the last lighthouse: a living rock of the sea, in its salt and its shells. It does not remember
## why it stayed. Each drawing of its promise that is read brings a little of the light back to its eyes.

const TALL := 330.0
const EYES := [Vector2(-46, -202), Vector2(46, -218)]
var floor: LightFloor
var look := Vector2.ZERO
var warm := 0.0
var _t := 0.0

func _init(f: LightFloor, at: Vector2) -> void:
	floor = f
	position = at

func known() -> float:
	return floor.clues.filter(func(c): return c.read).size() / float(maxi(1, floor.clues.size()))

func _process(delta: float) -> void:
	_t += delta
	warm = move_toward(warm, known(), delta * 0.5)
	var to := floor.at() - position - Vector2(0, -210)
	if floor.is_solved():             # it looks at its lamp again
		to = Vector2(LightFloor.LONG, -900) - position
	look = look.lerp(to.limit_length(7.0), minf(1.0, delta * 2.5))
	if OnScreen.near(self, 500.0):
		queue_redraw()

func _draw() -> void:
	var breath := sin(_t * 0.9)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0 + breath * 0.004, 1.0 + breath * 0.012))
	Painted.stand(self, Painted.of(LastLight.ART, "keeper"), Vector2(0, 6), TALL, Color(0.82, 0.88, 0.92).lerp(Color(1.12, 1.0, 0.9), warm))
	var col := LastLight.FOAM.lightened(0.25).lerp(LastLight.FLAME.lightened(0.25), warm)
	# now and then they close
	var shut := clampf(absf(fmod(_t, 5.3) - 5.0) / 0.13, 0.08, 1.0)
	for e: Vector2 in EYES:
		SoftGlow.paint(self, e + look, 34.0 + 34.0 * warm, Color(col, 0.3 + 0.35 * warm))
		draw_set_transform(e + look, 0.0, Vector2(1.0, shut))
		draw_circle(Vector2.ZERO, 5.5 + 3.0 * warm, col, true, -1.0, true)
		draw_circle(Vector2.ZERO, 2.4 + 1.6 * warm, Color.WHITE, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
