extends SceneTree
## Wanderer movement + frame-by-frame animation checks, in scenes/tests/wanderer_test.tscn.
## godot --headless --path . -s tests/test_wanderer.gd

const GROUND := ["idle", "walk", "run", "land", "attack", "attack_run", "interact"]
const S := Wanderer.State

var room: Node2D
var w: Wanderer
var spr: AnimatedSprite2D
var fails := 0
var passes := 0
var seen: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
		print("PASS ", what)
	else:
		fails += 1
		printerr("FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await physics_frame
		if seen.is_empty() or seen[-1] != spr.animation:
			seen.append(spr.animation)

func release() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "jump", "dash", "attack", "interact"]:
		Input.action_release(a)

func reset(at := Vector2(200, 598)) -> void:
	release()
	w.global_position = at
	w.velocity = Vector2.ZERO
	await frames(40)
	seen.clear()

func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)

## the animation names seen, without the idle that was showing when the button went down
func after_idle() -> Array[String]:
	var out := seen.duplicate()
	while not out.is_empty() and out[0] == "idle":
		out.pop_front()
	return out

func _run() -> void:
	room = load("res://scenes/tests/wanderer_test.tscn").instantiate()
	root.add_child(room)
	w = room.get_node("Wanderer")
	spr = w.get_node("Sprite")
	await frames(40)
	_check_frames()
	await _check_movement()
	await _check_transitions()
	await _check_each_alone()
	print("\n%d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)

func _check_frames() -> void:
	var sf := spr.sprite_frames
	var ref_h := 0
	for anim in WandererPoses.ANIMS:
		var n: int = WandererPoses.ANIMS[anim][0]
		check(sf.has_animation(anim) and sf.get_frame_count(anim) == n, "%s has its %d frames" % [anim, n])
		check(sf.get_animation_speed(anim) == 60.0 and sf.get_animation_loop(anim) == WandererPoses.ANIMS[anim][1], "%s plays at 60 per second, loop=%s" % [anim, WandererPoses.ANIMS[anim][1]])
		var sizes_ok := true
		var sheet: Texture2D = null
		var whole: Image
		var changes := 0
		var feet_ok := true
		var heights := []
		var prev := PackedByteArray()
		var first := PackedByteArray()
		for i in n:
			var tex := sf.get_frame_texture(anim, i) as AtlasTexture
			if tex.atlas != sheet:            # kept packed for the phone's memory: opened once a sheet
				sheet = tex.atlas
				whole = sheet.get_image()
				if whole.is_compressed():
					whole.decompress()
			var img := whole.get_region(Rect2i(tex.region))
			sizes_ok = sizes_ok and tex.get_size() == Vector2(480, 360)
			var data := img.get_data()
			if i == 0:
				first = data
			elif data != prev:
				changes += 1
			prev = data
			var used := img.get_used_rect()
			heights.append(used.size.y)
			if anim in GROUND:
				var bottom := used.end.y + int(tex.margin.position.y)
				# (between two running steps both feet are just off the ground)
				if bottom < (258 if "run" in anim else 267) or bottom > 278:
					feet_ok = false
					print("   %s %d bottom %d" % [anim, i, bottom])
		check(sizes_ok, "%s: every frame is 480x360 with the same pivot" % anim)
		check(changes == n - 1, "%s: every frame is its own (%d changes in %d)" % [anim, changes, n])
		if anim in GROUND:
			check(feet_ok, "%s: feet stay on the ground line in every frame" % anim)
		if anim == "idle":
			ref_h = heights[0]
		if anim in ["idle", "walk", "run"]:
			var spread: float = (heights.max() - heights.min()) / float(ref_h)
			check(spread < 0.08, "%s: body height steady (varies %.1f%%)" % [anim, spread * 100.0])
	# planted foot moves back at exactly the body's speed, so it does not slide
	for anim in ["walk", "run"]:
		var speed: float = WandererPoses.WALK_SPEED if anim == "walk" else WandererPoses.RUN_SPEED
		var worst := 0.0
		var n: int = WandererPoses.ANIMS[anim][0]
		for i in n - 1:
			var a: Array = WandererPoses.make(anim, i).feet
			var b: Array = WandererPoses.make(anim, i + 1).feet
			for k in 2:
				if a[k].y == 0.0 and b[k].y == 0.0:
					worst = maxf(worst, absf((b[k].x - a[k].x) * WandererPoses.SCALE + speed / 60.0))
		check(worst < 0.05, "%s: planted foot slides %.3f px per frame" % [anim, worst])

func _check_movement() -> void:
	await reset()
	check(w.is_on_floor() and w.state == S.IDLE, "stands on the floor, idle")
	Input.action_press("move_right")
	await frames(10)
	check(absf(w.velocity.x - Wanderer.RUN_SPEED) < 1.0 and w.state == S.RUN, "runs at full speed straight away (%.0f after 10 frames)" % w.velocity.x)
	release()
	var stop := 0
	while absf(w.velocity.x) > 0.5 and stop < 30:
		await frames(1)
		stop += 1
	check(stop <= 8, "slows to a stop in %d frames" % stop)
	await frames(3)
	check(w.state == S.IDLE, "back to idle after stopping")
	Input.action_press("move_left")
	await frames(3)
	check(w.facing == -1, "turns to face left")
	release()

	await reset()
	var y0 := w.global_position.y
	Input.action_press("jump")
	var apex := y0
	var states := []
	for i in 70:
		await frames(1)
		apex = minf(apex, w.global_position.y)
		if states.is_empty() or states[-1] != w.state:
			states.append(w.state)
	release()
	if states[0] == S.IDLE:
		states.pop_front()
	check(y0 - apex > 95.0 and y0 - apex < 125.0, "jump rises %.0f px" % (y0 - apex))
	check(states.slice(0, 3) == [S.JUMP, S.FALL, S.LAND], "jump, then fall, then land (%s)" % [states])

	# wall
	await reset(Vector2(Wanderer.WALK_SPEED + 1300, 598))
	Input.action_press("move_right")
	await frames(90)
	release()
	check(w.is_on_wall() or absf(w.global_position.x - (scene_wall() - 9.0)) < 1.0, "stops against the wall (x %.1f)" % w.global_position.x)
	check(w.global_position.x <= scene_wall() - 8.9, "does not go into the wall")

	# dash
	await reset(Vector2(300, 598))
	var x0 := w.global_position.x
	await tap("dash")
	check(w.state == S.DASH, "dash starts")
	await frames(14)
	var dist := w.global_position.x - x0
	check(dist > 100.0 and dist < 150.0 and w.state != S.DASH, "dash covers %.0f px and ends" % dist)
	await tap("dash")
	await frames(2)
	check(w.state != S.DASH, "dash waits for its cooldown")
	# letting go in the air: he settles within a short drift, and pushing back turns him soon
	await reset(Vector2(300, 598))
	Input.action_press("move_right")
	await frames(30)
	Input.action_press("jump")
	await frames(10)
	Input.action_release("move_right")
	var xs := w.global_position.x
	var guard := 0
	while not w.is_on_floor() and guard < 90:
		await frames(1)
		guard += 1
	var drift := w.global_position.x - xs
	check(drift > 0.0 and drift < 18.0, "letting go in the air drifts only %.0f px" % drift)
	release()
	await frames(20)
	Input.action_press("move_right")
	await frames(30)
	Input.action_press("jump")
	await frames(8)
	Input.action_release("move_right")
	Input.action_press("move_left")
	guard = 0
	while w.velocity.x > 0.0 and guard < 60:
		await frames(1)
		guard += 1
	check(not w.is_on_floor() and guard <= 10, "pushing back in the air turns him in %d frames" % guard)
	release()
	await frames(60)
	# air dash keeps height
	await reset(Vector2(300, 598))
	Input.action_press("jump")
	await frames(14)
	release()
	var y_before := w.global_position.y
	await tap("dash")
	y_before = w.global_position.y
	await frames(6)
	check(w.state == S.DASH and absf(w.global_position.y - y_before) < 2.0, "air dash holds its height (%s, %.1f)" % [w.state, w.global_position.y - y_before])
	await frames(60)

	# attack
	await reset(Vector2(300, 598))
	await tap("attack")
	var hit_frames := 0
	var t := 0
	while w.state == S.ATTACK and t < 40:
		if w.hitbox.monitoring:
			hit_frames += 1
		await frames(1)
		t += 1
	check(t >= 18 and t <= 22, "attack lasts its 20 frames (%d)" % t)
	check(hit_frames >= 4 and hit_frames <= 8, "slash can hit only in the middle of the swing (%d frames)" % hit_frames)
	await frames(2)
	check(w.state == S.IDLE, "back to idle after the attack")

	# up attack, and the downward slash bouncing off an orb
	await reset(Vector2(300, 598))
	Input.action_press("move_up")
	await tap("attack")
	Input.action_release("move_up")
	await frames(2)
	check(w.state == S.ATTACK and w.attack_aim == Wanderer.Aim.UP and spr.animation == "attack_up", "holding up aims the slash upward")
	await frames(30)
	var orb := load("res://systems/world/pogo_target.gd").new() as Area2D
	room.add_child(orb)
	orb.global_position = Vector2(600, 545)
	await reset(Vector2(300, 598))
	w.global_position = Vector2(600, 500)
	w.velocity = Vector2.ZERO
	await frames(1)
	Input.action_press("move_down")
	await tap("attack")
	var bounced := false
	for i in 30:
		await frames(1)
		if w.velocity.y < -400.0 and w.attack_aim == Wanderer.Aim.DOWN:
			bounced = true
	Input.action_release("move_down")
	check(spr.animation == "attack_down" or bounced, "holding down in the air aims the slash under the feet")
	check(bounced, "the downward slash bounces off the orb")
	orb.queue_free()
	await frames(60)
	await reset(Vector2(300, 598))
	Input.action_press("move_down")
	await tap("attack")
	Input.action_release("move_down")
	check(w.attack_aim == Wanderer.Aim.SIDE, "on the ground, down + attack is a normal side slash")
	await frames(30)

	# turning while slashing: the slash follows the way the stick is held
	await reset(Vector2(400, 598))
	w._face(1.0)
	Input.action_press("move_left")
	await tap("attack")
	check(w.state == S.ATTACK and w.facing == -1, "facing right, holding left and slashing swings to the left")
	Input.action_release("move_left")
	await frames(30)
	await reset(Vector2(400, 598))
	w._face(1.0)
	await tap("attack")
	await frames(4)
	Input.action_press("move_left")
	await frames(1)
	check(w.facing == 1 and w.state == S.ATTACK, "while the slash can still hit, he keeps facing his target")
	var turned_at := -1
	for i in 20:
		if w.facing == -1:
			turned_at = i
			break
		await frames(1)
	check(turned_at >= 0, "once it has struck, holding the other way turns him at once (%d frames)" % turned_at)
	Input.action_release("move_left")
	await frames(30)
	# a run of slashes one way, then the other way held: the next ones go the new way
	await reset(Vector2(400, 598))
	w._face(1.0)
	var starts := []
	w.state_changed.connect(func(_f, to): if to == S.ATTACK: starts.append(w.facing))
	for k in 6:
		if k == 3:
			Input.action_press("move_left")
		await tap("attack")
		await frames(10)
	Input.action_release("move_left")
	await frames(40)
	check(starts.size() >= 3 and starts[0] == 1 and starts[-1] == -1, "a run of slashes turns with the stick: %s" % [starts])
	# turning does not make the slash shorter: each keeps its full time
	await reset(Vector2(400, 598))
	w._face(1.0)
	await tap("attack")
	Input.action_press("move_left")
	var len := 0
	while w.state == S.ATTACK and len < 40:
		await frames(1)
		len += 1
	Input.action_release("move_left")
	check(len >= 17 and len <= 21, "a slash turned round still lasts its 20 frames (%d)" % len)

	# interact
	await reset(Vector2(300, 598))
	w.start_interact()
	await frames(2)
	check(spr.animation == "interact", "interact plays")
	await frames(32)
	check(w.state == S.IDLE, "interact returns to idle")

func scene_wall() -> float:
	return 1500.0

func _check_transitions() -> void:
	await reset()
	Input.action_press("move_right")
	await frames(30)
	release()
	await frames(30)
	check(after_idle().slice(0, 1) == ["run"] and not "walk" in seen, "from standing straight into the run, no walk in between (%s)" % [seen])
	check(seen[-1] == "idle", "ends standing still")
	await reset()
	Input.action_press("move_right")
	await frames(4)
	var expect := clampf(absf(w.velocity.x) / 240.0, 0.35, 1.8)
	var got := spr.speed_scale
	release()
	check(absf(got - expect) < 0.2, "the run plays at the speed of the feet while speeding up")
	# slashing while running: no slowdown, and the legs keep running
	await reset()
	Input.action_press("move_right")
	await frames(20)
	await tap("attack")
	var slowest := 999.0
	var anims := {}
	for i in 18:
		await frames(1)
		slowest = minf(slowest, absf(w.velocity.x))
		anims[spr.animation] = true
	release()
	check(slowest > Wanderer.RUN_SPEED - 1.0, "no slowdown while slashing on the run (slowest %.0f)" % slowest)
	check((anims.has("attack_run") or anims.has("attack_run_b")), "the running slash keeps the legs running")
	await frames(30)

	await reset()
	Input.action_press("jump")
	await frames(80)
	release()
	await frames(20)
	check(after_idle() == ["jump", "fall", "land", "idle"], "jump, fall, land, idle (%s)" % [seen])

	await reset()
	await tap("dash")
	await frames(40)
	check(after_idle().slice(0, 1) == ["dash"] and seen[-1] == "idle", "dash, then slows back to idle (%s)" % [seen])

	await reset()
	await tap("attack")
	await frames(40)
	check(after_idle() in [["attack", "idle"], ["attack_b", "idle"]], "attack then idle (%s)" % [seen])

func _check_each_alone() -> void:
	for anim in WandererPoses.ANIMS:
		var s := AnimatedSprite2D.new()
		s.sprite_frames = spr.sprite_frames
		root.add_child(s)
		s.play(anim)
		var changed := 0
		var last := s.frame
		var finished := [false]   # lambdas capture locals by value, so use an array
		s.animation_finished.connect(func(): finished[0] = true)
		var until := Time.get_ticks_msec() + 3000
		while Time.get_ticks_msec() < until and not (finished[0] and changed > 0):
			await process_frame
			if s.frame != last:
				changed += 1
				last = s.frame
		var ok: bool = changed > 0 and (WandererPoses.ANIMS[anim][1] or finished[0])
		check(ok, "%s plays on its own%s (%d changes, done %s)" % [anim, "" if WandererPoses.ANIMS[anim][1] else " and finishes", changed, finished[0]])
		s.queue_free()
