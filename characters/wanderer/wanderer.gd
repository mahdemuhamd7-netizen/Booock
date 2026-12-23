class_name Wanderer
extends CharacterBody2D
## The Wanderer (الرحّال): walk and jump with coyote time, jump buffer and variable height.

const RUN_SPEED := 250.0
const ACCEL_GROUND := 2000.0
const TURN_GROUND := 3600.0        # reversing on the ground snaps round quickly
const FRICTION_GROUND := 2600.0
const ACCEL_AIR := 1300.0
const DRAG_AIR := 700.0
const GRAVITY_UP := 1700.0
const GRAVITY_DOWN := 2500.0
const JUMP_SPEED := 600.0        # apex ~106 px with GRAVITY_UP
const JUMP_CUT := 0.45           # releasing jump early keeps 45% of the rise speed
const MAX_FALL := 900.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12

signal jumped
signal landed(impact: float)

var frozen := false:
	set(v):
		frozen = v
		if v:
			_buffer = 0.0
var facing := 1

var _coyote := 0.0
var _buffer := 0.0
var _was_on_floor := false

func _physics_process(delta: float) -> void:
	var dir := 0.0 if frozen else Input.get_axis("move_left", "move_right")
	var on_floor := is_on_floor()

	_coyote = COYOTE_TIME if on_floor else _coyote - delta
	_buffer -= delta
	if not frozen and Input.is_action_just_pressed("jump"):
		_buffer = JUMP_BUFFER

	velocity.y = minf(velocity.y + (GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN) * delta, MAX_FALL)

	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = -JUMP_SPEED
		_buffer = 0.0
		_coyote = 0.0
		jumped.emit()
	elif velocity.y < 0.0 and not frozen and Input.is_action_just_released("jump"):
		velocity.y *= JUMP_CUT

	var rate: float
	if dir != 0.0:
		rate = ACCEL_GROUND if on_floor else ACCEL_AIR
		if on_floor and velocity.x * dir < 0.0:
			rate = TURN_GROUND
		facing = 1 if dir > 0.0 else -1
	else:
		rate = FRICTION_GROUND if on_floor else DRAG_AIR
	velocity.x = move_toward(velocity.x, dir * RUN_SPEED, rate * delta)

	var fall_speed := velocity.y
	move_and_slide()
	if is_on_floor() and not _was_on_floor:
		landed.emit(fall_speed)
	_was_on_floor = is_on_floor()
