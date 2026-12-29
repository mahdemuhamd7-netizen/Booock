class_name Wanderer
extends CharacterBody2D
## The Wanderer (الرحّال): movement only. Animation lives in wanderer_animator.gd and just reads `state`.

enum State { IDLE, WALK, RUN, JUMP, FALL, LAND, DASH, ATTACK, INTERACT }

const WALK_SPEED := WandererPoses.WALK_SPEED     # 120, the speed the walk frames are drawn for
const RUN_SPEED := WandererPoses.RUN_SPEED       # 240
const ACCEL_GROUND := 2200.0
const TURN_GROUND := 3600.0      # reversing on the ground snaps round quickly
const FRICTION_GROUND := 2600.0
const ACCEL_AIR := 1300.0
const DRAG_AIR := 1900.0       # letting go in the air stops him within ~15 px, so small ledges can be landed on
const GRAVITY_UP := 1700.0
const GRAVITY_DOWN := 2500.0
const JUMP_SPEED := 600.0        # apex ~106 px
const JUMP_CUT := 0.45
const MAX_FALL := 900.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12
const ACT_BUFFER := 0.15         # a slash or a dash asked for a moment too soon waits this long for its turn
const CORNER := 8.0              # a ceiling's edge no further over him than this lets his jump by
const AHEAD_PX := 80.0           # how far before him the view runs
const DASH_SPEED := 620.0
const POGO_SPEED := 560.0        # bounce when the downward slash hits something
const DASH_COOLDOWN := 0.45
const LAND_MIN_IMPACT := 250.0
## state lengths match the frame counts so each animation plays exactly once
const DASH_TIME := 11.0 / WandererPoses.FPS
const ATTACK_TIME := 20.0 / WandererPoses.FPS
const ATTACK_HIT := Vector2(0.2, 0.5) * ATTACK_TIME   # when the slash can hit
const ATTACK_DOWN_TIME := 16.0 / WandererPoses.FPS
const LAND_TIME := 12.0 / WandererPoses.FPS
const INTERACT_TIME := 30.0 / WandererPoses.FPS

enum Aim { SIDE, UP, DOWN }

signal jumped

var leap := 1.0        ## a law of book 16 may give him a higher one
signal pogo
signal landed(impact: float)
signal turned
signal state_changed(from: State, to: State)

var frozen := false:
	set(v):
		frozen = v
		if v:
			_buffer = 0.0
			_slash_in = 0.0
			_dash_in = 0.0
var facing := 1
## the dash is an earned ability; worlds set this from the Ability Manager (scenes without one keep it)
var dash_unlocked := true
var state := State.IDLE
var attack_aim := Aim.SIDE
var pogo_at := Vector2.ZERO   # where the last downward slash met what it bounced off

var _coyote := 0.0
var _buffer := 0.0
var _slash_in := 0.0          # a slash and a dash asked for, and how long they still wait
var _dash_in := 0.0
var _leapt := false           # rising by his own jump, so letting go of it cuts it short
var _was_on_floor := false
var _timer := 0.0
var _dash_cool := 0.0
var _air_dash := true
var _pogo_done := false

func _enter_tree() -> void:
	add_to_group("wanderer")

## the way he falls: 1 down, -1 up, in the turned sea. His feet are his origin, so they change ends with him.
var fall := 1
const TALL := 44.0

func turn_over(on: bool) -> void:
	if on == (fall < 0):
		return
	fall = -1 if on else 1
	global_position.y += TALL * fall
	up_direction = Vector2(0, -fall)
	velocity.y = maxf(velocity.y * fall, 0.0) * fall      # the water takes what speed he brings against it
	for part: String in ["Shape", "Rig", "Slash", "Hitbox", "Sprite"]:
		var n := get_node_or_null(part) as Node2D
		if n == $Shape:
			n.position.y = -absf(n.position.y) * fall
		elif n == $Sprite:
			n._base_scale.y = absf(n._base_scale.y) * fall
		elif n:
			n.scale.y = fall
	reset_physics_interpolation()

## all the movement is reckoned as if he fell down; only the step itself is taken the way he does fall
func _go() -> void:
	velocity.y *= fall
	move_and_slide()
	velocity.y *= fall

## Holding the stick down while standing still, he looks down and the camera goes down with his gaze, so
## what lies under the floor (a cave, a hollow, a way below) can be seen before it is reached.
const LOOK_DOWN_AFTER := 0.3     # a short hold, so passing through down on the stick does nothing
const LOOK_DOWN_PX := 240.0
var looking_down := false
var _down_for := 0.0
var look_px := 0.0            ## how far below his eyes the camera is looking now
var _cam_at := Vector2(NAN, 0)
var _ahead := 0.0

func _look_below(delta: float, dir: float, on_floor: bool) -> void:
	var want := not frozen and on_floor and dir == 0.0 and Input.is_action_pressed("move_down") \
		and state == State.IDLE and not Input.is_action_pressed("jump")
	_down_for = _down_for + delta if want else 0.0
	looking_down = _down_for >= LOOK_DOWN_AFTER
	look_px = move_toward(look_px, LOOK_DOWN_PX if looking_down else 0.0, delta * (380.0 if looking_down else 1100.0))
	# the camera rides lower on its arm; its own offset stays free for the places that set it
	var cam := get_node_or_null("Camera") as Camera2D
	if cam:
		if is_nan(_cam_at.x):
			_cam_at = cam.position
		# it runs on before him to show what he is coming to, stays there when he stops, and comes back for a talk
		if frozen:
			_ahead = move_toward(_ahead, 0.0, delta * 160.0)
		elif dir != 0.0:
			_ahead = move_toward(_ahead, signf(dir) * AHEAD_PX, delta * 160.0)
		cam.position = _cam_at + Vector2(_ahead, look_px)

@onready var hitbox: Area2D = $Hitbox
@onready var hit_shape: CollisionShape2D = $Hitbox/Shape

func start_interact() -> void:
	velocity.x = 0.0
	_set_state(State.INTERACT)
	_timer = INTERACT_TIME

func attack_hitting() -> bool:
	if state != State.ATTACK:
		return false
	var total := ATTACK_DOWN_TIME if attack_aim == Aim.DOWN else ATTACK_TIME
	var e := total - _timer
	return e >= total * 0.2 and e <= total * (0.55 if attack_aim == Aim.DOWN else 0.5)

## past the part of the slash that can hit: only the follow-through is left
func attack_recovering() -> bool:
	if state != State.ATTACK:
		return false
	var total := ATTACK_DOWN_TIME if attack_aim == Aim.DOWN else ATTACK_TIME
	return total - _timer > total * (0.55 if attack_aim == Aim.DOWN else 0.5)

func _physics_process(delta: float) -> void:
	velocity.y *= fall
	var dir := 0.0 if frozen else Input.get_axis("move_left", "move_right")
	var on_floor := is_on_floor()
	_look_below(delta, dir, on_floor)
	_timer -= delta
	_dash_cool -= delta
	# once a slash has struck, holding the other way turns him at once; the slash still takes its
	# full time, so slashes keep their weight and the next one goes the way he now faces
	if state == State.ATTACK and dir != 0.0 and signf(dir) != facing and attack_recovering():
		_face(signf(dir))
	if on_floor:
		_air_dash = true

	_coyote = COYOTE_TIME if on_floor else _coyote - delta
	if state != State.DASH:       # what is asked for during a dash waits for its end
		_buffer -= delta
		_slash_in -= delta
	_dash_in -= delta
	if not frozen and Input.is_action_just_pressed("jump"):
		if on_floor and Input.is_action_pressed("move_down") and _drop_through():
			_coyote = 0.0
		else:
			_buffer = JUMP_BUFFER
	if not frozen:
		if Input.is_action_just_pressed("attack"):
			_slash_in = ACT_BUFFER
		if Input.is_action_just_pressed("dash"):
			_dash_in = ACT_BUFFER

	# actions that take over movement for a moment
	if not frozen and state != State.DASH and state != State.INTERACT:
		if dash_unlocked and _dash_in > 0.0 and _dash_cool <= 0.0 and (on_floor or _air_dash):
			if dir != 0.0:
				_face(signf(dir))
			_air_dash = on_floor
			_dash_in = 0.0
			_leapt = false
			_dash_cool = DASH_COOLDOWN
			_timer = DASH_TIME
			_set_state(State.DASH)
		elif _slash_in > 0.0 and state != State.ATTACK:
			# a slash goes the way the stick is held, not the way he happened to face
			if dir != 0.0:
				_face(signf(dir))
			if Input.is_action_pressed("move_up"):
				attack_aim = Aim.UP
			elif Input.is_action_pressed("move_down") and not on_floor:
				attack_aim = Aim.DOWN
			else:
				attack_aim = Aim.SIDE
			_pogo_done = false
			_slash_in = 0.0
			_timer = ATTACK_TIME if attack_aim != Aim.DOWN else ATTACK_DOWN_TIME
			_set_state(State.ATTACK)

	if state == State.DASH:
		velocity = Vector2(facing * DASH_SPEED, 0.0)
		_go()
		if _timer <= 0.0:
			velocity.x = facing * RUN_SPEED
			_set_state(_resolve(dir))
		_was_on_floor = is_on_floor()
		velocity.y *= fall
		return

	velocity.y = minf(velocity.y + (GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN) * delta, MAX_FALL)
	var can_jump := state != State.INTERACT and not frozen
	if can_jump and _buffer > 0.0 and _coyote > 0.0:
		velocity.y = -JUMP_SPEED * leap
		_buffer = 0.0
		_coyote = 0.0
		_leapt = true
		jumped.emit()
	elif velocity.y >= 0.0:
		_leapt = false
	elif _leapt and not frozen and Input.is_action_just_released("jump"):
		velocity.y *= JUMP_CUT
		_leapt = false

	# always the running speed, on the ground and in the air (the player asked for running, not walking)
	var top := RUN_SPEED
	if state == State.INTERACT:
		dir = 0.0
	var rate: float
	if dir != 0.0:
		rate = ACCEL_GROUND if on_floor else ACCEL_AIR
		if velocity.x * dir < 0.0:
			rate = TURN_GROUND if on_floor else DRAG_AIR   # pushing back never brakes softer than letting go
		if state != State.ATTACK:
			_face(signf(dir))
	else:
		rate = FRICTION_GROUND if on_floor else DRAG_AIR
	velocity.x = move_toward(velocity.x, dir * top, rate * delta)

	var fall_speed := velocity.y
	if velocity.y < 0.0:
		_round_corner(delta)
	_go()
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
	_place_hitbox()
	if attack_aim == Aim.DOWN and hitbox.monitoring and not _pogo_done:
		for a in hitbox.get_overlapping_areas() + hitbox.get_overlapping_bodies():
			if a.is_in_group("pogo"):
				_pogo_done = true
				velocity.y = -POGO_SPEED
				_leapt = false
				_air_dash = true
				_dash_cool = 0.0
				pogo_at = a.global_position if a is PogoTarget else global_position
				pogo.emit()
				if a.has_method("struck"):
					a.struck()
				break
	velocity.y *= fall

## True when the floor under him is one of the thin ones: shelves, ledges, galleries.
func on_thin_floor() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var shape := c.get_collider_shape() as CollisionShape2D
		if c.get_normal().y * fall < -0.7 and shape:
			return shape.one_way_collision
	return false

## Rising under the very edge of a ceiling, he slips to the open side of it instead of losing his jump.
func _round_corner(delta: float) -> void:
	var up := Vector2(0, velocity.y * fall * delta)
	if not test_move(global_transform, up):
		return
	for k in range(2, int(CORNER) + 1, 2):
		for side: float in [-1.0, 1.0]:
			var by := Vector2(k * side, 0)
			if not test_move(global_transform, by) and not test_move(global_transform.translated(by), up):
				global_position += by
				return

## Down and jump on a one-way floor drops through it. True if there was one to drop through.
func _drop_through() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var shape := c.get_collider_shape() as CollisionShape2D
		if c.get_normal().y * fall < -0.7 and shape and shape.one_way_collision:
			var body := c.get_collider() as PhysicsBody2D
			add_collision_exception_with(body)
			position.y += 2.0 * fall
			# only until he is under this board: the next one down may belong to the same body
			get_tree().create_timer(0.15, true, true).timeout.connect(func(): if is_instance_valid(body): remove_collision_exception_with(body))
			return true
	return false

## where the slash can hit: in front, over the head, or under the feet
const HIT_AREAS := [[Vector2(26, -32), Vector2(36, 44)], [Vector2(4, -72), Vector2(44, 36)], [Vector2(2, 10), Vector2(48, 36)]]
func _place_hitbox() -> void:
	var a: Array = HIT_AREAS[attack_aim]
	hit_shape.position = Vector2(a[0].x * facing, a[0].y)
	(hit_shape.shape as RectangleShape2D).size = a[1]

func _resolve(dir: float) -> State:
	if not is_on_floor():
		return State.JUMP if velocity.y < 0.0 else State.FALL
	var speed := absf(velocity.x)
	if dir == 0.0 and speed < 5.0:
		return State.IDLE
	# the player wanted running, not walking: any movement on the ground is the run
	return State.RUN

func _face(f: float) -> void:
	if int(f) != facing:
		facing = int(f)
		turned.emit()

func _set_state(s: State) -> void:
	if s != state:
		var old := state
		state = s
		state_changed.emit(old, s)
