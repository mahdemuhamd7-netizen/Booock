class_name WandererRig
extends Node2D
## The Wanderer as he is seen: a live puppet, drawn anew every frame. It follows the poses of WandererPoses for the
## animation that "Sprite" is playing (kept unseen: tests, shadows and traces read it), melts one movement into the next
## instead of cutting, and wears a cloak of real cloth that hangs, drags, lifts and settles by itself.
## tools/render_wanderer.gd draws the frames for his shadows and dash trail with this same puppet.
## Pose units: facing right, the origin is the ground between the feet, SCALE of them to a world pixel.

const INK := Color(0.066, 0.058, 0.066)
const INK_BACK := Color(0.135, 0.115, 0.115)
const INK_DEEP := Color(0.036, 0.032, 0.04)
const EDGE := Color(0.93, 0.88, 0.78)
const RIM := Color(0.98, 0.76, 0.45)
const RIM_LOW := Color(0.74, 0.47, 0.24)
const EYE := Color(1.0, 0.9, 0.64)
const HAND := Color(0.88, 0.81, 0.7)
const WOOD := Color(0.27, 0.16, 0.11)
const THIGH := 8.4
const SHIN := 8.4

## the cloak: strands of cloth from the shoulders to the hem, held side by side
const STRANDS := 8
const JOINTS := 6
const SMOOTH := 14                 # points drawn along each strand
const TOP := Vector2(-6.4, 6.4)    # shoulders, back to front
const HEM := Vector2(-14.5, 11.0)
const NECK_Y := -37.5
const HEM_Y := -9.5
const DRAG := 6.0
const QUICK := 400.0             # and how fast it may move about him
const STRAY := 20.0              # how far the hem may fly from where it would hang

var pose := {}                     # what is shown now
var _off := {}                     # what is left of the last movement
var _off_t := 1.0
var _off_len := 0.13
var _anim := ""
var _face := 1.0
var _give := Vector2.ONE
var _m := Transform2D.IDENTITY     # legs
var _mu := Transform2D.IDENTITY    # everything that leans
var _p: Array[PackedVector2Array] = []
var _v: Array[PackedVector2Array] = []
var _home := PackedVector2Array()  # where every joint would hang in this pose: strand by strand, worked out once a frame
var _at := Vector2.ZERO
var _clock := 0.0
var _tip := Vector2.ZERO           # the hood's point trails behind the head
var _tip_v := Vector2.ZERO
var _head_was := Vector2.ZERO

@onready var _sprite := get_node_or_null("../Sprite") as AnimatedSprite2D

func _ready() -> void:
	if _sprite:
		_sprite.visible = false

# where he stood at the last two physics steps: he is shown between them
var _stood := Vector2.ZERO
var _stands := Vector2.ZERO

func _physics_process(_delta: float) -> void:
	_stood = _stands
	_stands = global_position

func _process(delta: float) -> void:
	if _sprite == null or delta <= 0.0:
		return
	var anim := String(_sprite.animation)
	var aim := moment(anim, _sprite.frame, _sprite.frame_progress)
	var body := get_parent() as Wanderer
	var squash: Vector2 = _sprite.scale / _sprite._base_scale
	step(delta, _stood.lerp(_stands, Engine.get_physics_interpolation_fraction()) * Vector2(1, body.fall), anim, aim, float(body.facing), squash, _sprite.rotation, body.is_on_floor())

## Moves the puppet on by delta. `at` is where he stands in the world.
func step(delta: float, at: Vector2, anim: String, aim: Dictionary, facing: float, squash := Vector2.ONE, tilt := 0.0, grounded := true) -> void:
	if pose.is_empty():
		pose = aim
		_face = facing
	elif anim != _anim:
		_off = _less(pose, aim)
		_off_t = 0.0
		_off_len = 0.1 if anim.begins_with("attack") else (0.13 if anim == "dash" else 0.2)
	_anim = anim
	_off_t = minf(1.0, _off_t + delta / _off_len)
	if _off_t < 1.0:
		var k := pow(1.0 - _off_t, 3.0) * (1.0 + 3.0 * _off_t)
		var now := aim.duplicate()
		for key in _off:
			now[key] = aim[key] + _off[key] * k
		pose = now
	else:
		pose = aim
	_face = move_toward(_face, facing, delta * 16.0)
	var f := signf(_face if _face != 0.0 else facing) * maxf(0.4, absf(_face))
	_give = _give.lerp(pose.squash * Vector2.ONE.lerp(squash, 0.6), 1.0 - exp(-delta * 20.0))      # he gives, he does not snap
	var size := _give * WandererPoses.SCALE
	var m := Transform2D(tilt, Vector2.ZERO) * Transform2D(0.0, Vector2(f * size.x, size.y), 0.0, Vector2.ZERO)
	var mu := m * Transform2D(pose.lean, Vector2.ZERO)
	var was := _mu
	_m = m
	_mu = mu
	_clock += delta
	_home.resize(STRANDS * JOINTS)
	for k in STRANDS:
		for j in JOINTS:
			_home[k * JOINTS + j] = _rest(k, j)
	if _p.is_empty() or at.distance_to(_at) > 110.0:
		_hang(at)
		was = mu
	var parts := clampi(ceili(delta * 120.0), 1, 8)
	var dt := minf(delta / parts, 1.0 / 60.0)
	for s in parts:
		var w := float(s + 1) / parts
		_cloth(dt, _at.lerp(at, w), was.interpolate_with(mu, w) if f * was.x.x > 0.0 else mu, (at - _at) / delta, grounded)
	_at = at
	var head := at + mu * _body(Vector2(-8.0, -48.0))
	var pull := (head - _head_was) / delta if _head_was.distance_to(head) < 60.0 else Vector2.ZERO
	_head_was = head
	_tip_v += (-_tip * 260.0 - pull * 3.2 - _tip_v * 15.0) * minf(delta, 1.0 / 60.0)
	_tip = (_tip + _tip_v * minf(delta, 1.0 / 60.0)).limit_length(7.0)
	queue_redraw()

const FLOWS := ["bob", "hem", "lift", "lean", "squash", "hip_y", "eyes", "streak", "bend", "head", "puff", "look", "hand", "reach"]

## The pose a little past frame i of an animation.
static func moment(anim: String, i: int, past := 0.0) -> Dictionary:
	var n: int = WandererPoses.ANIMS[anim][0]
	i = mini(i, n - 1)
	var j := (i + 1) % n if WandererPoses.ANIMS[anim][1] else mini(i + 1, n - 1)
	return mix(WandererPoses.make(anim, i), WandererPoses.make(anim, j), past)

## A pose with every joint in it, `w` of the way from a to b.
static func mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {"arm_back": a.get("arm_back", false)}
	for key in FLOWS:
		out[key] = lerp(_of(a, key), _of(b, key), w)
	out.foot0 = a.feet[0].lerp(b.feet[0], w)
	out.foot1 = a.feet[1].lerp(b.feet[1], w)
	return out

static func _of(p: Dictionary, key: String) -> Variant:
	if p.has(key):
		return p[key]
	return {"look": Vector2.ZERO, "hand": WandererPoses.SHOULDER + Vector2(1, 5), "reach": 0.0}[key]

static func _less(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	for key in a:
		if key != "arm_back":
			out[key] = a[key] - b[key]
	return out

## Where a point of the body goes: the back curves, the head leads or lags.
func _body(p: Vector2) -> Vector2:
	var up := clampf((-p.y - 9.0) / 43.0, 0.0, 1.0)
	var q := p + Vector2(pose.bend * up * up, pose.bob * lerpf(0.4, 1.0, up))
	return q + pose.head if p.y < -39.0 else q

# ---------------------------------------------------------------- the cloth

## where strand k would hang at joint j if nothing moved
func _rest(k: int, j: int) -> Vector2:
	var u := float(k) / (STRANDS - 1)
	var t := float(j) / (JOINTS - 1)
	var x := lerpf(lerpf(TOP.x, TOP.y, u), lerpf(HEM.x, HEM.y, u), pow(t, 1.15))
	var y := lerpf(NECK_Y + 1.6 * absf(u - 0.5), HEM_Y - (1.5 if u == 0.0 else 0.0), t)
	return _body(Vector2(x * (1.0 + float(pose.puff) * t * t) + float(pose.hem) * t * t, y + float(pose.lift) * t))

func _hang(at: Vector2) -> void:
	_p.clear()
	_v.clear()
	for k in STRANDS:
		var line := PackedVector2Array()
		for j in JOINTS:
			line.append(at + _mu * _home[k * JOINTS + j])
		_p.append(line)
		var still := PackedVector2Array()
		still.resize(JOINTS)
		_v.append(still)
	_at = at

func _cloth(dt: float, at: Vector2, m: Transform2D, going: Vector2, grounded: bool) -> void:
	var speed := going.length()
	var side := going.orthogonal() / maxf(speed, 1.0)
	var link := (HEM_Y - NECK_Y) / (JOINTS - 1) * WandererPoses.SCALE
	var old: Array[PackedVector2Array] = []
	var homes := m * _home
	for k in STRANDS:
		var ps := _p[k]
		var vs := _v[k]
		old.append(ps.duplicate())
		ps[0] = at + homes[k * JOINTS]
		for j in range(1, JOINTS):
			var t := float(j) / (JOINTS - 1)
			var p := ps[j]
			var v := vs[j]
			var home := at + homes[k * JOINTS + j]
			var a := (home - p) * lerpf(620.0, 105.0, sqrt(t))
			a -= v * DRAG / (1.0 + v.length() / 600.0)           # the air holds it back
			a -= (v - going) * 7.0                                # and the weave stills it
			var wave := sin(_clock * 15.0 - t * 4.2 + k * 0.55)
			a += side * wave * minf(speed, 320.0) * 2.4 * t
			a.x += sin(_clock * 1.7 + k * 0.5 - t * 1.6) * 55.0 * t   # never quite still
			v += a * dt
			vs[j] = v
			var free := p + v * dt
			var far := free - home
			if far.y < 0.0:
				far.y *= 0.9                    # it lifts, but does not leave him bare
			# soft: the further it strays, the harder it is to go on
			var most := STRAY * t
			ps[j] = home + far * (most / (most + maxf(0.0, far.length() - most * 0.6)))
	# neighbours neither part nor cross
	var way := signf(m.x.x)
	var hold := 0.5 * pow(absf(_face), 3.0)      # swinging round, the cloth passes through itself
	var apart := PackedFloat32Array()
	apart.resize(STRANDS * JOINTS)
	for i in (STRANDS - 1) * JOINTS:
		apart[i] = absf(_home[i + JOINTS].x - _home[i].x) * WandererPoses.SCALE
	for turn in 3:
		for ps in _p:
			var up := ps[0]
			for j in range(1, JOINTS):
				var d := ps[j] - up
				up += d.normalized() * clampf(d.length(), link * 0.7, link * 1.1)
				ps[j] = up
		for k in STRANDS - 1:
			var here := _p[k]
			var next := _p[k + 1]
			for j in range(1, JOINTS):
				var far := apart[k * JOINTS + j]
				var d := next[j] - here[j]
				var want := d.limit_length(far * 1.35)
				want.x = way * maxf(want.x * way, far * 0.28)
				var fix := (d - want) * hold
				here[j] += fix
				next[j] -= fix
	for k in STRANDS:
		var ps := _p[k]
		var vs := _v[k]
		var was := old[k]
		for j in range(1, JOINTS):
			var ride := was[j] + going * dt
			var p := ride + (ps[j] - ride).limit_length(QUICK * dt)
			if grounded:
				p.y = minf(p.y, at.y - 1.5)
			ps[j] = p
			vs[j] = ((p - was[j]) / dt).limit_length(1500.0)

# ---------------------------------------------------------------- the drawing

## a strand as a smooth line, in the puppet's own space
func _line(k: int) -> PackedVector2Array:
	var s := _p[k]
	var out := PackedVector2Array()
	for i in SMOOTH + 1:
		var x := float(i) / SMOOTH * (JOINTS - 1)
		var j := mini(int(x), JOINTS - 2)
		out.append(s[j].cubic_interpolate(s[j + 1], s[maxi(j - 1, 0)], s[mini(j + 2, JOINTS - 1)], x - j) - _at)
	return out

# the cloth that lies together goes to the renderer in one piece
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()

func _pour() -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols)
	_pts.clear()
	_cols.clear()
	_idx.clear()

## a band of cloth between two lines, dark at one end or the other; drawn at the next _pour
func _band(a: PackedVector2Array, b: PackedVector2Array, from: Color, to: Color) -> void:
	var n := a.size()
	var q := _pts.size()
	for i in n:
		var c := from.lerp(to, float(i) / (n - 1))
		_pts.append(a[i])
		_pts.append(b[i])
		_cols.append(c)
		_cols.append(c)
	for i in n - 1:
		for corner: int in [0, 1, 2, 1, 3, 2]:
			_idx.append(q + i * 2 + corner)

static func _between(a: PackedVector2Array, b: PackedVector2Array, w: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in a.size():
		out.append(a[i].lerp(b[i], w))
	return out

static func _curve(keys: Array, m: Transform2D, each := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in keys.size() - 1:
		for i in each:
			out.append(m * (keys[k] as Vector2).cubic_interpolate(keys[k + 1], keys[maxi(k - 1, 0)], keys[mini(k + 2, keys.size() - 1)], float(i) / each))
	out.append(m * keys[-1])
	return out

func _fill(pts: PackedVector2Array, col: Color) -> void:
	if not Geometry2D.triangulate_polygon(pts).is_empty():
		draw_colored_polygon(pts, col)

func _limb(a: Vector2, b: Vector2, wa: float, wb: float, col: Color, m: Transform2D) -> void:
	var n := (b - a).normalized().orthogonal()
	_fill(m * PackedVector2Array([a + n * wa, b + n * wb, b - n * wb, a - n * wa]), col)
	draw_circle(m * a, wa * WandererPoses.SCALE, col, true, -1.0, true)
	draw_circle(m * b, wb * WandererPoses.SCALE, col, true, -1.0, true)

func _leg(hip: Vector2, foot: Vector2, col: Color) -> void:
	var to := foot - Vector2(0, 2.4) - hip
	var d := clampf(to.length(), 0.5, THIGH + SHIN - 0.05)
	var dir := to.normalized()
	var ankle := hip + dir * d
	var knee := hip + dir * d * 0.5 + Vector2(dir.y, -dir.x) * sqrt(maxf(0.0, THIGH * THIGH - d * d * 0.25))
	_limb(hip, knee, 2.4, 1.7, col, _m)
	_limb(knee, ankle, 1.7, 1.35, col, _m)
	# the boot tips forward as the heel leaves the ground
	var tip := clampf(-foot.y * 0.07, 0.0, 0.7) * (1.0 if foot.x < 2.0 else -0.35)
	var boot := _m * Transform2D(tip, ankle)
	var shape := _curve([Vector2(-2.2, -2.6), Vector2(1.9, -2.7), Vector2(2.7, -0.4), Vector2(5.6, 0.8), Vector2(6.2, 2.5), Vector2(-2.3, 2.5), Vector2(-2.2, -2.6)], boot, 3)
	_fill(shape, col)
	draw_line(boot * Vector2(-2.3, 2.5), boot * Vector2(6.0, 2.5), Color(EDGE, 0.3), 0.9, true)
	draw_line(boot * Vector2(-2.2, -2.5), boot * Vector2(2.0, -2.6), Color(EDGE, 0.22), 0.9, true)

func _draw() -> void:
	if pose.is_empty() or _p.is_empty():
		return
	for i in 3 if pose.streak > 0.02 else 0:
		var y := -18.0 - i * 11.0
		draw_line(_mu * Vector2(-18.0 - i * 4.0, y), _mu * Vector2(-42.0 - i * 10.0, y), Color(EDGE, 0.5 * pose.streak), 1.4, true)
	var lines: Array[PackedVector2Array] = []
	for k in STRANDS:
		lines.append(_line(k))
	# the far side of the cloak, seen past the legs
	for k in STRANDS - 1:
		_band(lines[k].slice(4, SMOOTH), lines[k + 1].slice(4, SMOOTH), INK_BACK.darkened(0.25), INK_BACK.darkened(0.45))
	_pour()
	var hip := Vector2(0, float(pose.hip_y) + float(pose.bob))
	_leg(hip + Vector2(-1.5, 0), pose.foot1, INK_BACK)
	_leg(hip + Vector2(1.5, 0), pose.foot0, INK.lerp(INK_BACK, 0.45))
	if pose.arm_back:
		_arm()
	# the body under it, for when the cloth flies
	_fill(PackedVector2Array([_mu * _body(Vector2(-5, -37)), _mu * _body(Vector2(6, -37)), _mu * _body(Vector2(6, -22)), _m * (hip + Vector2(4.6, 1)), _m * (hip + Vector2(-4.6, 1)), _mu * _body(Vector2(-5.5, -22))]), INK_BACK.darkened(0.2))
	_cloak(lines)
	if not pose.arm_back:
		_arm()
	_hood()

func _cloak(lines: Array[PackedVector2Array]) -> void:
	for k in STRANDS - 1:
		var a := lines[k]
		var b := lines[k + 1]
		# the hem is torn: long at every strand, short between them
		var mid := _between(a, b, 0.5)
		var cut := SMOOTH - (2 if k % 2 else 3)
		var fold := INK if k % 2 else INK.lerp(INK_BACK, 0.5)
		var part_a := a.slice(0, cut + 1)
		var part_b := b.slice(0, cut + 1)
		_band(part_a, part_b, fold, INK_DEEP if k % 2 else INK)
		_tooth(a, mid[cut], cut, INK_DEEP if k % 2 else INK)
		_tooth(b, mid[cut], cut, INK_DEEP if k % 2 else INK)
	_pour()
	for k in [2, 4]:
		draw_polyline(_between(lines[k], lines[k + 1], 0.2).slice(3, SMOOTH - 2), Color(INK_BACK.lightened(0.07), 0.9), 1.3, true)
	# the outline: down the back, along the torn hem, up the front
	var back := lines[0]
	draw_polyline(back, Color(EDGE, 0.4), 0.9, true)
	var hem := PackedVector2Array()
	for k in STRANDS:
		hem.append(lines[k][SMOOTH])
		if k < STRANDS - 1:
			hem.append(lines[k][SMOOTH - (2 if k % 2 else 3)].lerp(lines[k + 1][SMOOTH - (2 if k % 2 else 3)], 0.5))
	draw_polyline(hem, Color(EDGE, 0.36), 0.8, true)
	# the lit edge
	var front := lines[STRANDS - 1]
	var inner := PackedVector2Array()
	for i in front.size():
		var w := lerpf(0.34, 0.62, float(i) / SMOOTH)
		inner.append(front[i].move_toward(lines[STRANDS - 2][i], 2.3 * w + 0.9))
	_band(front, inner, RIM, RIM.lerp(RIM_LOW, 0.55))
	_pour()
	draw_polyline(front, RIM, 0.8, true)

func _tooth(edge: PackedVector2Array, notch: Vector2, cut: int, col: Color) -> void:
	var q := _pts.size()
	_pts.append(notch)
	_cols.append(col)
	for i in range(cut, SMOOTH + 1):
		_pts.append(edge[i])
		_cols.append(col)
		if i > cut:
			_idx.append(q)
			_idx.append(_pts.size() - 2)
			_idx.append(_pts.size() - 1)

func _hood() -> void:
	var carry := _mu * Transform2D(0.0, _body(Vector2(0, -44.0)) - Vector2(0, -44.0))
	var peak := _mu.affine_inverse().basis_xform(_tip)
	var crown := [Vector2(-13.8, -53.2) + peak, Vector2(-8.4, -51.2) + peak * 0.4, Vector2(-3.2, -51.4), Vector2(1.2, -53.0), Vector2(5.2, -50.6), Vector2(8.9, -45.4), Vector2(8.7, -40.2), Vector2(5.8, -35.0)]
	var nape := [Vector2(5.8, -35.0), Vector2(0.0, -33.6), Vector2(-7.0, -35.2), Vector2(-7.5, -40.5), Vector2(-8.6, -45.5), Vector2(-13.8, -53.2) + peak]
	var shape := _curve(crown, carry)
	shape.append_array(_curve(nape, carry).slice(1, -1))
	_fill(shape, INK)
	# the inside of the point, a tone lighter, then the shaded back of the hood
	_fill(carry * PackedVector2Array([Vector2(-13.2, -52.8) + peak, Vector2(-4.4, -51.0), Vector2(-7.4, -47.2)]), INK_BACK.lightened(0.05))
	draw_polyline(_curve([Vector2(-4.4, -51.0), Vector2(-5.4, -46.0), Vector2(-3.8, -39.5), Vector2(-4.6, -35.4)], carry), Color(INK_BACK.lightened(0.06), 0.9), 1.3, true)
	draw_polyline(_curve(crown, carry), Color(EDGE, 0.4), 0.9, true)
	draw_polyline(_curve(nape.slice(2), carry), Color(EDGE, 0.4), 0.9, true)
	draw_polyline(_curve(nape.slice(0, 3), carry), Color(INK_BACK.lightened(0.08), 0.9), 1.1, true)
	# the lit brow, thick at the crown and thin at the cheek
	var brow := _curve(crown.slice(3), carry)
	var under := _curve([Vector2(0.4, -51.4), Vector2(4.4, -48.8), Vector2(7.1, -45.0), Vector2(7.0, -40.4), Vector2(4.6, -35.6)], carry)
	_band(brow, under, RIM, RIM.lerp(RIM_LOW, 0.35))
	_pour()
	var face: Vector2 = Vector2(2.7, -42.6) + pose.look
	face = Vector2(clampf(face.x, -3.4, 3.4), clampf(face.y, -45.0, -39.6))
	var grow := WandererPoses.SCALE
	draw_circle(carry * (face + Vector2(-0.7, 0)), 5.1 * grow, INK_BACK.lightened(0.03), true, -1.0, true)
	draw_circle(carry * face, 4.3 * grow, Color(0.012, 0.01, 0.014), true, -1.0, true)
	draw_circle(carry * (face + Vector2(0.7, 0)), 3.3 * grow, Color(EYE, 0.10 * float(pose.eyes)), true, -1.0, true)
	for e in [Vector2(2.3, -0.2), Vector2(-0.7, -0.35)]:
		var c: Vector2 = face + e
		var open := maxf(0.18, float(pose.eyes))
		draw_colored_polygon(carry * PackedVector2Array([c + Vector2(-1.05, 0), c + Vector2(-0.5, -1.15 * open), c + Vector2(0.5, -1.15 * open), c + Vector2(1.05, 0), c + Vector2(0.5, 1.15 * open), c + Vector2(-0.5, 1.15 * open)]), EYE)
	var clasp := carry * Vector2(5.0, -34.8)
	draw_circle(clasp, 1.9, RIM_LOW, true, -1.0, true)
	draw_circle(clasp + Vector2(-0.4, -0.5), 1.0, RIM.lightened(0.3), true, -1.0, true)

## A loose sleeve from under the cloak, a pale hand, and the long brush he writes and strikes with.
func _arm() -> void:
	var reach := clampf(pose.reach, 0.0, 1.0)
	if reach < 0.05:
		return
	var root := _body(WandererPoses.SHOULDER)
	var hand: Vector2 = pose.hand + Vector2(pose.bend * 0.6, pose.bob)
	var d := maxf(root.distance_to(hand), 0.5)
	var way := (hand - root) / d
	var low := way.orthogonal() * (1.0 if way.x < 0.0 else -1.0)
	if low.y < 0.0:
		low = -low
	var elbow := root + way * d * 0.5 + low * sqrt(maxf(0.0, 88.0 - d * d * 0.25)) * 0.5 * reach
	var fore := (hand - elbow).normalized()
	var n := fore.orthogonal()
	if n.y < 0.0:
		n = -n
	if _anim.begins_with("attack"):
		var b := _mu * Transform2D(way.angle(), hand)
		var long := 21.0 * smoothstep(0.1, 0.7, reach)
		_fill(b * PackedVector2Array([Vector2(-5, -0.8), Vector2(long * 0.56, -0.8), Vector2(long * 0.56, 0.8), Vector2(-5, 0.8)]), WOOD)
		_fill(b * PackedVector2Array([Vector2(long * 0.5, -1.2), Vector2(long * 0.64, -1.5), Vector2(long * 0.64, 1.5), Vector2(long * 0.5, 1.2)]), RIM)
		_fill(_curve([Vector2(long * 0.64, -1.5), Vector2(long * 0.78, -2.6), Vector2(long, 0), Vector2(long * 0.78, 2.6), Vector2(long * 0.64, 1.5)], b, 4), INK)
		_fill(b * PackedVector2Array([Vector2(long * 0.88, -1.5), Vector2(long * 1.06, 0), Vector2(long * 0.88, 1.5), Vector2(long * 0.92, 0)]), EDGE)
	draw_circle(_mu * hand, 2.1 * WandererPoses.SCALE, HAND, true, -1.0, true)
	for i in 3:
		draw_line(_mu * hand, _mu * (hand + fore.rotated((i - 1) * 0.4) * 3.0), HAND.darkened(0.07 * i), 1.5, true)
	var up := (elbow - root).normalized().orthogonal()
	if up.y < 0.0:
		up = -up
	var wrist := hand - fore * 1.6
	var hang := Vector2(0, 2.6 * reach)
	var sleeve := PackedVector2Array([root - up * 2.6, elbow - (up + n) * 1.4, wrist - n * 1.9, wrist + n * 2.6 + hang, wrist - fore * 2.6 + n * 1.9 + hang * 0.4, wrist - fore * 4.0 + n * 3.0 + hang * 0.9, elbow + (up + n) * 1.5, root + up * 3.0])
	var shown := _mu * sleeve
	_fill(shown, INK.lerp(INK_BACK, 0.6))
	draw_polyline(shown.slice(0, 3), Color(RIM, 0.85 * reach), 1.1, true)
	draw_polyline(shown.slice(3), Color(EDGE, 0.42 * reach), 1.0, true)
	draw_line(shown[2], shown[3], Color(RIM, reach), 1.5, true)
