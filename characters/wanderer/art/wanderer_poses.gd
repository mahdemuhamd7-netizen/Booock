class_name WandererPoses
## Pose of every frame of every animation. Frame i of n is a moment u = i / n of the motion,
## so loops close cleanly and no frame repeats.
## Walk and run strides are sized so a planted foot moves back exactly as fast as the body moves forward.

const SCALE := 1.15            # rig units -> world pixels (same size as stage 1)
const FPS := 60.0
const WALK_SPEED := 120.0
const RUN_SPEED := 240.0
const WALK_CYCLE_PX := 56.0    # two steps
const RUN_CYCLE_PX := 96.0

## name: [frames, loops]
const ANIMS := {
	"idle": [120, true],
	"walk": [int(WALK_CYCLE_PX / WALK_SPEED * FPS), true],   # 28
	"run": [int(RUN_CYCLE_PX / RUN_SPEED * FPS), true],      # 24
	"jump": [18, false],
	"fall": [12, true],
	"land": [12, false],
	"dash": [11, false],
	"attack": [20, false],
	"attack_run": [20, false],
	"attack_b": [20, false],       # the return stroke: from below, upward
	"attack_run_b": [20, false],
	"attack_up": [20, false],
	"attack_down": [16, false],
	"interact": [30, false],
	"stop": [14, false],     # braking out of a run
	"turn": [9, false],      # swinging round at speed
	"look": [132, false],    # left alone a while, he looks behind him
	"look_down": [96, true], # the stick held down: he bends a little and looks at the ground below
}
## frames where a foot touches the ground (for footstep dust)
const CONTACTS := {"walk": [0, 14], "run": [0, 12], "attack_run": [0, 12], "attack_run_b": [0, 12]}

## The strokes of the slash: from angle, to angle, centre, radius, how flat it looks, its tilt. The arm and
## the drawn stroke (slash.gd) both follow these, so the hand is always at the head of the ink.
const STROKES := {
	"side0": [-128.0, 58.0, Vector2(2, -31), 47.0, 0.70, -0.10],
	"side1": [112.0, -74.0, Vector2(2, -31), 47.0, 0.62, 0.16],
	"up": [18.0, -198.0, Vector2(1, -40), 43.0, 0.92, 0.0],
	"down": [-22.0, 202.0, Vector2(1, -16), 42.0, 0.92, 0.0],
}
const STROKE_LIVE := Vector2(0.14, 0.82)      # the part of the attack the stroke is seen in
const SHOULDER := Vector2(3.0, -33.0)
const ARM := 17.5

## How far along its sweep the head of the stroke is, at v (0 to 1) of the time it is seen.
static func stroke_head(v: float) -> float:
	return 1.0 - pow(1.0 - clampf(v / 0.42, 0.0, 1.0), 3.0)

## The arm through an attack: slips out from under the cloak while drawing back, leads the stroke round,
## then sinks and slips in again.
static func _swing_arm(p: Dictionary, stroke: String, u: float) -> void:
	var s: Array = STROKES[stroke]
	var from := deg_to_rad(s[0])
	var to := deg_to_rad(s[1])
	var a := lerpf(from, to, stroke_head(inverse_lerp(STROKE_LIVE.x, STROKE_LIVE.y, u)))
	a -= signf(to - from) * 0.45 * smoothstep(0.0, STROKE_LIVE.x, u) * (1.0 - smoothstep(STROKE_LIVE.x, 0.24, u))
	var home := smoothstep(0.52, 0.95, u)
	var reach := smoothstep(0.0, 0.13, u) * (1.0 - smoothstep(0.62, 0.97, u))
	var way := Vector2(cos(a), sin(a) * float(s[4])).rotated(s[5])
	# it goes home on the side it ended, in front of him or behind
	way = way.lerp(Vector2(0.35 if s[1] < 90.0 and s[1] > -90.0 else -0.75, 0.9), home).normalized()
	_arm(p, way, reach)

static func _arm(p: Dictionary, way: Vector2, reach: float) -> void:
	p.hand = SHOULDER + way * ARM * lerpf(0.25, 1.0, reach)
	p.reach = reach
	p.arm_back = way.x < -0.3

static func _scarf(bob: float, wind: float, droop: float, wave: float, amp: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(-4, -37 + bob)])
	var base := Vector2(-wind, droop).angle()
	var sag := clampf(1.0 - wind / 34.0, 0.0, 1.0) * 0.45   # cloth hangs more the slower it moves
	for k in range(1, 7):
		var a := lerp_angle(base, PI * 0.5, sag * k / 6.0) + sin(wave + k * 0.9) * amp * (k / 6.0)
		pts.append(pts[k - 1] + Vector2(cos(a), sin(a)) * 5.0)
	return pts

static func _base() -> Dictionary:
	return {"bob": 0.0, "hem": 0.0, "lift": 0.0, "flap": 0.0, "lean": 0.0, "squash": Vector2.ONE,
		"hip_y": -16.0, "feet": [Vector2(4, 0), Vector2(-3.5, 0)], "eyes": 1.0, "streak": 0.0,
		"bend": 0.0, "head": Vector2.ZERO, "puff": 0.0, "wave": Vector2.ZERO}

static func _stride(u: float, contact: float, half: float, lift: float) -> Array:
	var feet := []
	for k in 2:
		var uk := fposmod(u + 0.5 * k, 1.0)
		if uk < contact:
			feet.append(Vector2(lerpf(half, -half, uk / contact), 0))
		else:
			var s := (uk - contact) / (1.0 - contact)
			feet.append(Vector2(lerpf(-half, half, smoothstep(0.0, 1.0, s)), -sin(PI * s) * lift))
	return feet

static func make(anim: String, i: int) -> Dictionary:
	if anim.begins_with("attack_run"):
		# the side slash while running: upper body from the slash, legs keep the run's stride
		var a := make(anim.replace("_run", ""), i)
		var r := make("run", i % int(ANIMS["run"][0]))
		for k in ["feet", "hip_y", "bob", "hem", "flap", "wave"]:
			a[k] = r[k]
		a.lean = r.lean + a.lean
		return a
	var n: int = ANIMS[anim][0]
	var u := float(i) / n
	var p := _base()
	match anim:
		"idle":
			var b := sin(TAU * u)
			p.bob = b * 1.0
			p.hip_y = -16.0 + b * 0.4
			p.hem = sin(TAU * u + 1.0) * 0.9
			p.flap = sin(TAU * u * 2.0) * 0.6
			p.bend = sin(TAU * u - 0.6) * 0.7
			p.head = Vector2(sin(TAU * u - 1.1) * 0.5, -maxf(0.0, b) * 0.5)
			p.wave = Vector2(TAU * u * 2.0, 0.9)
			p.eyes = 0.0 if u >= 0.62 and u < 0.66 else 1.0
			p.scarf = _scarf(p.bob, 1.5, 4.0, TAU * u * 2.0, 0.45)
		"walk":
			var half := WALK_CYCLE_PX * 0.5 / 2.0 / SCALE          # body travel while one foot is planted
			p.feet = _stride(u, 0.5, half, 5.0)
			p.bob = cos(TAU * 2.0 * u) * 1.0
			p.lean = 0.05
			p.bend = 1.6
			p.head = Vector2(cos(TAU * 2.0 * u) * 0.4, sin(TAU * 2.0 * u) * 0.5)
			p.wave = Vector2(TAU * 2.0 * u, 1.6)
			p.hem = -2.5 + sin(TAU * 2.0 * u) * 0.8
			p.flap = sin(TAU * u) * 1.5
			p.scarf = _scarf(p.bob, 8.0, 5.0, TAU * 2.0 * u, 0.45)
		"run":
			var half := RUN_CYCLE_PX * 0.25 / 2.0 / SCALE
			p.feet = _stride(u, 0.25, half, 8.0)
			p.hip_y = -15.5
			var beat := TAU * 2.0 * (u - 0.125)     # twice a cycle: down on each foot, up between
			p.bob = cos(beat) * 1.5
			p.lean = 0.13 + sin(beat) * 0.012
			p.bend = 3.4 + cos(beat - 0.7) * 0.9     # the back coils as he lands and opens as he pushes off
			p.head = Vector2(0.6 + sin(beat - 0.9) * 0.5, -cos(beat - 0.8) * 0.8)
			p.wave = Vector2(-TAU * 2.0 * u, 2.7)
			p.lift = -1.0 + sin(beat - 1.2) * 1.0
			p.hem = -5.5 + sin(TAU * 2.0 * u) * 1.2
			p.flap = sin(TAU * u) * 2.5
			p.scarf = _scarf(p.bob, 16.0, 3.0, TAU * 2.0 * u, 0.5)
		"jump":
			# down, off, and the cloth left behind; at the top it catches up and opens
			var off := smoothstep(0.0, 0.18, u)
			var top := smoothstep(0.45, 1.0, u)
			p.squash = Vector2(1.16, 0.84).lerp(Vector2(0.86, 1.15), off).lerp(Vector2(0.97, 1.03), top)
			var tuck := smoothstep(0.08, 0.5, u)
			p.feet = [Vector2(4, 0).lerp(Vector2(4, -8), tuck), Vector2(-3.5, 0).lerp(Vector2(-5, -1.5), tuck)]
			p.lift = lerpf(4.5 * off, -1.5, top)
			p.hem = lerpf(-2.5 * off, -0.5, top)
			p.puff = lerpf(-0.16 * off, 0.16, top)
			p.bend = lerpf(2.4 * off, 0.8, top)
			p.head = Vector2(0.5, -1.2 * off + 1.4 * top)
			p.wave = Vector2(TAU * u * 1.5, 1.4)
			p.lean = 0.05
			p.scarf = _scarf(0.0, 4.0, 8.0 * tuck + 2.0, TAU * u, 0.25)
		"fall":
			var w := sin(TAU * u)
			p.feet = [Vector2(4, -2.5 + w * 0.8), Vector2(-4.5, 0 - w * 0.8)]
			p.lift = -6.5 + w * 1.0
			p.puff = 0.36 + w * 0.05          # the cloak fills with air
			p.bend = 1.2
			p.head = Vector2(0.4, 0.6)
			p.look = Vector2(0.4, 0.9)        # eyes on where he will land
			p.wave = Vector2(TAU * u, 2.3)
			p.hem = sin(TAU * u + 0.7) * 1.0
			p.flap = cos(TAU * u) * 1.2
			p.scarf = _scarf(0.0, 3.0, -3.0, TAU * u, 0.45)
		"land":
			var e := 1.0 - pow(1.0 - u, 3.0)
			p.squash = Vector2(1.24, 0.76).lerp(Vector2.ONE, e) + Vector2(-0.05, 0.05) * sin(PI * e)
			p.puff = 0.42 * (1.0 - e) * cos(PI * 1.2 * u)     # the cloak drops after him and settles
			p.bend = 4.0 * (1.0 - e)
			p.head = Vector2(0.8, 2.4) * (1.0 - e)
			p.wave = Vector2(TAU * u, 2.2 * (1.0 - u))
			p.feet = [Vector2(5, 0), Vector2(-5, 0)]
			p.hip_y = lerpf(-14.0, -16.0, e)
			p.lift = lerpf(-2.0, 0.0, e) + sin(PI * e) * 1.0
			p.scarf = _scarf(0.0, 2.0, lerpf(-2.0, 4.0, e), PI * u, 0.3)
		"dash":
			p.lean = 0.32
			p.squash = Vector2(1.15, 0.9).lerp(Vector2(1.05, 0.96), u)
			p.hem = -9.0 + sin(PI * u) * 1.5
			p.bend = 3.0
			p.wave = Vector2(-TAU * 2.0 * u, 2.6)
			p.flap = -3.0
			p.feet = [Vector2(5, -4 + u), Vector2(-8, -3 - u * 0.5)]
			p.streak = 1.0 - u * 0.7
			p.scarf = _scarf(0.0, 30.0, 0.5, TAU * u, 0.15)
		"attack", "attack_b":
			_swing_arm(p, "side1" if anim == "attack" else "side0", u)
			p.feet = [Vector2(6, 0), Vector2(-6, 0)]
			p.hip_y = -15.5
			if u < 0.2:
				var w := smoothstep(0.0, 0.2, u)
				p.lean = -0.08 * w
				p.bend = -4.0 * w
				p.head = Vector2(-0.8, 0.4) * w
				p.feet = [Vector2(6, 0).lerp(Vector2(4, 0), w), Vector2(-6, 0).lerp(Vector2(-7, 0), w)]
				p.wave = Vector2(1.5 * w, 1.6 * w)
			elif u < 0.5:
				var s := (u - 0.2) / 0.3
				var throw := smoothstep(0.0, 0.7, s)
				p.lean = lerpf(-0.08, 0.1, s)
				p.bend = lerpf(-4.0, 5.5, throw)
				p.head = Vector2(-0.8, 0.4).lerp(Vector2(1.6, 0.4), throw)
				p.feet = [Vector2(4, 0).lerp(Vector2(10, 0), throw), Vector2(-7, 0)]
				p.wave = Vector2(1.5 + 3.0 * s, 1.6 + 2.0 * s)
			else:
				var r := (u - 0.5) / 0.5
				p.lean = lerpf(0.1, 0.0, r)
				p.bend = lerpf(5.5, 0.0, smoothstep(0.1, 1.0, r))
				p.head = Vector2(1.6, 0.4) * (1.0 - r)
				p.feet = [Vector2(10, 0).lerp(Vector2(5, 0), smoothstep(0.3, 1.0, r)), Vector2(-7, 0).lerp(Vector2(-4, 0), smoothstep(0.3, 1.0, r))]
				p.wave = Vector2(4.5 + 3.5 * r, 3.6 * (1.0 - r))
			p.hem = -1.5 - p.lean * 22.0
			p.scarf = _scarf(0.0, 5.0 + p.lean * 40.0, 3.0, TAU * u, 0.3)
		"attack_up":
			_swing_arm(p, "up", u)
			p.feet = [Vector2(4, 0), Vector2(-5, 0)]
			p.hip_y = -16.0
			p.wave = Vector2(TAU * u, 2.2 * sin(PI * u))
			p.head = Vector2(-0.6, -1.0) * sin(PI * u)
			p.look = Vector2(-0.6, -1.4) * sin(PI * u)
			if u < 0.2:
				var w := smoothstep(0.0, 0.2, u)
				p.squash = Vector2(1.0 + 0.06 * w, 1.0 - 0.06 * w)
			elif u < 0.5:
				p.squash = Vector2(0.95, 1.06)
			else:
				var r := (u - 0.5) / 0.5
				p.squash = Vector2(0.95, 1.06).lerp(Vector2.ONE, r)
			p.scarf = _scarf(0.0, 3.0, 4.0, TAU * u, 0.35)
		"attack_down":
			_swing_arm(p, "down", u)
			# in the air: knees up, the slash sweeps under the feet
			p.feet = [Vector2(4, -7), Vector2(-4, -5)]
			p.lift = -5.0
			p.puff = 0.3
			p.bend = 3.0 * sin(PI * u)
			p.look = Vector2(0.4, 1.0)
			p.wave = Vector2(TAU * u, 2.4)
			p.scarf = _scarf(0.0, 3.0, -4.0, TAU * u, 0.4)
		"interact":
			var e := smoothstep(0.0, 1.0, u)
			p.lean = 0.06 * e
			_arm(p, Vector2(0.45, 0.75).lerp(Vector2(1.0, 0.08), e).normalized(), smoothstep(0.0, 0.55, u))
			p.look = Vector2(0.8 * e, -0.4 * e)
			p.hem = sin(PI * u) * 0.8
			p.bend = 2.6 * e
			p.wave = Vector2(PI * u, 1.0)
			p.scarf = _scarf(0.0, 2.0, 4.0, PI * u, 0.3)
		"stop":
			# weight thrown back over a planted foot while the cloak carries on past him, swings back and rests
			var e := 1.0 - pow(1.0 - u, 2.0)
			var sway := exp(-3.2 * u) * cos(u * 8.5)
			p.lean = -0.13 * sway
			p.bend = -3.0 * sway
			p.head = Vector2(1.6 * sway, 0.8 * (1.0 - e))
			p.hem = 6.5 * sway
			p.flap = 5.0 * sway
			p.puff = 0.12 * (1.0 - e)
			p.hip_y = lerpf(-14.6, -16.0, e)
			p.bob = 1.4 * (1.0 - e)
			p.wave = Vector2(u * 7.0, 2.6 * (1.0 - u))
			p.feet = [Vector2(9, 0).lerp(Vector2(4, 0), smoothstep(0.35, 1.0, u)), Vector2(-5, 0).lerp(Vector2(-3.5, 0), e)]
		"turn":
			# he is already facing the new way: narrow, low, the cloth still flying the old way
			var e := smoothstep(0.0, 1.0, u)
			p.squash = Vector2(0.58, 1.05).lerp(Vector2.ONE, e)
			p.lean = lerpf(-0.12, 0.13, e)
			p.bend = lerpf(-2.0, 3.4, e)
			p.head = Vector2(2.0 * (1.0 - e), 0.6)
			p.hem = lerpf(9.0, -5.0, e)
			p.flap = lerpf(12.0, 0.0, e)
			p.puff = 0.3 * sin(PI * u)
			p.wave = Vector2(-u * 5.0, 2.8)
			p.hip_y = -14.8
			p.bob = 1.5 * (1.0 - e)
			p.feet = [Vector2(-3, 0).lerp(Vector2(9, 0), e), Vector2(6, 0).lerp(Vector2(-6, 0), e)]
		"look_down":
			# leaning over, hood tipped down, eyes on the floor ahead of his feet; breathing slowly
			var b := sin(TAU * u)
			p.bob = 0.6 + b * 0.5
			p.hip_y = -15.2 + b * 0.25
			p.bend = 2.6 + b * 0.25
			p.head = Vector2(1.8, 2.2 + b * 0.2)
			p.look = Vector2(1.4, 3.4)
			p.hem = 0.8 + sin(TAU * u + 1.0) * 0.5
			p.flap = sin(TAU * 2.0 * u) * 0.4
			p.wave = Vector2(TAU * 2.0 * u, 0.6)
			p.feet = [Vector2(4.5, 0), Vector2(-4.0, 0)]
			p.eyes = 0.0 if u >= 0.62 and u < 0.65 else 1.0
		"look":
			# head round to the back, a pause, up at the shelves, and home again
			var b := sin(TAU * 2.0 * u)
			var back := smoothstep(0.06, 0.16, u) * (1.0 - smoothstep(0.4, 0.5, u))
			var up := smoothstep(0.52, 0.62, u) * (1.0 - smoothstep(0.86, 0.96, u))
			p.bob = b * 1.0
			p.hip_y = -16.0 + b * 0.4
			p.hem = sin(TAU * 2.0 * u + 1.0) * 0.9 + 1.4 * back
			p.flap = sin(TAU * 4.0 * u) * 0.6
			p.bend = -1.8 * back - 0.8 * up
			p.head = Vector2(-1.6 * back, -1.0 * up)
			p.look = Vector2(-6.6 * back - 0.8 * up, -1.6 * up)
			p.wave = Vector2(TAU * 4.0 * u, 0.9)
			p.eyes = 0.0 if (u >= 0.105 and u < 0.135) or (u >= 0.46 and u < 0.49) or (u >= 0.72 and u < 0.74) else 1.0
	if not p.has("scarf"):
		p.scarf = _scarf(p.bob, 2.0, 4.0, 0.0, 0.0)
	return p
