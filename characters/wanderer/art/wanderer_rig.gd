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
	draw_line(foot, foot + Vector2(3.0, 0), col, 3.0, true)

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
	draw_colored_polygon(cloak, INK)
	for k in range(1, 5):   # the side toward the light is a tone warmer
		draw_colored_polygon(PackedVector2Array([cloak[k], cloak[k + 1], cloak[k + 1] - Vector2(3.6, 0), cloak[k] - Vector2(2.4, 0)]), INK.lerp(RIM, 0.16))
	for fold in [[Vector2(1.5, -33), Vector2(4, -13)], [Vector2(-3, -34), Vector2(-4.5, -13)]]:
		var a := _cloth(fold[0])
		var b := _cloth(fold[1])
		draw_line(a, b, INK_BACK.lightened(0.04), 1.3, true)
	draw_polyline(cloak.slice(0, 6), RIM, 1.6, true)
	var ring := cloak.duplicate()
	ring.append(cloak[0])
	draw_polyline(ring, EDGE * Color(1, 1, 1, 0.4), 1.1, true)

	# arm (attack, interact) comes out from under the cloak
	if pose.has("hand"):
		var shoulder := _cloth(Vector2(3, -33))
		var hand: Vector2 = pose.hand + Vector2(pose.bend * 0.6, bob)
		draw_line(shoulder, hand, INK, 3.4, true)
		draw_line(shoulder, hand, EDGE * Color(1, 1, 1, 0.35), 0.8, true)
		draw_circle(hand, 1.7, HAND)

	var face: Vector2 = _cloth(Vector2(4.2, -41.5)) + pose.get("look", Vector2.ZERO)
	draw_circle(face, 4.3, Color(0.015, 0.013, 0.012))
	for e in [Vector2(1.7, -0.3), Vector2(-0.6, -0.5)]:
		var c: Vector2 = face + e
		if pose.eyes < 0.5:
			draw_line(c - Vector2(1, 0), c + Vector2(1, 0), EYE, 0.8, true)
		else:
			draw_circle(c, 0.95, EYE)

	# the slash: a crescent of light that sweeps forward and fades
	if pose.has("slash"):
		var s: Dictionary = pose.slash
		# side: from over the head round to the front; up: from the front over the head; down: under the feet
		var arc: Array = {"side": [-120.0, 32.0, Vector2(4, -30)], "up": [-10.0, -175.0, Vector2(2, -40)], "down": [-20.0, 160.0, Vector2(2, -14)]}[s.get("dir", "side")]
		var a0 := deg_to_rad(arc[0])
		var a1 := lerpf(a0, deg_to_rad(arc[1]), s.sweep)
		var start := lerpf(a0, a1, s.tail)
		var centre: Vector2 = arc[2]
		if absf(a1 - start) > 0.02:
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			for k in 13:
				var a := lerpf(start, a1, k / 12.0)
				var thick := sin(PI * k / 12.0)
				outer.append(centre + Vector2(cos(a), sin(a)) * 33.0)
				inner.append(centre + Vector2(cos(a), sin(a)) * (33.0 - 2.0 - 9.0 * thick))
			inner.reverse()
			var poly := outer + inner
			draw_colored_polygon(poly, Color(1.0, 0.93, 0.8, 0.85 * s.alpha))
			draw_polyline(outer, RIM * Color(1, 1, 1, s.alpha), 1.6, true)
	draw_set_transform(Vector2.ZERO)
