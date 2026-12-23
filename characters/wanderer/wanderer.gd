class_name Wanderer
extends CharacterBody2D
## The Wanderer (الرحّال): movement only. Animation lives in wanderer_animator.gd and just reads `state`.

enum State { IDLE, WALK, RUN, JUMP, FALL, LAND, DASH, ATTACK, INTERACT }

const WALK_SPEED := WandererPoses.WALK_SPEED     # 120, the speed the walk frames are drawn for
const RUN_SPEED := WandererPoses.RUN_SPEED       # 240
const RUN_AFTER := 0.35          # hold a direction this long on the ground and walking turns into running
const ACCEL_GROUND := 1500.0
const TURN_GROUND := 3600.0      # reversing on the ground snaps round quickly
const FRICTION_GROUND := 2600.0
const ACCEL_AIR := 1300.0
const DRAG_AIR := 700.0
const GRAVITY_UP := 1700.0
const GRAVITY_DOWN := 2500.0
const JUMP_SPEED := 600.0        # apex ~106 px
const JUMP_CUT := 0.45
const MAX_FALL := 900.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12
const DASH_SPEED := 620.0
const DASH_COOLDOWN := 0.45
const LAND_MIN_IMPACT := 250.0
## state lengths match the frame counts so each animation plays exactly once
const DASH_TIME := 11.0 / WandererPoses.FPS
const ATTACK_TIME := 20.0 / WandererPoses.FPS
const ATTACK_HIT := Vector2(0.2, 0.5) * ATTACK_TIME   # when the slash can hit
const LAND_TIME := 12.0 / WandererPoses.FPS
const INTERACT_TIME := 30.0 / WandererPoses.FPS

signal jumped
signal landed(impact: float)
signal turned
signal state_changed(from: State, to: State)

var frozen := false:
	set(v):
		frozen = v
		if v:
			_buffer = 0.0
var facing := 1
var state := State.IDLE

var _coyote := 0.0
var _buffer := 0.0
var _was_on_floor := false
var _held := 0.0
var _air_speed := WALK_SPEED
var _timer := 0.0
var _dash_cool := 0.0
var _air_dash := true

@onready var hitbox: Area2D = $Hitbox

func start_interact() -> void:
	velocity.x = 0.0
	_set_state(State.INTERACT)
	_timer = INTERACT_TIME

func attack_hitting() -> bool:
	return state == State.ATTACK and ATTACK_TIME - _timer >= ATTACK_HIT.x and ATTACK_TIME - _timer <= ATTACK_HIT.y

func _physics_process(delta: float) -> void:
	var dir := 0.0 if frozen else Input.get_axis("move_left", "move_right")
	var on_floor := is_on_floor()
	_timer -= delta
	_dash_cool -= delta
	if on_floor:
		_air_dash = true

	_coyote = COYOTE_TIME if on_floor else _coyote - delta
	_buffer -= delta
	if not frozen and Input.is_action_just_pressed("jump"):
		_buffer = JUMP_BUFFER

	# actions that take over movement for a moment
	if not frozen and state != State.DASH and state != State.INTERACT:
		if Input.is_action_just_pressed("dash") and _dash_cool <= 0.0 and (on_floor or _air_dash):
			if dir != 0.0:
				_face(signf(dir))
			_air_dash = on_floor
			_dash_cool = DASH_COOLDOWN
			_timer = DASH_TIME
			_set_state(State.DASH)
		elif Input.is_action_just_pressed("attack") and state != State.ATTACK:
			_timer = ATTACK_TIME
			_set_state(State.ATTACK)

	if state == State.DASH:
		velocity = Vector2(facing * DASH_SPEED, 0.0)
		move_and_slide()
		if _timer <= 0.0:
			velocity.x = facing * RUN_SPEED
			_air_speed = RUN_SPEED
			_held = RUN_AFTER
			_set_state(_resolve(dir))
		_was_on_floor = is_on_floor()
		return

	velocity.y = minf(velocity.y + (GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN) * delta, MAX_FALL)
	var can_jump := state != State.INTERACT and not frozen
	if can_jump and _buffer > 0.0 and _coyote > 0.0:
		velocity.y = -JUMP_SPEED
		_buffer = 0.0
		_coyote = 0.0
		_air_speed = maxf(WALK_SPEED, absf(velocity.x))
		jumped.emit()
	elif velocity.y < 0.0 and not frozen and Input.is_action_just_released("jump"):
		velocity.y *= JUMP_CUT

	# walking becomes running after holding a direction on the ground
	_held = _held + delta if dir != 0.0 and on_floor else (_held if dir != 0.0 else 0.0)
	var top := (RUN_SPEED if _held >= RUN_AFTER else WALK_SPEED) if on_floor else _air_speed
	if state == State.ATTACK:
		top = WALK_SPEED * 0.4
	if state == State.INTERACT:
		dir = 0.0
	var rate: float
	if dir != 0.0:
		rate = ACCEL_GROUND if on_floor else ACCEL_AIR
		if on_floor and velocity.x * dir < 0.0:
			rate = TURN_GROUND
		if state != State.ATTACK:
			_face(signf(dir))
	else:
		rate = FRICTION_GROUND if on_floor else DRAG_AIR
	velocity.x = move_toward(velocity.x, dir * top, rate * delta)

	var fall_speed := velocity.y
	move_and_slide()
	if is_on_floor() and not _was_on_floor:
		landed.emit(fall_speed)
		if fall_speed > LAND_MIN_IMPACT and state != State.ATTACK and state != State.INTERACT:
			_timer = LAND_TIME
			_set_state(State.LAND)
	_was_on_floor = is_on_floor()

	var timed := state in [State.LAND, State.ATTACK, State.INTERACT]
	var land_cancel := state == State.LAND and (dir != 0.0 or velocity.y < 0.0)
	if not timed or _timer <= 0.0 or land_cancel:
		_set_state(_resolve(dir))
	hitbox.monitoring = attack_hitting()
	hitbox.scale.x = facing

func _resolve(dir: float) -> State:
	if not is_on_floor():
		return State.JUMP if velocity.y < 0.0 else State.FALL
	var speed := absf(velocity.x)
	if dir == 0.0 and speed < 5.0:
		return State.IDLE
	return State.RUN if speed > (WALK_SPEED + RUN_SPEED) * 0.5 else State.WALK

func _face(f: float) -> void:
	if int(f) != facing:
		facing = int(f)
		turned.emit()

func _set_state(s: State) -> void:
	if s != state:
		var old := state
		state = s
		state_changed.emit(old, s)
