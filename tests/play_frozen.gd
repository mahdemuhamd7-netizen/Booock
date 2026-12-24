extends SceneTree
## Plays the Frozen Clocks book from its first page to its last with the game's own controls, and checks
## every step on the way: the arrival lines, the three differences, the clock door, the bridge, the two
## hidden places, the tower's machines, the bells in order and the torn page. Then it leaves through the
## exit and comes back to check what was saved. Doubles as the video:
##   godot --headless -s tests/play_frozen.gd
##   xvfb-run ... godot --path . --write-movie out.avi --fixed-fps 60 -s tests/play_frozen.gd -- --movie

const BOOK := &"wing1_book1"
const SCENE := "res://worlds/books/frozen_clocks/frozen_clocks.tscn"
var passed := 0
var failed := 0
var movie := false
var world: Node
var w: CharacterBody2D

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		print("  ok   ", what)
	else:
		failed += 1
		print("  FAIL ", what, "  (wanderer at ", w.global_position if w else Vector2.ZERO, ")")

func _init() -> void:
	movie = "--movie" in OS.get_cmdline_user_args()
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func until(cond: Callable, limit := 900) -> bool:
	for i in limit:
		if cond.call():
			return true
		await physics_frame
	return false

func pm() -> Node:
	return root.get_node("ProgressManager")

func solved(key: String) -> bool:
	return pm().has(BOOK, "puzzles", key)

func press(action: String, n := 2) -> void:
	Input.action_press(action)
	await frames(n)
	Input.action_release(action)
	await frames(2)

func jump(hold := 14) -> void:
	await press("jump", hold)

## runs until the Wanderer's x is within a few pixels of x, hopping over anything in the way
func go(x: float, limit := 900) -> bool:
	var right := x > w.global_position.x
	var dir := "move_right" if right else "move_left"
	Input.action_press(dir)
	var ok := false
	for i in limit:
		if absf(w.global_position.x - x) < 10.0 or right != (x > w.global_position.x):
			ok = true
			break
		if w.is_on_floor() and w.is_on_wall():
			Input.action_press("jump")
			await frames(14)
			Input.action_release("jump")
		await physics_frame
	Input.action_release(dir)
	await until(func(): return absf(w.velocity.x) < 5.0 and w.is_on_floor(), 90)
	return ok

## a running jump towards x
func leap(x: float, hold := 16) -> void:
	var dir := "move_right" if x > w.global_position.x else "move_left"
	Input.action_press(dir)
	await frames(2)
	Input.action_press("jump")
	await frames(hold)
	Input.action_release("jump")
	await until(func(): return (dir == "move_right") == (w.global_position.x >= x), 90)
	Input.action_release(dir)
	await until(func(): return w.is_on_floor(), 120)
	await frames(4)

func on_floor_at(y: float) -> bool:
	return w.is_on_floor() and absf(w.global_position.y - y) < 6.0

func talk_through() -> void:
	var box := world.get_node("UI/DialogueBox")
	while box.is_open():
		await frames(110 if movie else 4)
		box.advance()
		await frames(2)
		if box.is_open() and box.line_done():
			continue
	await frames(30)

func person(id: String) -> Node:
	return world.get_node("Machines/Person_" + id)

## waits by a townsperson for the repetition that is not like the others, then notices it
func notice(id: String) -> void:
	var p := person(id)
	await go(p.global_position.x - 30.0)
	await until(func(): return not p.is_odd(), 400)
	await press("interact")
	check(not solved(id), id + ": looking during the ordinary repetition notices nothing")
	await until(func(): return p.is_odd(), 600)
	await frames(30)
	await press("interact")
	check(solved(id), id + ": the different repetition is noticed")
	await frames(40 if movie else 5)
	var box := world.get_node("UI/DialogueBox")
	if box.is_open():
		check(id == "moment_3", "the story's next line comes with the third difference")
		await talk_through()

func switch(id: String) -> Node:
	return world.get_node("Machines/Switch_" + id)

func _run() -> void:
	var save := pm()
	save.save_path = "user://play_frozen.json"
	save.reset()
	save.save_game()
	root.get_node("WorldManager").current_book = null
	change_scene_to_file(SCENE)
	await frames(10)
	world = current_scene
	w = world.get_node("Wanderer")
	check(world.is_complete() == false, "a new book starts unfinished")

	print("arriving")
	var box := world.get_node("UI/DialogueBox")
	await until(func(): return box.is_open(), 60)
	check(box.is_open(), "the story's arrival lines open on the first visit")
	check(w.frozen, "the Wanderer waits while the lines are read")
	await talk_through()
	check(not w.frozen, "and moves again after")
	check(w.global_position.distance_to(Vector2(280, 598)) < 20.0, "he stands at the book's entry")

	print("the square")
	await notice("moment_1")
	# up the crate, the awning and the tall roof to the page under the birds
	await go(1420.0)
	await leap(1490.0)
	check(on_floor_at(528.0), "on the crate")
	await leap(1600.0)
	check(on_floor_at(450.0), "on the baker's awning")
	await leap(1800.0)
	check(on_floor_at(372.0), "on the tall roof")
	await go(1915.0)
	check(save.has(BOOK, "items", "page_roof"), "the page on the roof is taken")
	await go(1990.0)
	await until(func(): return on_floor_at(600.0), 120)
	await notice("moment_2")

	print("the clock street")
	await go(2330.0)
	await frames(30)
	check(w.global_position.x < 2385.0, "the street door stops the way while its clock stands still")
	await go(2295.0)
	await press("interact")
	check(switch("street").running, "the street's machine starts")
	var door: Node = world.get_node("Machines/StreetDoor")
	await until(func(): return door.hand_at_top(), 400)
	await press("interact")
	check(not switch("street").running, "and stops while the hand stands at the top")
	await frames(60)
	check(door.lift > 0.9, "the door stays up while the clock is held there")
	await go(2500.0)
	check(solved("street_door"), "going through saves the door open")

	print("the clock room")
	await notice("moment_3")
	await go(2860.0)
	await jump()
	await until(func(): return w.is_on_floor(), 120)
	check(on_floor_at(525.0), "on the shelf")
	await leap(3000.0)
	check(on_floor_at(450.0), "on the gallery")
	await go(3270.0)
	check(save.has(BOOK, "areas", "cupboard"), "the hidden cupboard is found")
	check(save.has(BOOK, "items", "page_cupboard"), "and its page taken")
	await go(3200.0)
	Input.action_press("move_down")
	await frames(2)
	await jump()
	Input.action_release("move_down")
	await until(func(): return on_floor_at(600.0), 120)
	if not on_floor_at(600.0):
		await go(3320.0)
		await until(func(): return on_floor_at(600.0), 120)
	check(on_floor_at(600.0), "down from the gallery")
	if box.is_open():
		await talk_through()
	check(save.book(BOOK).events.get("noticed_all", false), "the three differences bring the story's next line")

	print("the bridge and the gears")
	await go(3360.0)
	await press("interact")
	check(switch("bridge").running, "the bridge's machine starts")
	# drop into the frozen canal and walk into the bank: the way into the gears
	await go(3460.0)
	Input.action_press("move_right")
	await until(func(): return w.global_position.y > 800.0, 200)
	Input.action_release("move_right")
	await until(func(): return w.is_on_floor(), 120)
	await frames(10)
	check(w.global_position.y > 800.0, "the canal's ice holds him")
	await go(4300.0)
	check(save.has(BOOK, "areas", "gears"), "the hollow in the gears is found")
	check(save.has(BOOK, "items", "page_gears"), "and its page taken")
	# back out and up the canal steps
	await go(3440.0)
	for k in 3:
		await jump()
		await until(func(): return w.is_on_floor(), 90)
		await frames(4)
	if w.global_position.y > 610.0:
		await leap(3380.0)
	check(on_floor_at(600.0), "up out of the canal")
	# ride the bridge's wave: wait for the first plate to come up level, then follow the rising plates
	var plates := [world.get_node("Machines/Plate0"), world.get_node("Machines/Plate1"), world.get_node("Machines/Plate2")]
	await go(3392.0)
	for k in 3:
		var p: Node = plates[k]
		await until(func(): return p.amount > 0.98, 400)
		await leap(p.global_position.x + 80.0, 12)
	await until(func(): return plates[2].amount > 0.98 or w.global_position.y > 700.0, 300)
	await leap(4060.0, 12)
	check(solved("bridge"), "the bridge is crossed")
	if not solved("bridge"):
		await _fallback_cross()
	await frames(100)
	check(plates[0].amount > 0.95 and plates[2].amount > 0.95, "and stands level for good")

	print("the tower")
	await go(4480.0)
	await press("interact")
	check(switch("tower").running, "the tower's machine starts")
	var lift1: Node = world.get_node("Machines/Lift1")
	await go(4900.0)
	await until(func(): return lift1.amount < 0.02, 500)
	await frames(10)
	await until(func(): return lift1.amount > 0.98, 500)
	await frames(10)
	check(w.global_position.y < 310.0, "the lift takes him to the first floor")
	await go(4800.0)
	await go(4760.0)
	await jump()
	await until(func(): return w.is_on_floor(), 90)
	check(on_floor_at(225.0), "on the ledge")
	var beams := [world.get_node("Machines/Beam0"), world.get_node("Machines/Beam1")]
	await go(4712.0)
	await until(func(): return beams[0].amount > 0.98 and beams[1].amount > 0.98, 600)
	await leap(4565.0, 16)
	check(on_floor_at(150.0), "on the first beam")
	await until(func(): return beams[1].amount > 0.98, 300)
	await leap(4470.0, 16)
	check(on_floor_at(75.0), "on the second beam")
	await go(4508.0)
	await leap(4640.0, 16)
	check(on_floor_at(0.0), "on the second floor")
	var lift2: Node = world.get_node("Machines/Lift2")
	await go(4900.0)
	await until(func(): return lift2.amount < 0.02 and on_floor_at(0.0), 600)
	await until(func(): return lift2.amount > 0.98, 500)
	await frames(10)
	await go(4800.0)
	check(on_floor_at(-320.0), "the second lift brings him to the bells")

	print("the bells")
	var bells: Array = world.bells
	check(bells.all(func(b): return b.lit), "every bell answers to a moment he has noticed")
	# out of order first: the round falls silent
	await go(bells[0].global_position.x)
	await press("interact")
	check(not bells[0].sounding and not solved("bells"), "ringing the latest moment first does nothing")
	for id in ["moment_1", "moment_2", "moment_3"]:
		var b: Node = bells.filter(func(x): return x.moment == id)[0]
		await go(b.global_position.x)
		await press("interact")
		await frames(40 if movie else 6)
	check(solved("bells"), "rung earliest to latest, the bells open the way up")
	var stair := world.get_node("Machines/Stair1")
	await until(func(): return stair.amount > 0.98, 300)
	check(stair.amount > 0.98, "the stair slides out of the wall")
	await go(4480.0)
	await jump()
	await until(func(): return w.is_on_floor(), 90)
	await leap(4600.0)
	await leap(4700.0)
	check(on_floor_at(-560.0), "up in the clock's chamber")

	print("the torn page")
	await go(4880.0)
	await press("interact")
	await until(func(): return box.is_open(), 30)
	check(box.is_open(), "the torn page's lines are the story's own")
	await talk_through()
	check(world.is_complete(), "reading it finishes the book")
	check(world.machines.has_node("TopExit"), "a way out opens in the chamber")
	await frames(60 if movie else 2)

	print("saved")
	var st: Dictionary = save.book(BOOK)
	check(st.items.size() == 3, "three secret pages saved")
	for z in ["square", "clock_room", "bridge", "gears", "tower", "chamber"]:
		check(z in st.areas, "place found: " + z)
	# reload the world as a later visit would
	change_scene_to_file(SCENE)
	await frames(20)
	world = current_scene
	w = world.get_node("Wanderer")
	check(not world.get_node("UI/DialogueBox").is_open(), "the arrival lines are not repeated")
	check(world.get_node("Machines/StreetDoor").lift > 0.99, "the street door is still open")
	await frames(30)
	check(world.get_node("Machines/Plate1").amount > 0.95, "the bridge still stands level")
	check(world.get_node("Machines/Stair0").amount > 0.95, "the stair is still out")
	check(world.machines.has_node("TopExit"), "and the chamber's way out is still there")
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

## if the wave was missed, stop the bridge with all three plates up as near as it gets and walk over
func _fallback_cross() -> void:
	await go(3360.0)
	await press("interact")
	await go(4060.0)
