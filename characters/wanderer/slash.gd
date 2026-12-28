class_name SlashStroke
extends Node2D
## The Wanderer's slash: one painted stroke of a wet brush, shown from the attack's own clock, so it always agrees with what
## can hit. Side strokes alternate, down then up, so a run of them does not look stamped.

const INK := Color(0.10, 0.085, 0.20)
const GOLD := Color(1.0, 0.74, 0.36)
const LIVE := WandererPoses.STROKE_LIVE

@onready var body: Wanderer = get_parent()
var _u := -1.0
var _swing := 0            # 1: the stroke of "attack", 0: of "attack_b"
var _shed := false

func _ready() -> void:
	z_index = 1
	body.state_changed.connect(func(_from, to):
		if to == Wanderer.State.ATTACK:
			_swing = 1 - _swing
			_shed = false)

func _process(_delta: float) -> void:
	var was := _u
	_u = -1.0
	if body.state == Wanderer.State.ATTACK:
		var total := Wanderer.ATTACK_DOWN_TIME if body.attack_aim == Wanderer.Aim.DOWN else Wanderer.ATTACK_TIME
		_u = inverse_lerp(LIVE.x, LIVE.y, 1.0 - body._timer / total)
		if _u > 0.22 and not _shed:
			_shed = true
			_shed_ink()
	if _u >= 0.0 or was >= 0.0:
		queue_redraw()

func sweep() -> Array:
	return WandererPoses.STROKES[["side%d" % _swing, "up", "down"][body.attack_aim]]

func _at(a: float, r: float) -> Vector2:
	var s := sweep()
	var p := Vector2(cos(a), sin(a) * float(s[4])) * r
	p = p.rotated(s[5]) + s[2]
	return Vector2(p.x * body.facing, p.y)

## Drops of ink flung off the end of the stroke.
func _shed_ink() -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx == null:
		return
	var s := sweep()
	var from := deg_to_rad(s[0])
	var to := deg_to_rad(s[1])
	var dir := signf(to - from)
	# sparks thrown off the brush's point
	var tip := _at(to, s[3])
	fx.sparks(body.global_position + tip, (tip - _at(to, 1.0)).normalized(), 6, GOLD, 220.0)
	for i in 9:
		var a := lerpf(from, to, randf_range(0.35, 0.95))
		var p := _at(a, s[3])
		var along := (_at(a + dir * 0.05, s[3]) - p).normalized()
		var out := (p - _at(a, 1.0)).normalized()
		fx.drop(body.global_position + p, (along * randf_range(90, 230) + out * randf_range(20, 90)) + body.velocity * 0.4, INK if i % 3 else GOLD)

func _draw() -> void:
	if _u < 0.0 or _u > 1.0:
		return
	var s := sweep()
	var fade := 1.0 - smoothstep(0.7, 1.0, _u)
	var turned: float = [0.0, -PI * 0.5, PI * 0.5][body.attack_aim]
	# the strokes alternate, down then up, and the picture turns over with them
	var way := Vector2(body.facing, -1.0 if _swing == 0 and body.attack_aim == Wanderer.Aim.SIDE else 1.0)
	var at := _at(turned, 1.0)
	SoftGlow.paint(self, _at(turned, 34.0), 46.0, Color(GOLD, 0.28 * fade))
	draw_set_transform_matrix(Transform2D(turned * body.facing, way, 0.0, at))
	var t := Painted.of(Painted.FX, "slash")
	var frame := Vector2(t.get_width() / 6.0, t.get_height())
	var size := frame * 0.62
	draw_texture_rect_region(t, Rect2(Vector2(float(s[3]) + 9.0 - size.x, -size.y * 0.5), size), Rect2(frame.x * int(minf(_u, 0.999) * 6.0), 0, frame.x, frame.y), Color(1, 1, 1, fade))
	draw_set_transform_matrix(Transform2D.IDENTITY)
