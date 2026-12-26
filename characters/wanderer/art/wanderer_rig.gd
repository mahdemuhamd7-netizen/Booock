class_name WandererRig
extends Node2D
## Draws the Wanderer in one pose. This is the source of the frame-by-frame PNGs
## (tools/render_wanderer_frames.gd); the game itself only plays those PNGs.
## Same look as stage 1: dark hooded cloak with torn hem, pale outline, amber rim, warm eyes.
## Coordinates: facing right, origin = ground point between the feet.

const INK := Color(0.07, 0.062, 0.055)
const INK_BACK := Color(0.13, 0.11, 0.095)
const EDGE := Color(0.93, 0.88, 0.78)
const RIM := Color(0.97, 0.74, 0.44)
const EYE := Color(1.0, 0.88, 0.62)
const HAND := Color(0.86, 0.8, 0.7)
const THIGH := 10.5
const SHIN := 10.5

var pose: Dictionary = {}

func _leg(hip: Vector2, foot: Vector2, col: Color) -> void:
	var to := foot - hip
	var d := clampf(to.length(), 0.5, THIGH + SHIN - 0.05)
	var dir := to.normalized()
	foot = hip + dir * d
	var a := (THIGH * THIGH - SHIN * SHIN + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, THIGH * THIGH - a * a))
	var knee := hip + dir * a + Vector2(-dir.y, dir.x) * -h   # knee bends forward
	draw_polyline(PackedVector2Array([hip, knee, foot]), col, 3.0, true)
	# a soft boot: heel, instep and a rounded toe, with a pale welt where it meets the ground
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-1.6, -2.4), foot + Vector2(2.2, -2.2), foot + Vector2(4.6, -0.8), foot + Vector2(4.6, 0.9), foot + Vector2(-1.8, 0.9)]), col)
	draw_line(foot + Vector2(-1.6, 0.9), foot + Vector2(4.4, 0.9), Color(EDGE, 0.22), 0.7, true)

## Where a point of the body goes this frame: the back curves (bend), the head leads or lags (head), the
## cloth opens (puff) and a wave runs through it from the shoulders to the hem.
func _cloth(p: Vector2) -> Vector2:
	var up := clampf((-p.y - 9.0) / 43.0, 0.0, 1.0)
	var low := clampf((p.y + 46.0) / 36.0, 0.0, 1.0)
	var wave: Vector2 = pose.wave   # x: phase, y: strength
	var q := p
	q.x = p.x * (1.0 + float(pose.puff) * low * low) + pose.bend * up * up
	q.x += pose.hem * low + sin(wave.x - low * 2.6 + p.x * 0.1) * wave.y * low * low
	q.y += pose.lift * low + pose.bob * (1.0 - low * 0.6) + cos(wave.x + p.x * 0.42) * wave.y * 0.45 * low * low * low
	if p.y < -39.0:
		q += pose.head
	return q

func _draw() -> void:
	if pose.is_empty():
		return
	var bob: float = pose.bob
	var hem: float = pose.hem
	var lift: float = pose.lift
	draw_set_transform(Vector2.ZERO, pose.lean, pose.squash)

	# dash streaks behind the body
	if pose.streak > 0.0:
		for k in 3:
			var y := -18.0 - k * 11.0
			var x0 := -16.0 - k * 4.0
			draw_line(Vector2(x0, y), Vector2(x0 - 22.0 - k * 6.0, y), EDGE * Color(1, 1, 1, 0.5 * pose.streak), 1.4, true)

	# (the scarf that trailed behind was removed at the player's request)

	# legs do not lean: feet stay on the ground line
	draw_set_transform(Vector2.ZERO, 0.0, pose.squash)
	var hip := Vector2(0, pose.hip_y + bob)
	var feet: Array = pose.feet
	_leg(hip + Vector2(-1.5, 0), feet[1], INK_BACK)
	draw_set_transform(Vector2.ZERO, pose.lean, pose.squash)

	var flap: float = pose.flap
	var tail := sin(pose.wave.x - 3.4) * float(pose.wave.y)   # the back panel follows the hem a moment later
	draw_colored_polygon(PackedVector2Array([
		_cloth(Vector2(-6, -34)), Vector2(2, -14 + bob),
		Vector2(-8 + hem, -11 + lift), Vector2(-15 + hem * 1.3 + flap + tail * 0.6, -8 + lift + bob * 0.5 - tail),
	]), INK_BACK)

	draw_set_transform(Vector2.ZERO, 0.0, pose.squash)
	_leg(hip + Vector2(1.5, 0), feet[0], INK)
	draw_set_transform(Vector2.ZERO, pose.lean, pose.squash)

	var pts: Array[Vector2] = [
		Vector2(1, -52), Vector2(5, -48), Vector2(7.5, -42), Vector2(8, -35), Vector2(10, -24), Vector2(11.5, -12),
		Vector2(8, -9), Vector2(5, -13), Vector2(2, -8), Vector2(-1, -12), Vector2(-4, -8), Vector2(-7, -12), Vector2(-10, -9),
		Vector2(-11, -13), Vector2(-9.5, -24), Vector2(-7.5, -34), Vector2(-7, -42), Vector2(-11, -48), Vector2(-4, -51),
	]
	var cloak := PackedVector2Array()
	for p in pts:
		cloak.append(_cloth(p))
	if pose.has("hand") and pose.arm_back:   # drawn back behind him
		_draw_arm()
	# the hood ends in a soft point at the back that trails a moment behind the head
	var wave: Vector2 = pose.wave
	var trail := Vector2(-1.2 - sin(wave.x - 1.2) * wave.y * 0.6 - float(pose.bend) * 0.25, -0.4 + float(pose.bob) * 0.3)
	draw_colored_polygon(PackedVector2Array([_cloth(Vector2(-4, -51)), _cloth(Vector2(-13.5, -52.5)) + trail, _cloth(Vector2(-9.5, -47))]), INK)
	draw_polyline(PackedVector2Array([_cloth(Vector2(-4, -51.2)), _cloth(Vector2(-13.5, -52.5)) + trail, _cloth(Vector2(-9.5, -47))]), EDGE * Color(1, 1, 1, 0.35), 1.0, true)
	draw_colored_polygon(cloak, INK)
	# loose threads hang from the torn points of the hem and swing a little after it
	for k in [6, 8, 10, 12]:
		var tip: Vector2 = cloak[k]
		var sway := -float(pose.hem) * 0.35 - sin(wave.x + k * 0.9) * (0.6 + wave.y * 0.5)
		draw_line(tip, tip + Vector2(sway, 2.6 + absf(sway) * 0.2), INK.lerp(INK_BACK, 0.4), 0.9, true)
	# the hem's lower hand-width falls into deeper shadow, away from the light
	var deep := PackedVector2Array()
	for k in range(5, 14):
		deep.append(cloak[k])
	deep.append(_cloth(Vector2(-9.0, -19)))
	deep.append(_cloth(Vector2(9.6, -19)))
	if not Geometry2D.triangulate_polygon(deep).is_empty():
		draw_colored_polygon(deep, INK.darkened(0.35))
	for k in range(1, 5):   # the side toward the light is a tone warmer
		draw_colored_polygon(PackedVector2Array([cloak[k], cloak[k + 1], cloak[k + 1] - Vector2(3.6, 0), cloak[k] - Vector2(2.4, 0)]), INK.lerp(RIM, 0.16))
	for fold in [[Vector2(1.5, -33), Vector2(4, -13)], [Vector2(-3, -34), Vector2(-4.5, -13)], [Vector2(6, -30), Vector2(8.5, -14)]]:
		var a := _cloth(fold[0])
		var b := _cloth(fold[1])
		draw_line(a, b, INK_BACK.lightened(0.04), 1.3, true)
	draw_polyline(cloak.slice(0, 6), RIM, 1.6, true)
	var ring := cloak.duplicate()
	ring.append(cloak[0])
	draw_polyline(ring, EDGE * Color(1, 1, 1, 0.4), 1.1, true)

	if pose.has("hand") and not pose.arm_back:
		_draw_arm()

	var face: Vector2 = _cloth(Vector2(4.2, -41.5)) + pose.get("look", Vector2.ZERO)
	# the hood's lining round the face, a tone lighter than the cloak, and the brass clasp at the throat
	draw_arc(face, 5.2, PI * 0.6, PI * 1.45, 10, INK_BACK.lightened(0.05), 1.2, true)
	draw_circle(face, 4.3, Color(0.015, 0.013, 0.012))
	var clasp := _cloth(Vector2(4.6, -35.5))
	draw_circle(clasp, 1.5, RIM.darkened(0.15))
	draw_circle(clasp + Vector2(-0.4, -0.4), 0.6, EDGE)
	draw_circle(face + Vector2(0.6, -0.4), 3.0, Color(EYE, 0.12 * float(pose.eyes)))   # the eyes' warmth inside the hood
	for e in [Vector2(1.7, -0.3), Vector2(-0.6, -0.5)]:
		var c: Vector2 = face + e
		if pose.eyes < 0.5:
			draw_line(c - Vector2(1, 0), c + Vector2(1, 0), EYE, 0.8, true)
		else:
			draw_circle(c, 0.95, EYE)

	draw_set_transform(Vector2.ZERO)

## The arm: a loose sleeve from under the shoulder of the cloak, bent at the elbow, with a cuff, and a
## pale hand whose fingers lie along the way it is moving. `reach` is how much of it is out.
func _draw_arm() -> void:
	var reach: float = pose.reach
	if reach < 0.06:
		return
	var carry := Vector2(pose.bend * 0.6, pose.bob)
	var shoulder := _cloth(WandererPoses.SHOULDER)
	var hand: Vector2 = pose.hand + carry
	var way := hand - shoulder
	var d := maxf(way.length(), 0.5)
	way /= d
	# the elbow gives when the arm is short, and hangs on the lower side
	var side := way.orthogonal()
	if side.y < 0.0:
		side = -side
	var elbow := shoulder + way * d * 0.5 + side * sqrt(maxf(0.0, 9.4 * 9.4 - d * d * 0.25)) * 0.55 * reach
	var fore := (hand - elbow).normalized()
	var wrist := hand - fore * 2.2
	var n0 := (elbow - shoulder).normalized().orthogonal()
	var n1 := fore.orthogonal()
	var w := lerpf(0.5, 1.0, reach)
	# the hand first, so it comes out of the cuff
	draw_circle(hand - fore * 0.7, 1.75 * w, HAND)
	for k in 3:
		var f := fore.rotated((k - 1) * 0.34)
		draw_line(hand, hand + f * (3.3 - absf(k - 1) * 0.7) * w, HAND.darkened(0.06 * k), 1.05, true)
	draw_line(hand - fore, hand - fore + n1 * -1.9 * w + fore * 1.1, HAND.darkened(0.12), 1.0, true)   # the thumb
	var sleeve := PackedVector2Array([
		shoulder + n0 * 2.6 * w, elbow + (n0 + n1) * 1.35 * w, wrist + n1 * 2.7 * w,
		wrist + fore * 0.6, wrist - n1 * 2.7 * w, elbow - (n0 + n1) * 1.35 * w, shoulder - n0 * 2.6 * w,
	])
	if Geometry2D.triangulate_polygon(sleeve).is_empty():
		return
	draw_colored_polygon(sleeve, INK.lerp(INK_BACK, 0.75))
	draw_polyline(PackedVector2Array([sleeve[0].lerp(sleeve[1], 0.6), sleeve[1], sleeve[2]]), Color(EDGE, 0.42 * reach), 0.9, true)
	draw_polyline(PackedVector2Array([sleeve[6].lerp(sleeve[5], 0.6), sleeve[5], sleeve[4]]), Color(RIM, 0.75 * reach), 1.1, true)
	draw_line(sleeve[2], sleeve[4], Color(RIM, 0.6 * reach), 1.2, true)      # the hem of the cuff
	if not pose.arm_back:
		# the cloak's own shoulder lies over the root of the sleeve, so it comes from under the cloth
		draw_colored_polygon(PackedVector2Array([_cloth(Vector2(-3.5, -39)), _cloth(Vector2(5.8, -38)), _cloth(Vector2(6.0, -33)), _cloth(Vector2(3.5, -30.5)), _cloth(Vector2(-2.5, -31.5))]), INK)
