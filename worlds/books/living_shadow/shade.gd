class_name Shade
extends CharacterBody2D
## The Wanderer's living shadow. It keeps what he did at every tick (which way he pushed, when he leapt) and
## does it itself `delay` seconds later with the same body and the same speeds. It repeats his steps, not his
## place, so anything that stops one of them and not the other sets them apart.

var world: LivingShadow
var lamp: ShadowLamp               ## the lamp it lives by
var alive := false
var _late := 0                    # how many ticks behind him it is
var _did: Array = []              # [way, leapt, let go, dashed] for each tick he has lived since it rose
var _leapt := false
var _coyote := 0.0
var _sprite := AnimatedSprite2D.new()
var size := 1.0                   ## 2 a giant, 0.5 small, by the lamp it lives by
var _box := RectangleShape2D.new()
var _shape := CollisionShape2D.new()
var _t := 0.0

const LEAP := {0.5: 430.0, 1.0: Wanderer.JUMP_SPEED, 2.0: 804.0}

func _ready() -> void:
	collision_layer = 0
	collision_mask = LivingShadow.BOTH | LivingShadow.SHADES
	floor_snap_length = 6.0
	_shape.shape = _box
	add_child(_shape)
	_fit(1.0)
	_sprite.sprite_frames = load("res://characters/wanderer/wanderer_frames.tres")
	_sprite.scale = Vector2(0.5, 0.5)
	_sprite.offset = Vector2(0, -60)
	_sprite.self_modulate = Color(0.1, 0.06, 0.2, 0.94)
	edge(_sprite, LivingShadow.SHADE)
	add_child(_sprite)
	z_index = 1
	visible = false
	add_collision_exception_with(world.wanderer)
	world.wanderer.jumped.connect(func(): _leapt = true)

## the line of light round a shadow that lives
static func edge(s: AnimatedSprite2D, col: Color) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/rim_light.gdshader")
	m.set_shader_parameter("rim", col)
	m.set_shader_parameter("reach", 5.0)
	m.set_shader_parameter("strength", 1.0)
	s.material = m

func rise(delay: float) -> void:
	alive = true
	visible = true
	_late = int(delay * Engine.physics_ticks_per_second)
	_did.clear()
	velocity = Vector2.ZERO
	global_position = world.wanderer.global_position
	_fit(lamp.size_at(global_position))
	reset_physics_interpolation()
	Sound.play(&"ink", global_position, 0.05, -4.0)
	_puff()

func fade() -> void:
	if not alive:
		return
	alive = false
	visible = false
	lamp = null
	Sound.play(&"ink", global_position, 0.1, -6.0)
	_puff()

func _puff() -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(global_position + Vector2(0, -30), 14, LivingShadow.SHADE, 24.0)

func _physics_process(delta: float) -> void:
	if not alive:
		_leapt = false
		return
	var w := world.wanderer
	var way := 0.0 if w.frozen or w.state == Wanderer.State.INTERACT else Input.get_axis("move_left", "move_right")
	var dashing := w.state == Wanderer.State.DASH
	_did.append([float(w.facing) if dashing else way, _leapt, Input.is_action_just_released("jump"), dashing])
	_leapt = false
	var now: Array = [0.0, false, false, false]
	if _did.size() > _late:
		now = _did.pop_front()
	_coyote = Wanderer.COYOTE_TIME if is_on_floor() else _coyote - delta
	_grow()
	velocity.y = minf(velocity.y + (Wanderer.GRAVITY_UP if velocity.y < 0.0 else Wanderer.GRAVITY_DOWN) * delta, Wanderer.MAX_FALL)
	if now[1] and _coyote > 0.0:
		velocity.y = -LEAP[size]
		_coyote = 0.0
	elif now[2] and velocity.y < 0.0:
		velocity.y *= Wanderer.JUMP_CUT
	var dir: float = now[0]
	if now[3]:
		velocity = Vector2(dir * Wanderer.DASH_SPEED, 0.0)
	else:
		var rate := Wanderer.FRICTION_GROUND if is_on_floor() else Wanderer.DRAG_AIR
		if dir != 0.0:
			rate = Wanderer.ACCEL_GROUND if is_on_floor() else Wanderer.ACCEL_AIR
			if velocity.x * dir < 0.0:
				rate = Wanderer.TURN_GROUND if is_on_floor() else Wanderer.DRAG_AIR
		velocity.x = move_toward(velocity.x, dir * Wanderer.RUN_SPEED, rate * delta)
	move_and_slide()
	if dir != 0.0:
		_sprite.flip_h = dir < 0.0
	_pose(dir)
	if global_position.y > 960.0 or lamp == null or not lamp.reaches(global_position):
		fade()

func _fit(s: float) -> void:
	size = s
	_box.size = Vector2(18, 44) * s
	_shape.position = Vector2(0, -22 * s)

## takes the size the light gives it here; under something too low for that, it waits until it is clear
func _grow() -> void:
	var want := lamp.size_at(global_position)
	if want == size:
		return
	if want > size:
		var q := PhysicsShapeQueryParameters2D.new()
		var room := RectangleShape2D.new()
		room.size = Vector2(18 * want, 44 * want - 6.0)
		q.shape = room
		q.transform = Transform2D(0.0, global_position + Vector2(0, -22 * want - 3.0))
		q.collision_mask = collision_mask
		q.exclude = [get_rid(), world.wanderer.get_rid()]
		for hit in get_world_2d().direct_space_state.intersect_shape(q):
			var owner_shape: CollisionShape2D = hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
			if not owner_shape.one_way_collision:
				return
	_fit(want)
	_puff()

func _pose(dir: float) -> void:
	var want := "idle"
	if not is_on_floor():
		want = "jump" if velocity.y < 0.0 else "fall"
	elif dir != 0.0:
		want = "run"
	if _sprite.animation != want or not _sprite.is_playing():
		_sprite.play(want)

func _process(delta: float) -> void:
	_t += delta
	if alive:
		_sprite.scale = _sprite.scale.lerp(Vector2.ONE * 0.5 * size, minf(1.0, delta * 12.0))
		_sprite.modulate.a = 0.9 + 0.1 * sin(_t * 3.0)
		queue_redraw()

## a breath of violet behind it, so it reads against the night
func _draw() -> void:
	SoftGlow.paint(self, Vector2(0, -26 * size), 58.0 * size + 4.0 * sin(_t * 2.0), Color(LivingShadow.SHADE, 0.34))
