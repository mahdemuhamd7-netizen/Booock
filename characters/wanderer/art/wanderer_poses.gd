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
	"attack_up": [20, false],
	"attack_down": [16, false],
	"interact": [30, false],
}
## frames where a foot touches the ground (for footstep dust)
const CONTACTS := {"walk": [0, 14], "run": [0, 12], "attack_run": [0, 12]}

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
		"hip_y": -16.0, "feet": [Vector2(4, 0), Vector2(-3.5, 0)], "eyes": 1.0, "streak": 0.0}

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
	if anim == "attack_run":
		# the side slash while running: upper body from the slash, legs keep the run's stride
		var a := make("attack", i)
		var r := make("run", i % int(ANIMS["run"][0]))
		for k in ["feet", "hip_y", "bob", "hem", "flap"]:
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
			p.eyes = 0.0 if u >= 0.62 and u < 0.66 else 1.0
			p.scarf = _scarf(p.bob, 1.5, 4.0, TAU * u * 2.0, 0.45)
		"walk":
			var half := WALK_CYCLE_PX * 0.5 / 2.0 / SCALE          # body travel while one foot is planted
			p.feet = _stride(u, 0.5, half, 5.0)
			p.bob = cos(TAU * 2.0 * u) * 1.0
			p.lean = 0.07
			p.hem = -2.5 + sin(TAU * 2.0 * u) * 0.8
			p.flap = sin(TAU * u) * 1.5
			p.scarf = _scarf(p.bob, 8.0, 5.0, TAU * 2.0 * u, 0.45)
		"run":
			var half := RUN_CYCLE_PX * 0.25 / 2.0 / SCALE
			p.feet = _stride(u, 0.25, half, 8.0)
			p.hip_y = -15.5
			p.bob = cos(TAU * 2.0 * (u - 0.125)) * 1.5
			p.lean = 0.16
			p.hem = -5.0 + sin(TAU * 2.0 * u) * 1.0
			p.flap = sin(TAU * u) * 2.5
			p.scarf = _scarf(p.bob, 16.0, 3.0, TAU * 2.0 * u, 0.5)
		"jump":
			var sq := Vector2(1.15, 0.85).lerp(Vector2(0.82, 1.22), smoothstep(0.0, 0.3, u)) if u < 0.3 \
				else Vector2(0.82, 1.22).lerp(Vector2(0.96, 1.04), smoothstep(0.3, 1.0, u))
			p.squash = sq
			var tuck := smoothstep(0.1, 0.5, u)
			p.feet = [Vector2(4, 0).lerp(Vector2(2, -6), tuck), Vector2(-3.5, 0).lerp(Vector2(-3, -3), tuck)]
			p.lift = 3.0 * tuck
			p.lean = 0.05
			p.scarf = _scarf(0.0, 4.0, 8.0 * tuck + 2.0, TAU * u, 0.25)
		"fall":
			var w := sin(TAU * u)
			p.feet = [Vector2(3, -1 + w * 0.6), Vector2(-4, 0 - w * 0.6)]
			p.lift = -4.0 + w * 1.2
			p.hem = sin(TAU * u + 0.7) * 1.0
			p.flap = cos(TAU * u) * 1.2
			p.scarf = _scarf(0.0, 3.0, -3.0, TAU * u, 0.45)
		"land":
			var e := 1.0 - pow(1.0 - u, 3.0)
			p.squash = Vector2(1.3, 0.72).lerp(Vector2.ONE, e)
			p.feet = [Vector2(5, 0), Vector2(-5, 0)]
			p.hip_y = lerpf(-14.0, -16.0, e)
			p.lift = lerpf(-2.0, 0.0, e) + sin(PI * e) * 1.0
			p.scarf = _scarf(0.0, 2.0, lerpf(-2.0, 4.0, e), PI * u, 0.3)
		"dash":
			p.lean = 0.32
			p.squash = Vector2(1.15, 0.9).lerp(Vector2(1.05, 0.96), u)
			p.hem = -9.0 + sin(PI * u) * 1.5
			p.flap = -3.0
			p.feet = [Vector2(5, -4 + u), Vector2(-8, -3 - u * 0.5)]
			p.streak = 1.0 - u * 0.7
			p.scarf = _scarf(0.0, 30.0, 0.5, TAU * u, 0.15)
		"attack":
			p.feet = [Vector2(6, 0), Vector2(-6, 0)]
			p.hip_y = -15.5
			if u < 0.2:
				var w := smoothstep(0.0, 0.2, u)
				p.lean = -0.08 * w
				p.hand = Vector2(-2, -30).lerp(Vector2(-6, -31), w)
			elif u < 0.5:
				var s := (u - 0.2) / 0.3
				p.lean = lerpf(-0.08, 0.1, s)
				p.hand = Vector2(-6, -31).lerp(Vector2(15, -28), smoothstep(0.0, 1.0, s))
				p.slash = {"sweep": s, "tail": 0.0, "alpha": 1.0}
			else:
				var r := (u - 0.5) / 0.5
				p.lean = lerpf(0.1, 0.0, r)
				p.hand = Vector2(15, -28).lerp(Vector2(3, -24), smoothstep(0.0, 1.0, r))
				p.slash = {"sweep": 1.0, "tail": r, "alpha": 1.0 - r}
			p.hem = -1.5 - p.lean * 10.0
			p.scarf = _scarf(0.0, 5.0 + p.lean * 40.0, 3.0, TAU * u, 0.3)
		"attack_up":
			p.feet = [Vector2(4, 0), Vector2(-5, 0)]
			p.hip_y = -16.0
			if u < 0.2:
				var w := smoothstep(0.0, 0.2, u)
				p.squash = Vector2(1.0 + 0.06 * w, 1.0 - 0.06 * w)
				p.hand = Vector2(4, -26).lerp(Vector2(8, -22), w)
			elif u < 0.5:
				var s := (u - 0.2) / 0.3
				p.squash = Vector2(0.95, 1.06)
				p.hand = Vector2(8, -22).lerp(Vector2(2, -52), smoothstep(0.0, 1.0, s))
				p.slash = {"sweep": s, "tail": 0.0, "alpha": 1.0, "dir": "up"}
			else:
				var r := (u - 0.5) / 0.5
				p.squash = Vector2(0.95, 1.06).lerp(Vector2.ONE, r)
				p.hand = Vector2(2, -52).lerp(Vector2(3, -26), smoothstep(0.0, 1.0, r))
				p.slash = {"sweep": 1.0, "tail": r, "alpha": 1.0 - r, "dir": "up"}
			p.scarf = _scarf(0.0, 3.0, 4.0, TAU * u, 0.35)
		"attack_down":
			# in the air: knees up, the slash sweeps under the feet
			p.feet = [Vector2(4, -7), Vector2(-4, -5)]
			p.lift = -3.0
			if u < 0.2:
				p.hand = Vector2(4, -30).lerp(Vector2(10, -34), smoothstep(0.0, 0.2, u))
			elif u < 0.55:
				var s := (u - 0.2) / 0.35
				p.hand = Vector2(10, -34).lerp(Vector2(2, -6), smoothstep(0.0, 1.0, s))
				p.slash = {"sweep": s, "tail": 0.0, "alpha": 1.0, "dir": "down"}
			else:
				var r := (u - 0.55) / 0.45
				p.hand = Vector2(2, -6).lerp(Vector2(4, -26), smoothstep(0.0, 1.0, r))
				p.slash = {"sweep": 1.0, "tail": r, "alpha": 1.0 - r, "dir": "down"}
			p.scarf = _scarf(0.0, 3.0, -4.0, TAU * u, 0.4)
		"interact":
			var e := smoothstep(0.0, 1.0, u)
			p.lean = 0.06 * e
			p.hand = Vector2(3, -26).lerp(Vector2(13, -32), e)
			p.look = Vector2(0.8 * e, -0.4 * e)
			p.hem = sin(PI * u) * 0.8
			p.scarf = _scarf(0.0, 2.0, 4.0, PI * u, 0.3)
	if not p.has("scarf"):
		p.scarf = _scarf(p.bob, 2.0, 4.0, 0.0, 0.0)
	return p
