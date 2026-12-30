extends AnimatedSprite2D
## Plays the Wanderer's frame-by-frame animations from the movement state.
## Walk and run play at the speed that keeps the planted foot still, and switching between them keeps the step phase.

const BY_STATE := {
	Wanderer.State.IDLE: "idle", Wanderer.State.WALK: "walk", Wanderer.State.RUN: "run",
	Wanderer.State.JUMP: "jump", Wanderer.State.FALL: "fall", Wanderer.State.LAND: "land",
	Wanderer.State.DASH: "dash", Wanderer.State.ATTACK: "attack", Wanderer.State.INTERACT: "interact",
}
const STEP_AHEAD := WandererPoses.RUN_CYCLE_PX * 0.125   # half of what the body travels over a planted foot
const LOOP_SPEED := {"walk": WandererPoses.WALK_SPEED, "run": WandererPoses.RUN_SPEED}

@onready var body: Wanderer = get_parent()
var _fx: Fx

func _ready() -> void:
	_fx = get_tree().get_first_node_in_group("fx") as Fx
	frame_changed.connect(_on_frame)
	body.jumped.connect(_on_jump)
	body.pogo.connect(_on_pogo)
	body.landed.connect(_on_land)
	body.turned.connect(_on_turn)
	body.state_changed.connect(_on_state)
	_base_scale = scale
	animation_finished.connect(func(): _extra = "")
	play("idle")

# Squash and stretch on top of the drawn frames: a springy squash on landing, a stretch on take-off and
# while falling fast, a slight lean into a run and a slow breath when standing. The feet stay planted
# because the sprite's origin is at its feet. Looks only: the body and its timing are untouched.
var _base_scale := Vector2.ONE
var _sq := Vector2.ONE
var _sq_v := Vector2.ZERO
var _breath := 0.0

func _kick(to: Vector2) -> void:
	_sq = to
	_sq_v = Vector2.ZERO

func _shape(delta: float) -> void:
	var target := Vector2.ONE
	if not body.is_on_floor():
		var s := clampf(absf(body.velocity.y) / 1000.0, 0.0, 1.0) * 0.07
		target = Vector2(1.0 - s * 0.6, 1.0 + s)
	_sq_v += ((target - _sq) * 320.0 - _sq_v * 17.0) * delta
	_sq += _sq_v * delta
	var breathe := 1.0
	if body.state == Wanderer.State.IDLE:
		_breath += delta
		breathe = 1.0 + 0.012 * sin(_breath * 2.4)
	scale = _base_scale * Vector2(_sq.x, _sq.y * breathe)
	var lean := 0.0
	if body.is_on_floor() and body.state in [Wanderer.State.RUN, Wanderer.State.WALK]:
		lean = clampf(body.velocity.x / Wanderer.RUN_SPEED, -1.0, 1.0) * 0.05
	elif not body.is_on_floor() and body.state != Wanderer.State.DASH:
		# in the air he leans the way he drifts, and a little back as he rises
		lean = clampf(body.velocity.x / Wanderer.RUN_SPEED, -1.0, 1.0) * 0.08
		lean -= clampf(-body.velocity.y / 1200.0, -0.4, 0.4) * 0.04 * float(body.facing)
	rotation = lerpf(rotation, lean, minf(1.0, delta * 10.0))

## Movements that only the picture knows about: braking, swinging round, and looking about when left alone.
## Each belongs to one state and gives way the moment he does anything else.
const EXTRA_IN := {"stop": Wanderer.State.IDLE, "turn": Wanderer.State.RUN, "look": Wanderer.State.IDLE, "look_down": Wanderer.State.IDLE}
const LOOK_AFTER := Vector2(4.0, 8.0)
var _extra := ""
@onready var _slash: SlashStroke = body.get_node_or_null("Slash")

static func _side(anim: String) -> bool:
	return anim.trim_suffix("_b") in ["attack", "attack_run"]
var _look_in := 5.0

func _extra_now(delta: float) -> String:
	if body.looking_down:
		_extra = "look_down"
		_look_in = randf_range(LOOK_AFTER.x, LOOK_AFTER.y)
		return _extra
	if _extra == "look_down":
		_extra = ""
	if body.state != Wanderer.State.IDLE or body.frozen:
		_look_in = randf_range(LOOK_AFTER.x, LOOK_AFTER.y)
	elif _extra == "":
		_look_in -= delta
		if _look_in <= 0.0:
			_extra = "look"
			_look_in = randf_range(LOOK_AFTER.x, LOOK_AFTER.y)
	if _extra != "" and body.state != EXTRA_IN[_extra]:
		_extra = ""
	return _extra

func _process(delta: float) -> void:
	_shape(delta)
	flip_h = body.facing < 0
	var want: String = BY_STATE[body.state]
	var extra := _extra_now(delta)
	if extra != "":
		want = extra
	if want == "attack":
		want = ["attack", "attack_up", "attack_down"][body.attack_aim]
		if want == "attack" and body.is_on_floor() and absf(body.velocity.x) > 60.0:
			want = "attack_run"
		if body.attack_aim == Wanderer.Aim.SIDE and _slash and _slash._swing == 0:
			want += "_b"
	if want != animation and _side(want) and _side(animation) and want.ends_with("_b") == String(animation).ends_with("_b"):
		# switching between standing and running slash mid-swing keeps the swing where it is
		var f := frame
		play(want)
		set_frame_and_progress(f, frame_progress)
	if want != animation:
		if animation in LOOP_SPEED and want in LOOP_SPEED:
			var phase := (frame + frame_progress) / sprite_frames.get_frame_count(animation)
			play(want)
			set_frame_and_progress(int(phase * sprite_frames.get_frame_count(want)) % sprite_frames.get_frame_count(want), 0.0)
		else:
			play(want)
	speed_scale = clampf(absf(body.velocity.x) / LOOP_SPEED[want], 0.35, 1.8) if want in LOOP_SPEED else 1.0

var _ghost_t := 0.0
var _ghost_n := 0

func _physics_process(delta: float) -> void:
	# dash leaves a trail of fading ink copies of the Wanderer, and a loose page or two
	if body.state == Wanderer.State.DASH and _fx:
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = 0.025
			_ghost_n += 1
			_fx.ghost(sprite_frames.get_frame_texture(animation, frame), global_position, flip_h, global_scale, offset)
			if _ghost_n % 3 == 0:
				_fx.page(body.global_position, float(body.facing))

func _on_frame() -> void:
	if _fx and animation in WandererPoses.CONTACTS and frame in WandererPoses.CONTACTS[animation]:
		_fx.step(body.global_position + Vector2(body.facing * STEP_AHEAD, 0), float(body.facing))   # under the foot that lands, not under him
	if animation in WandererPoses.CONTACTS and frame in WandererPoses.CONTACTS[animation] and body.is_on_floor():
		Sound.play(_step(), body.global_position, 0.06)

## the sound of a foot on what is under him
func _step() -> StringName:
	if body.on_thin_floor() and not Sound.ground in ["metal", "glass"]:
		return &"step_wood"
	return StringName("step_" + (Sound.ground if Sound.ground != "" else "stone"))

func _on_jump() -> void:
	_kick(Vector2(0.84, 1.16))
	Sound.play(&"jump", body.global_position, 0.07)
	if _fx:
		_fx.jump(body.global_position)
		_fx.ring(body.global_position, 26.0, Fx.DUST, true, 0.3)

func _on_pogo() -> void:
	_kick(Vector2(0.88, 1.12))
	Sound.play(&"pogo", body.global_position, 0.08)
	if _fx:
		var at := body.pogo_at
		_fx.flash(at, 70.0)
		_fx.ring(at, 46.0)
		_fx.sparks(at, Vector2.ZERO, 14)
		_fx.shake(3.0)

func _on_land(impact: float) -> void:
	if impact < 120.0:
		return
	var k := clampf(impact / 1600.0, 0.06, 0.22)
	_kick(Vector2(1.0 + k, 1.0 - k))
	var hard := impact > 780.0
	Sound.play(&"land_hard" if hard else &"land", body.global_position, 0.06, -5.0 if impact < 420.0 else 0.0)
	if Sound.ground != "":
		Sound.play(_step(), body.global_position, 0.06)
	if _fx:
		_fx.land(body.global_position, impact)
		if hard:
			_fx.ring(body.global_position, 90.0, Fx.DUST, true, 0.4)
			_fx.shards(Rect2(body.global_position + Vector2(-16, -4), Vector2(32, 3)), 7, Color(0.42, 0.36, 0.3), Vector2(0, -150))
			_fx.shake(5.0)

func _on_turn() -> void:
	if body.is_on_floor() and absf(body.velocity.x) > 60.0:
		Sound.play(&"skid", body.global_position)
		if _fx:
			_fx.skid(body.global_position + Vector2(-body.facing * STEP_AHEAD, 0), float(body.facing))
	if body.state == Wanderer.State.RUN and absf(body.velocity.x) > 100.0:
		_extra = "turn"
		frame = 0

func _on_state(from: Wanderer.State, to: Wanderer.State) -> void:
	if from == Wanderer.State.RUN and to == Wanderer.State.IDLE and body.is_on_floor():
		_extra = "stop"
	var chest := body.global_position + Vector2(0, -26)
	if to == Wanderer.State.DASH:
		Sound.play(&"dash", chest, 0.05)
		if _fx:
			_fx.ring(chest, 34.0, Color(0.6, 0.66, 1.0), false, 0.3)
			_fx.sparks(chest, Vector2(-body.facing, 0), 9, Color(0.62, 0.68, 1.0), 240.0)
	elif to == Wanderer.State.ATTACK:
		Sound.play(&"slash", chest, 0.05)
	elif to == Wanderer.State.INTERACT:
		Sound.play(&"page", chest)
