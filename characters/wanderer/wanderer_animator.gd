extends AnimatedSprite2D
## Plays the Wanderer's frame-by-frame animations from the movement state.
## Walk and run play at the speed that keeps the planted foot still, and switching between them keeps the step phase.

const BY_STATE := {
	Wanderer.State.IDLE: "idle", Wanderer.State.WALK: "walk", Wanderer.State.RUN: "run",
	Wanderer.State.JUMP: "jump", Wanderer.State.FALL: "fall", Wanderer.State.LAND: "land",
	Wanderer.State.DASH: "dash", Wanderer.State.ATTACK: "attack", Wanderer.State.INTERACT: "interact",
}
const LOOP_SPEED := {"walk": WandererPoses.WALK_SPEED, "run": WandererPoses.RUN_SPEED}

@onready var body: Wanderer = get_parent()
var _fx: Fx

func _ready() -> void:
	_fx = get_tree().get_first_node_in_group("fx") as Fx
	frame_changed.connect(_on_frame)
	_base_scale = scale
	body.jumped.connect(func():
		_kick(Vector2(0.84, 1.16))
		if _fx: _fx.jump(body.global_position))
	body.pogo.connect(func():
		_kick(Vector2(0.88, 1.12))
		if _fx: _fx.land(body.global_position + Vector2(0, 30), 900.0))
	body.landed.connect(func(impact: float):
		var k := clampf(impact / 1600.0, 0.06, 0.22)
		_kick(Vector2(1.0 + k, 1.0 - k))
		if _fx: _fx.land(body.global_position, impact))
	body.turned.connect(func(): if _fx and body.is_on_floor() and absf(body.velocity.x) > 60.0: _fx.skid(body.global_position, float(body.facing)))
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
	rotation = lerpf(rotation, lean, minf(1.0, delta * 10.0))

func _process(delta: float) -> void:
	_shape(delta)
	flip_h = body.facing < 0
	var want: String = BY_STATE[body.state]
	if want == "attack":
		want = ["attack", "attack_up", "attack_down"][body.attack_aim]
		if want == "attack" and body.is_on_floor() and absf(body.velocity.x) > 60.0:
			want = "attack_run"
	if animation == "attack_run" and want == "attack" or animation == "attack" and want == "attack_run":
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
		_fx.step(body.global_position + Vector2(body.facing * 2.0, 0), float(body.facing))
