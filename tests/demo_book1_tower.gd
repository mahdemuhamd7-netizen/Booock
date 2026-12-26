extends SceneTree
## Records book 1's new pieces for review: the hourglass turning, the fountain's held drops, and inside
## the tower the pendulum, the clockwork, the moonlight mirrors and the broken dial, then the torn page.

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
func leap_to(x: float, settle := 30) -> void:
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
	await frames(settle)

## one jump toward x, ending when he lands again
func hop(x: float) -> void:
	var dir := signf(x - w.global_position.x)
	var act := "move_right" if dir > 0.0 else "move_left"
	Input.action_press(act)
	Input.action_press("jump")
	var up := false
	for i in 90:
		await physics_frame
		if (x - w.global_position.x) * dir <= 6.0:
			Input.action_release(act)
		if not w.is_on_floor():
			up = true
		elif up:
			break
	Input.action_release(act)
	Input.action_release("jump")
	await frames(2)

## walks up to a point on the wall and slashes it: standing, or at the top of a jump, upward if it is high
func strike_point(p: Vector2) -> void:
	if w.global_position.x > p.x - 40.0:
		await walk(p.x - 70.0)
	await walk(p.x - 26.0)
	await frames(6)
	if p.y > 520.0:
		await press("attack")
	else:
		var up := p.y < 440.0
		Input.action_press("jump")
		for i in 40:
			await physics_frame
			if not w.is_on_floor() and ((not up and w.global_position.y < p.y + 40.0) or (up and w.velocity.y > -260.0)):
				break
		if up:
			Input.action_press("move_up")
		await press("attack")
		Input.action_release("move_up")
		Input.action_release("jump")
	for i in 60:
		await physics_frame
		if w.is_on_floor():
			break
	await frames(8)

func his_turn(bells: Node) -> void:
	for i in 900:
		if bells.turn == bells.Turn.HIS:
			return
		await physics_frame

func strike(bells: Node, k: int) -> void:
	await walk(bells.global_position.x + bells.BELLS[k] - 27.0)
	if w.facing < 0:                      # turn toward the bell
		await press("move_right", 2)
		await frames(6)
	await press("attack")
	await frames(30)

func release_all() -> void:
	for a in ["move_left", "move_right", "move_down", "jump", "attack"]:
		Input.action_release(a)
	await frames(2)

func talk_through() -> void:
	var box: Node = W.get_node("UI/DialogueBox")
	for i in 40:
		if not box.is_open():
			break
		box.advance()
		await frames(4)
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
	var lang := OS.get_environment("SHOT_LANG") if OS.get_environment("SHOT_LANG") != "" else "ar"
	root.get_node("Settings").change("language", lang)
	PM = root.get_node("ProgressManager")
	PM.save_path = "user://demo_book1_tower.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	for k in ["clock_gate", "clock_shadow", "moment_1", "moment_2", "moment_3", "clock_moments", "bridge", "street_door", "wall_beams"]:
		PM.mark(&"wing1_book1", "puzzles", k)
	PM.set_event(&"wing1_book1", "arrived", true)
	PM.abilities.append("time_stop")
	W = load("res://worlds/books/stopped_clocks/stopped_clocks.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	var AM: Node = root.get_node("AbilityManager")
	# the hourglass over the sand chambers turns over when a wheel is turned
	w.global_position = Vector2(4870, 598)
	w.reset_physics_interpolation()
	await frames(40)
	await press("interact")
	await frames(300)
	w.global_position = Vector2(8600, 598)
	w.reset_physics_interpolation()
	await frames(40)
	# the tower's square: the fountain's water is only water while time runs; held, its drops can be
	# stood on, and held at the right moment of a spurt they make a stair up the terrace
	var fountain: Node = W.get_node("Fountain")
	check(not await walk(9560, 300), "the terrace stands in the way")
	await walk(9150)
	await frames(30)
	for i in 400:
		if absf(fountain.age() - 0.72) < 0.02:
			break
		await frames(1)
	await press("time_stop")
	check(not AM.time_runs() and fountain.solid(), "held, the drops are glass")
	for k in 4:
		await hop(9160.0 + 70.0 * k)
		check(absf(w.global_position.y - (520.0 - 80.0 * k)) < 12.0, "onto drop %d %s" % [k, w.global_position])
	await hop(9450)
	await frames(10)
	check(PM.has(&"wing1_book1", "puzzles", "fountain_drops"), "up on the terrace %s" % w.global_position)
	await frames(260)
	check(AM.time_runs() and fountain.solid(), "time runs again, and the water keeps its stair")
	await walk(9600)
	await frames(40)
	check(w.global_position.x > 9560.0 and w.global_position.y > 590.0, "down the terrace's far side %s" % w.global_position)


	for k in ["clock_bells", "clock_lock"]:
		PM.mark(&"wing1_book1", "puzzles", k)
	w.global_position = Vector2(11200, 598)
	w.reset_physics_interpolation()
	await frames(40)
	# inside the tower: the pendulum hall. Its bob swings too fast to land a slash on; held beside the
	# ledge it is a step up to the gallery
	var pend: Node = W.get_node("Pendulum")
	await walk(11700)
	check(not await walk(12000, 200), "the gallery's wall stands in the way")
	await walk(11700)
	await hop(11770)
	check(absf(w.global_position.y - 510.0) < 3.0, "on the ledge %s" % w.global_position)
	for i in 400:
		if absf(pend.angle - pend.REST) < 0.02:
			break
		await frames(1)
	await press("time_stop")
	var bob: Vector2 = pend.global_position + pend.bob_at(pend.angle)
	Input.action_press("jump")
	var slashed := false
	var held := 0
	for i in 120:
		await physics_frame
		if not slashed and w.velocity.y > 0.0 and w.global_position.y > bob.y - 60.0:
			Input.action_press("move_down")
			Input.action_press("attack")
			slashed = true
		elif slashed:
			held += 1
			if held == 4:
				Input.action_release("attack")
				Input.action_release("move_down")
			if held > 4 and w.velocity.y < 0.0:
				Input.action_press("move_right")
		if w.is_on_floor() and slashed and i > 20:
			break
	await release_all()
	await frames(10)
	check(PM.has(&"wing1_book1", "puzzles", "pendulum"), "a slash on the held bob and up onto the gallery %s" % w.global_position)
	await frames(240)
	await walk(12040)
	await frames(40)
	check(w.global_position.x > 12000.0 and w.global_position.y > 590.0, "down into the clockwork %s" % w.global_position)

	# the clockwork: all five in, three that touch lock fast; the door's gear must turn the motor's way
	var gears: Node = W.get_node("Gears")
	check(gears.locked(), "with every gear in, the train is locked fast")
	check(not await walk(12800, 300), "the clockwork door holds")
	await strike_point(gears.global_position + gears.AT[2])     # the middle one, which closes the triangle
	check(not gears.engaged[2], "the middle gear pulled out")
	await frames(30)
	check(PM.has(&"wing1_book1", "puzzles", "gear_chain") and not gears.locked() and gears.door_right(), "the long way round: the door's gear turns the motor's way")
	check(await walk(12800), "and the door winds up")

	# the moonlight room: seven mirrors between the slit in the roof and the glass eye
	var mirrors: Node = W.get_node("Mirrors")
	check(not mirrors.trace()[1], "the light falls nowhere at first")
	check(not await walk(13600, 300), "the eye's door holds")
	for i in mirrors.CELLS.size():
		if mirrors.state[i] != mirrors.ANSWER[i]:
			await strike_point(mirrors.global_position + mirrors.at(i))
			check(mirrors.state[i] == mirrors.ANSWER[i], "mirror %d turned %s" % [i, w.global_position])
	await frames(20)
	check(mirrors.trace()[1] and PM.has(&"wing1_book1", "puzzles", "moon_mirrors"), "the light reaches the eye")
	check(await walk(13620), "and the stair to the dial opens")

	# the dial: eight squares of the face out of place and one missing; each slash slides one into the gap
	var dial: Node = W.get_node("Dial")
	check(not await walk(14400, 300), "the dial's door holds")
	for p in [7, 4, 3, 0, 1, 2, 5, 8, 7, 4, 1, 2, 5, 8]:
		var before: Array = dial.board.duplicate()
		await strike_point(dial.global_position + dial.place(p))
		check(dial.board != before, "the square at %d slides %s" % [p, w.global_position])
	await frames(20)
	check(dial.is_whole() and PM.has(&"wing1_book1", "puzzles", "clock_face"), "the face is whole again")
	await walk(14440)
	await frames(60)
	await walk(14530)
	await frames(200)
	root.get_node("Settings").change("language", "en")
	quit()
