extends SceneTree
## (constants of scripts that use autoloads are read at run time: in -s mode autoload names are not known while this file compiles)
## Headless checks: godot --headless --path . -s tests/run_tests.gd
## Exits 1 if any check fails.

var main: Node
var HALL_X0: float
var FLOOR_Y: float
var w: Wanderer
var fails := 0
var passes := 0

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

func release_all() -> void:
	for a in ["move_left", "move_right", "jump", "interact"]:
		Input.action_release(a)

func reset(at: Vector2) -> void:
	release_all()
	w.global_position = at + Vector2(HALL_X0, 0)
	w.velocity = Vector2.ZERO
	await frames(30)

func _run() -> void:
	var room_script: GDScript = load("res://worlds/library_heart/room.gd")
	HALL_X0 = room_script.HALL_X0
	FLOOR_Y = room_script.FLOOR_Y
	# the Main Scene starts the game and the Scene Manager puts the library heart in it
	var entry: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(entry)
	await process_frame
	# tests never read or write the player's real save
	root.get_node("ProgressManager").save_path = "user://test_save_run.json"
	root.get_node("ProgressManager").reset()
	main = root.get_node("SceneManager").current_world()
	check(main != null and main.scene_file_path == root.get_node("GameManager").FIRST_WORLD, "Main Scene opens the library heart through the Scene Manager")
	for a in ["move_left", "move_right", "move_up", "move_down", "jump", "interact", "dash", "attack"]:
		check(InputMap.has_action(a) and not InputMap.action_get_events(a).is_empty(), "Input Map has '%s'" % a)
	w = main.get_node("Wanderer")
	await frames(40)
	check(w.is_on_floor(), "Wanderer stands on the floor at start")
	check(absf(w.global_position.y - FLOOR_Y) < 2.0, "feet on the floor line")

	# walking
	await reset(Vector2(200, 600))
	Input.action_press("move_right")
	await frames(10)
	check(absf(w.velocity.x - Wanderer.RUN_SPEED) < 1.0, "runs at full speed within 10 frames")
	release_all()
	await frames(8)
	check(absf(w.velocity.x) < 1.0, "stops within 8 frames after letting go")

	# full jump height
	await reset(Vector2(900, 600))
	var y0 := w.global_position.y
	Input.action_press("jump")
	var apex := y0
	for i in 60:
		await physics_frame
		apex = minf(apex, w.global_position.y)
	release_all()
	var full := y0 - apex
	check(full > 95.0 and full < 125.0, "full jump rises %.0f px (95-125, enough for one shelf)" % full)

	# short hop when the button is tapped
	await reset(Vector2(900, 600))
	y0 = w.global_position.y
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	apex = y0
	for i in 50:
		await physics_frame
		apex = minf(apex, w.global_position.y)
	var short := y0 - apex
	check(short < full * 0.6, "tapping jump gives a short hop (%.0f px)" % short)

	# jump buffer: press just before landing
	await reset(Vector2(900, 540))
	for i in 60:
		await physics_frame
		if w.global_position.y > FLOOR_Y - 14.0 and w.velocity.y > 0.0:
			break
	Input.action_press("jump")
	await frames(10)
	check(w.velocity.y < 0.0, "a jump pressed just before landing still happens")
	release_all()

	# coyote time: step off a shelf edge and jump a moment later
	await reset(Vector2(740, 420))
	Input.action_press("move_right")
	for i in 60:
		await physics_frame
		if not w.is_on_floor():
			break
	await frames(3)
	Input.action_press("jump")
	await frames(2)
	check(w.velocity.y < 0.0, "a jump just after stepping off an edge still happens")
	release_all()

	# shelves can be climbed from the floor
	await reset(Vector2(250, 600))
	Input.action_press("move_right")
	Input.action_press("jump")
	await frames(35)
	release_all()
	await frames(30)
	check(w.is_on_floor() and w.global_position.y < 530.0, "jumps onto the first shelf from the floor")

	# talking
	var keeper: Keeper = main.get_node("Keeper")
	var box: Node = main.get_node("UI/DialogueBox")
	var touch: TouchControls = main.get_node("UI/TouchControls")
	await reset(Vector2(300, 600))            # nothing to use here: the page of how to play hangs at 420
	Input.action_press("interact")
	await frames(2)
	release_all()
	check(not box.is_open(), "nothing happens when pressing talk far from the Keeper")
	await reset(Vector2(keeper.global_position.x - HALL_X0 - 70, 600))
	check(keeper.player_near and touch.buttons().has("talk"), "talk button appears near the Keeper")
	Input.action_press("interact")
	await frames(2)
	release_all()
	check(box.is_open() and w.frozen and not touch.visible, "talking opens the box and holds the Wanderer still")
	Input.action_press("move_right")
	await frames(20)
	check(absf(w.velocity.x) < 1.0, "Wanderer does not walk during the talk")
	release_all()
	var taps := 0
	while box.is_open() and taps < 60:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		Input.parse_input_event(ev)
		ev = ev.duplicate()
		ev.pressed = false
		Input.parse_input_event(ev)
		taps += 1
		await frames(3)
	check(not box.is_open(), "the talk can be read to the end (%d taps)" % taps)
	check(taps == DialogueLines.CHAPTER_1.size() * 2, "each line takes one tap to finish and one to move on")
	await frames(25)
	check(not w.frozen and touch.visible, "control comes back after the talk")

	# the movement circle: a thumb on the left half moves the Wanderer
	await reset(Vector2(400, 600))
	var t := InputEventScreenTouch.new()
	t.index = 5
	t.position = touch.stick_home()
	t.pressed = true
	# events go straight to the control: headless runs have no real screen to map taps through
	touch._input(t)
	var d := InputEventScreenDrag.new()
	d.index = 5
	d.position = touch.stick_home() + Vector2(70, 0)
	touch._input(d)
	await frames(15)
	check(w.velocity.x > 200.0, "pushing the circle right runs right")
	d = d.duplicate()
	d.position = touch.stick_home() + Vector2(0, -70)
	touch._input(d)
	await frames(2)
	check(Input.is_action_pressed("move_up") and not Input.is_action_pressed("move_right"), "pushing it up aims up")
	t = t.duplicate()
	t.pressed = false
	touch._input(t)
	await frames(10)
	check(not Input.is_action_pressed("move_up") and not Input.is_action_pressed("move_right"), "letting go stops")

	var font := ThemeDB.fallback_font
	for line in DialogueLines.CHAPTER_1:
		for ch in line["text"]:
			if ch != " " and not font.has_char(ch.unicode_at(0)):
				check(false, "font has the letter '%s'" % ch)
	check(font.has_char("ح".unicode_at(0)), "the game font has Arabic letters")

	# the street's air keeps its place in the world as the view walks past it
	check(is_equal_approx(Fx.around(1500.0, 1000.0, 900.0), 1500.0) and is_equal_approx(Fx.around(1500.0, 1300.0, 900.0), 1500.0), "air stays put in the world while the camera moves")
	check(absf(Fx.around(50.0, 5000.0, 900.0) - 5000.0) <= 900.0, "air far behind comes round again ahead, inside the view's stretch")
	print("\n%d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)
