extends SceneTree
## Book 1, the stopped clocks: played through with the real controls, from the way in to the shadow gate.

var passed := 0
var failed := 0
var PM: Node
var SM: Node
var W: Node
var w: CharacterBody2D

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS " if ok else "FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func press(action: String, hold := 2) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)
	await frames(2)

## walks until past x, or gives up; true if he got there
func walk(x: float, limit := 600) -> bool:
	var act := "move_right" if x > w.global_position.x else "move_left"
	var dir := signf(x - w.global_position.x)
	Input.action_press(act)
	for i in limit:
		await physics_frame
		if (x - w.global_position.x) * dir <= 0.0:
			break
	Input.action_release(act)
	await frames(12)
	return absf(x - w.global_position.x) < 40.0

func leap(act: String, hold := 34) -> void:
	Input.action_press(act)
	Input.action_press("jump")
	await frames(hold)
	Input.action_release("jump")
	Input.action_release(act)
	await frames(30)

## a full jump steered to land at x
func leap_to(x: float) -> void:
	var dir := signf(x - w.global_position.x)
	var act := "move_right" if dir > 0.0 else "move_left"
	Input.action_press(act)
	Input.action_press("jump")
	for i in 60:
		await physics_frame
		if (x - w.global_position.x) * dir <= 12.0:
			Input.action_release(act)
	Input.action_release(act)
	Input.action_release("jump")
	await frames(30)

func enter() -> void:
	if W:
		W.queue_free()
		await frames(3)
	W = load("res://worlds/books/stopped_clocks/stopped_clocks.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(20)

func _run() -> void:
	PM = root.get_node("ProgressManager")
	PM.save_path = "user://test_book1.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	check(root.get_node("BookManager").can_enter(&"wing1_book1"), "the first real book can be entered from the start")
	await enter()
	var bridge: Node = W.get_node("Bridge")
	var clock: Node = W.get_node("Clock")
	var gate: Node = W.get_node("Gate")

	# the gate: without the lever there is no way over, and the pit always lets him back
	await walk(1050)
	check(w.global_position.y > 700.0, "the broken bridge drops him in the pit")
	await leap("move_right")
	await walk(1195, 60)
	await leap("move_right", 40)
	check(w.global_position.x < 1200.0, "and the far side is out of reach")
	await walk(975)
	await leap("move_left")
	await leap("move_left")
	check(w.global_position.x < 900.0 and w.global_position.y < 602.0, "steps bring him back up %s" % w.global_position)
	await walk(640)
	await press("interact")
	await frames(120)
	check(PM.has(&"wing1_book1", "puzzles", "clock_gate") and W.awake[0] > 0.9, "the lever starts the first quarter")
	check(W.awake[1] == 0.0, "the second is still asleep")
	check(await walk(1500) and w.global_position.y < 602.0, "the whole bridge bears him across")

	# the court of the shadow
	await walk(2090)
	for i in 5:
		await press("interact")
	check(clock.hour == clock.HOUR, "the ground wheel sets the hours: %d" % clock.hour)
	await walk(2035)          # clear of the ledge overhead
	await leap_to(1935)
	check(absf(w.global_position.y - 510.0) < 3.0, "up the first ledge %s" % w.global_position)
	await walk(1890)
	await leap_to(1815)
	check(absf(w.global_position.y - 420.0) < 3.0, "the second %s" % w.global_position)
	await walk(1848)
	await leap_to(1930)
	check(absf(w.global_position.y - 330.0) < 3.0, "and the balcony %s" % w.global_position)
	await walk(1960)
	await press("interact")
	await frames(70)
	check(not clock.is_solved(), "a wrong time does nothing")
	for i in 5:                       # past the answer
		await press("interact")
	check(not clock.is_solved(), "passing over the right time is not enough")
	for i in 9:
		await press("interact")
	check(clock.minute % 12 == clock.MINUTE, "the balcony wheel sets the minutes: %d" % clock.minute)
	check(not gate.is_open(), "the gate waits for the hands to rest")
	await frames(130)
	check(clock.is_solved() and gate.get_child(0).disabled, "ten past four: the court wakes and the gate opens")
	check(await walk(3300) and w.global_position.x > 3100.0, "through the gate")
	check(not PM.book(&"wing1_book1").completed, "the book is not finished: three quarters are still to come")

	# coming back later
	PM.load_game()
	await enter()
	check(not W.get_node("Bridge").get_child(0).disabled and W.get_node("Gate").get_child(0).disabled, "both stay mended on a later visit")
	check(W.awake == [1.0, 1.0] and not W.get_node("HourWheel").enabled, "time still runs, and the wheels rest")

	# the hint
	PM.book(&"wing1_book1").puzzles = ["clock_gate"]
	await enter()
	clock = W.get_node("Clock")
	clock.waited = clock.HINT_AFTER - 0.1
	await frames(20)
	check(not clock.hinting(), "no hint while he is elsewhere")
	w.global_position = Vector2(2600, 598)
	await frames(20)
	check(clock.hinting(), "stuck in the court, the shadow's hands begin to shine")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
