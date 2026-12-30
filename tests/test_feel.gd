extends SceneTree
## How he answers the hand: presses a moment too soon, thumbs that slide, corners, bounces, boards, the camera.
## godot --headless --path . --fixed-fps 60 -s tests/test_feel.gd

const S := Wanderer.State
var room: Node2D
var w: Wanderer
var fails := 0
var passes := 0
var made: Array[Node] = []
var thumbs: TouchControls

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

func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)

func reset(at := Vector2(300, 598)) -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "jump", "dash", "attack"]:
		Input.action_release(a)
	for n in made:
		n.queue_free()
	made.clear()
	w.global_position = at
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(40)

func board(rects: Array, one_way := false) -> void:
	var b := StaticBody2D.new()
	for r: Rect2 in rects:
		var c := CollisionShape2D.new()
		c.shape = RectangleShape2D.new()
		c.shape.size = r.size
		c.position = r.get_center()
		c.one_way_collision = one_way
		b.add_child(c)
	room.add_child(b)
	made.append(b)

func _run() -> void:
	room = load("res://scenes/tests/wanderer_test.tscn").instantiate()
	root.add_child(room)
	w = room.get_node("Wanderer")
	await _early()
	await _air()
	await _boards()
	await _view()
	await _thumbs()
	print("\n%d passed, %d failed" % [passes, fails])
	quit(1 if fails else 0)

func _early() -> void:
	var starts := {S.ATTACK: 0, S.DASH: 0}
	w.state_changed.connect(func(_from, to): if to in starts: starts[to] += 1)
	await reset()
	await tap("attack")
	await frames(12)
	await tap("attack")                  # the first slash has about 5 frames still to go
	await frames(20)
	check(starts[S.ATTACK] == 2, "a slash asked for just before the last one ends follows it (%d slashes)" % starts[S.ATTACK])
	await reset()
	starts[S.ATTACK] = 0
	await tap("attack")
	await frames(1)
	await tap("attack")
	await frames(40)
	check(starts[S.ATTACK] == 1, "one asked for right at the start is not kept that long")
	await reset(Vector2(200, 598))
	starts[S.DASH] = 0
	await tap("dash")
	await frames(19)
	await tap("dash")
	await frames(20)
	check(starts[S.DASH] == 2, "a dash asked for just before he is ready comes as soon as he is (%d)" % starts[S.DASH])
	await reset(Vector2(200, 598))
	await tap("dash")
	await tap("jump")
	Input.action_press("jump")
	var up := false
	for i in 14:
		await frames(1)
		up = up or w.velocity.y < -300.0
	check(up, "a jump asked for during a dash comes when the dash ends")
	await reset()
	starts[S.ATTACK] = 0
	await tap("attack")
	await frames(14)
	await tap("attack")
	w.frozen = true
	await frames(12)
	w.frozen = false
	await frames(12)
	check(starts[S.ATTACK] == 1, "nothing asked for before a talk comes out after it")

func _air() -> void:
	# a bounce is not a jump: letting go of the button must not cut it
	var peak := [0.0, 0.0]
	for k in 2:
		await reset()
		w.global_position.y = 200.0
		await frames(8)                  # past the grace he has after leaving a floor
		Input.action_press("jump")
		await frames(9)
		var from := w.global_position.y
		w.velocity.y = -Wanderer.POGO_SPEED
		w.pogo.emit()
		await frames(3)
		if k == 1:
			Input.action_release("jump")
		var top := w.global_position.y
		for i in 40:
			await frames(1)
			top = minf(top, w.global_position.y)
		peak[k] = from - top
	check(absf(peak[0] - peak[1]) < 2.0, "a bounce rises as high whether the jump is held or let go (%.0f, %.0f)" % peak)
	await reset()
	Input.action_press("jump")
	await frames(4)
	Input.action_release("jump")
	var low := 598.0
	for i in 40:
		await frames(1)
		low = minf(low, w.global_position.y)
	check(598.0 - low < 60.0, "and his own jump is still cut short by letting go (%.0f)" % (598.0 - low))
	# the corner of a ceiling: he slips round it if only a few pixels are in the way
	for inside in [6.0, 14.0]:
		await reset()
		board([Rect2(w.global_position.x + 9.0 - inside, 480, 200, 20)])
		await frames(2)
		Input.action_press("jump")
		var top := 598.0
		for i in 40:
			await frames(1)
			top = minf(top, w.global_position.y)
		if inside < 8.0:
			check(598.0 - top > 100.0, "the corner of a ceiling %d px over him does not stop his jump (%.0f)" % [inside, 598.0 - top])
		else:
			check(598.0 - top < 60.0, "a ceiling %d px over him does (%.0f)" % [inside, 598.0 - top])

func _boards() -> void:
	await reset(Vector2(700, 598))
	board([Rect2(650, 380, 100, 14), Rect2(650, 450, 100, 14), Rect2(650, 520, 100, 14)], true)
	await frames(2)
	w.global_position = Vector2(700, 378)
	w.velocity = Vector2.ZERO
	await frames(10)
	var stops := [w.global_position.y]
	for k in 3:
		Input.action_press("move_down")
		await tap("jump")
		Input.action_release("move_down")
		await frames(35)
		stops.append(w.global_position.y)
	check(absf(stops[1] - 450.0) < 1.0 and absf(stops[2] - 520.0) < 1.0 and absf(stops[3] - 600.0) < 3.0, "down through a stack of boards one at a time (%s)" % [stops])

func _view() -> void:
	await reset(Vector2(300, 598))
	var cam: Camera2D = w.get_node("Camera")
	var home := cam.position + Vector2(-w._ahead, 0)
	Input.action_press("move_right")
	await frames(60)
	check(cam.position.x > 40.0, "running, the view goes on ahead of him (%.0f)" % cam.position.x)
	var was := cam.position.x
	Input.action_release("move_right")
	await frames(30)
	check(absf(cam.position.x - was) < 1.0, "and stays there when he stops")
	w.frozen = true
	await frames(60)
	check(cam.position.distance_to(home) < 1.0, "in a talk it comes back to him")
	w.frozen = false

func touch(at: Vector2, down: bool, k := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = k
	e.position = at
	e.pressed = down
	thumbs._input(e)      # straight to the control: a run without a screen has nothing to map touches through
	await frames(2)

func drag(at: Vector2, k := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = k
	e.position = at
	thumbs._input(e)      # straight to the control: a run without a screen has nothing to map touches through
	await frames(2)

func _thumbs() -> void:
	await reset()
	thumbs = TouchControls.new()
	var layer := CanvasLayer.new()
	root.add_child(layer)
	layer.add_child(thumbs)
	await frames(2)
	var t := thumbs
	var from := Vector2(200, 500)
	await touch(from, true)
	await drag(from + Vector2(260, 0))
	check(Input.is_action_pressed("move_right"), "the thumb pushed far to the right: he goes right")
	await drag(from + Vector2(150, 0))
	check(Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"), "brought back 110 px he turns, without coming all the way back")
	await touch(from, false)
	check(not Input.is_action_pressed("move_left"), "let go, he stops")
	await touch(t.button_center("attack"), true)
	await drag(t.button_center("jump"))
	check(Input.is_action_pressed("jump") and not Input.is_action_pressed("attack"), "a thumb sliding from the slash to the jump jumps")
	await drag(t.button_center("jump") + Vector2(-20, -90))
	check(Input.is_action_pressed("jump"), "and slipping off its edge does not let go of it")
	await touch(Vector2.ZERO, false)
	check(not Input.is_action_pressed("jump"), "lifting it does")
	await touch(from, true)
	await drag(from + Vector2(100, 0))
	t.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not Input.is_action_pressed("move_right"), "a call comes in: he does not go on running")
	await reset()
	for down in [true, false]:            # both between two frames, as a slow phone tells of a quick tap
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.pressed = down
		e.position = t.button_center("jump")
		thumbs._input(e)
	await frames(4)
	check(not w.is_on_floor() and w.velocity.y < 0.0, "a tap shorter than a frame still jumps")
