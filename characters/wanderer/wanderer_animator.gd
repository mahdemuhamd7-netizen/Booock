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
	body.jumped.connect(func(): if _fx: _fx.jump(body.global_position))
	body.pogo.connect(func(): if _fx: _fx.land(body.global_position + Vector2(0, 30), 900.0))
	body.landed.connect(func(impact: float): if _fx: _fx.land(body.global_position, impact))
	body.turned.connect(func(): if _fx and body.is_on_floor() and absf(body.velocity.x) > 60.0: _fx.skid(body.global_position, float(body.facing)))
	play("idle")

func _process(_delta: float) -> void:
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
