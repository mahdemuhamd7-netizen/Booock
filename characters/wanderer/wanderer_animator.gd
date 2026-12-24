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
	body.jumped.connect(_on_jump)
	body.pogo.connect(_on_pogo)
	body.landed.connect(_on_land)
	body.turned.connect(_on_turn)
	body.state_changed.connect(_on_state)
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
	if animation in WandererPoses.CONTACTS and frame in WandererPoses.CONTACTS[animation] and body.is_on_floor():
		Sound.play(&"step_wood" if body.on_thin_floor() else &"step_stone", body.global_position, 0.06)

func _on_jump() -> void:
	Sound.play(&"jump", body.global_position, 0.07)
	if _fx:
		_fx.jump(body.global_position)
		_fx.ring(body.global_position, 26.0, Fx.DUST, true, 0.3)

func _on_pogo() -> void:
	Sound.play(&"pogo", body.global_position, 0.08)
	if _fx:
		var at := body.global_position + Vector2(0, 22)
		_fx.flash(at, 70.0)
		_fx.ring(at, 46.0)
		_fx.sparks(at, Vector2.ZERO, 14)
		_fx.letters(at, 3)
		_fx.shake(3.0)

func _on_land(impact: float) -> void:
	if impact < 120.0:
		return
	var hard := impact > 780.0
	Sound.play(&"land_hard" if hard else &"land", body.global_position, 0.06, -5.0 if impact < 420.0 else 0.0)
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
			_fx.skid(body.global_position, float(body.facing))

func _on_state(_from: Wanderer.State, to: Wanderer.State) -> void:
	var chest := body.global_position + Vector2(0, -26)
	if to == Wanderer.State.DASH:
		Sound.play(&"dash", chest, 0.05)
		if _fx:
			_fx.ring(chest, 34.0, Color(0.6, 0.66, 1.0), false, 0.3)
			_fx.sparks(chest, Vector2(-body.facing, 0), 9, Color(0.62, 0.68, 1.0), 240.0)
			_fx.letters(chest, 3, Color(0.62, 0.68, 1.0), 14.0)
	elif to == Wanderer.State.ATTACK:
		Sound.play(&"slash", chest, 0.05)
		if _fx:
			var dir: Vector2 = [Vector2(body.facing, 0), Vector2.UP, Vector2.DOWN][body.attack_aim]
			_fx.sparks(chest + dir * 24.0, dir, 6, Color(1.0, 0.9, 0.7), 190.0)
	elif to == Wanderer.State.INTERACT:
		Sound.play(&"page", chest)
