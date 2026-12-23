extends Node2D
## Placeholder drawing of the Wanderer: hooded traveller with a torn cloak and an amber scarf.
## Walk: two-bone legs with knees, body bob, lean, cloak and scarf that trail the motion.
## Real art replaces this once movement feels right.

const INK := Color(0.07, 0.062, 0.055)
const INK_BACK := Color(0.13, 0.11, 0.095)
const EDGE := Color(0.93, 0.88, 0.78)
const RIM := Color(0.97, 0.74, 0.44)
const SCARF := Color(0.88, 0.47, 0.22)
const SCARF_DARK := Color(0.58, 0.28, 0.13)
const EYE := Color(1.0, 0.88, 0.62)
const SCALE := 1.15
const THIGH := 7.5
const SHIN := 7.5
const HALF_STRIDE := 8.0
const STEP_LIFT := 5.0
const STRIDE_PX := 11.0       # body travel per radian of walk phase: one step = PI * 11 = 35 px
const SCARF_SEG := 5.0

@onready var body: Wanderer = get_parent()

var _t := 0.0
var _phase := 0.0
var _squash := Vector2.ONE
var _lean := 0.0
var _hem := 0.0
var _hem_v := 0.0
var _lift := 0.0
var _turn := 0.0
var _last_facing := 1
var _blink := 0.0
var _scarf := PackedVector2Array()   # world space
var _scarf_old := PackedVector2Array()
var _fx: Fx

func _ready() -> void:
	_fx = get_tree().get_first_node_in_group("fx") as Fx
	body.jumped.connect(_on_jump)
	body.landed.connect(_on_land)
	for i in 7:
		_scarf.append(global_position + Vector2(0, -38))
		_scarf_old.append(global_position + Vector2(0, -38))

func _on_jump() -> void:
	_squash = Vector2(0.74, 1.3)
	if _fx:
		_fx.jump(body.global_position)

func _on_land(impact: float) -> void:
	_squash = Vector2(1.0 + clampf(impact / 2000.0, 0.1, 0.36), 1.0 - clampf(impact / 2400.0, 0.08, 0.3))
	if _fx:
		_fx.land(body.global_position, impact)

func _process(delta: float) -> void:
	_t += delta
	var vx := body.velocity.x
	var speed := absf(vx)
	var on := body.is_on_floor()
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-13.0 * delta))
	_lean = lerpf(_lean, clampf(vx / Wanderer.RUN_SPEED, -1.0, 1.0) * 0.13, 1.0 - exp(-9.0 * delta))

	if body.facing != _last_facing:
		_last_facing = body.facing
		_turn = 1.0
		if on and speed > 60.0 and _fx:
			_fx.skid(body.global_position, float(body.facing))
	_turn = move_toward(_turn, 0.0, delta * 7.0)

	if on and speed > 8.0:
		var before := floorf(_phase / PI)
		_phase += delta * speed / STRIDE_PX
		if floorf(_phase / PI) != before and _fx:
			_fx.step(body.global_position + Vector2(body.facing * 2.0, 0), float(body.facing))
	else:
		_phase = lerpf(_phase, roundf(_phase / PI) * PI + PI * 0.5, 1.0 - exp(-8.0 * delta)) if on else _phase

	# cloak hem: a spring that trails behind horizontal motion
	_hem_v += ((-vx * 0.032 - _hem) * 170.0 - _hem_v * 13.0) * delta
	_hem += _hem_v * delta
	_lift = lerpf(_lift, 0.0 if on else clampf(-body.velocity.y * 0.009, -7.0, 5.0), 1.0 - exp(-10.0 * delta))

	_blink -= delta
	if _blink < -3.4:
		_blink = 0.12

	_step_scarf(delta)
	queue_redraw()

func _step_scarf(delta: float) -> void:
	var f := float(body.facing)
	var anchor := global_position + Vector2(-4.0 * f, -37.0 + _bob()) * SCALE
	_scarf[0] = anchor
	_scarf_old[0] = anchor
	var d := clampf(delta, 0.0, 1.0 / 30.0)
	for i in range(1, _scarf.size()):
		var p := _scarf[i]
		var wind := Vector2(sin(_t * 2.3 + i * 0.7) * 30.0, 0)
		var acc := Vector2(0, 260.0) + wind
		var nxt := p + (p - _scarf_old[i]) * 0.94 + acc * d * d
		_scarf_old[i] = p
		_scarf[i] = nxt
	for k in 3:
		for i in range(1, _scarf.size()):
			var a := _scarf[i - 1]
			var b := _scarf[i]
			var len := a.distance_to(b)
			if len > 0.001:
				_scarf[i] = a + (b - a) / len * SCARF_SEG * SCALE

func _bob() -> float:
	if not body.is_on_floor() or absf(body.velocity.x) < 8.0:
		return sin(_t * 2.2) * 0.5
	return -absf(cos(_phase)) * 2.2 + 1.0

## two-bone leg; knee bends toward the facing side
func _leg(hip: Vector2, foot: Vector2, f: float, col: Color) -> void:
	var to := foot - hip
	var d := clampf(to.length(), 0.5, THIGH + SHIN - 0.05)
	var dir := to.normalized()
	foot = hip + dir * d
	var a := (THIGH * THIGH - SHIN * SHIN + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, THIGH * THIGH - a * a))
	var knee := hip + dir * a + Vector2(-dir.y, dir.x) * h * -f
	draw_polyline(PackedVector2Array([hip, knee, foot]), col, 3.0, true)
	draw_line(foot, foot + Vector2(3.0 * f, 0), col, 3.0)

func _feet(f: float) -> Array:
	if not body.is_on_floor():
		if body.velocity.y < 0.0:
			return [Vector2(2 * f, -6), Vector2(-3 * f, -3)]
		return [Vector2(3 * f, -1), Vector2(-4 * f, 0)]
	var out := []
	for k in 2:
		var ph := _phase + PI * k
		out.append(Vector2(sin(ph) * HALF_STRIDE * f, -maxf(0.0, cos(ph)) * STEP_LIFT))
	return out

func _draw() -> void:
	var f := float(body.facing)
	var bob := _bob()
	var sq := _squash * SCALE * Vector2(1.0 - _turn * 0.18, 1.0)
	draw_set_transform(Vector2.ZERO, _lean, sq)

	# scarf (world space sim, drawn behind the body), tapering
	var inv := Transform2D(_lean, sq, 0.0, Vector2.ZERO).affine_inverse()
	for i in range(1, _scarf.size()):
		var a := inv * to_local(_scarf[i - 1])
		var b := inv * to_local(_scarf[i])
		var w := lerpf(4.0, 1.4, float(i) / _scarf.size())
		draw_line(a, b, SCARF_DARK if i % 2 == 0 else SCARF, w, true)

	var feet := _feet(f)
	var hip := Vector2(0, -15 + bob)
	# back leg darker, behind the cloak
	_leg(hip + Vector2(-1.5 * f, 0), feet[1], f, INK_BACK)

	# back flap of the cloak: swings with the stride
	var flap := sin(_phase) * 1.5
	var back := PackedVector2Array([
		Vector2(-6 * f, -34 + bob), Vector2(2 * f, -14 + bob),
		Vector2((-8 + _hem) * f, -11 + _lift), Vector2((-15 + _hem * 1.3 + flap) * f, -8 + _lift + bob * 0.5),
	])
	if OS.is_debug_build() and Geometry2D.triangulate_polygon(back).is_empty(): push_warning("back flap %s" % back)
	draw_colored_polygon(back, INK_BACK)

	_leg(hip + Vector2(1.5 * f, 0), feet[0], f, INK)

	# main cloak with a torn hem; lower points trail more
	var pts: Array[Vector2] = [
		Vector2(1, -52), Vector2(5, -48), Vector2(7.5, -42), Vector2(8, -35), Vector2(10, -24), Vector2(11.5, -12),
	]
	var hem := [Vector2(8, -9), Vector2(5, -13), Vector2(2, -8), Vector2(-1, -12), Vector2(-4, -8), Vector2(-7, -12), Vector2(-10, -9)]
	pts.append_array(hem)
	pts.append_array([Vector2(-11, -13), Vector2(-9.5, -24), Vector2(-7.5, -34), Vector2(-7, -42), Vector2(-11, -48), Vector2(-4, -51)])
	var cloak := PackedVector2Array()
	for p in pts:
		var low := clampf((p.y + 46.0) / 36.0, 0.0, 1.0)
		var q := Vector2((p.x + _hem * low) * f, p.y + _lift * low + bob * (1.0 - low * 0.6))
		cloak.append(q)
	if OS.is_debug_build() and Geometry2D.triangulate_polygon(cloak).is_empty(): push_warning("cloak %s hem %s lift %s" % [cloak, _hem, _lift])
	draw_colored_polygon(cloak, INK)
	# lamp light along the front edge, pale outline all round
	draw_polyline(PackedVector2Array([cloak[0], cloak[1], cloak[2], cloak[3], cloak[4], cloak[5]]), RIM, 1.6, true)
	var ring := cloak.duplicate()
	ring.append(cloak[0])
	draw_polyline(ring, EDGE * Color(1, 1, 1, 0.4), 1.1, true)

	# face in the hood: two warm eyes that blink
	var face := Vector2(4.2 * f, -41.5 + bob)
	draw_circle(face, 4.3, Color(0.015, 0.013, 0.012))
	for e in [Vector2(1.7 * f, -0.3), Vector2(-0.6 * f, -0.5)]:
		var c: Vector2 = face + e
		if _blink > 0.0:
			draw_line(c - Vector2(1, 0), c + Vector2(1, 0), EYE, 0.8)
		else:
			draw_circle(c, 0.95, EYE)
	draw_set_transform(Vector2.ZERO)

