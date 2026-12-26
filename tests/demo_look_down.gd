extends SceneTree
## Records looking down (same play as tests/test_look.gd), in Arabic.
## Looking down: the stick held down while he stands still bends his gaze and the camera goes down with
## it, and the hollows under the floor show. In each book one hollow can be dropped into and climbed out of.

var passed := 0
var failed := 0
var PM: Node
var W: Node
var w: CharacterBody2D
const B := &"wing1_book2"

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

func enter(scene := "res://worlds/books/yesterday/yesterday.tscn") -> void:
	if W:
		W.queue_free()
		await frames(3)
	W = load(scene).instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(20)


func solved(k: String) -> bool:
	return PM.has(B, "puzzles", k)

func touch_at(x: float) -> void:
	await walk(x)
	await frames(4)
	await press("interact")
	await frames(20)

func until(cond: Callable, limit := 900) -> bool:
	for i in limit:
		if cond.call():
			return true
		await physics_frame
	return false


func _run() -> void:
	PM = root.get_node("ProgressManager")
	PM.save_path = "user://demo_look_down.json"
	root.get_node("Settings").change("language", "ar")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	for k in ["door", "dust"]:
		PM.mark(&"wing1_book2", "puzzles", k)
	PM.set_event(&"wing1_book2", "arrived", true)
	await enter()
	w.global_position = Vector2(2560, 598)
	w.reset_physics_interpolation()
	await frames(30)
	var cam: Camera2D = w.get_node("Camera")
	var hollow: Node = W.get_node("Cellar")
	check(not w.looking_down and w.look_px == 0.0 and hollow.seen < 0.05, "standing, the cellar under the house is hidden")
	Input.action_press("move_down")
	await frames(8)
	check(not w.looking_down, "a touch of the stick down does not look down yet")
	await frames(150)
	check(w.looking_down and w.get_node("Sprite").animation == "look_down", "held down, he looks down (%s)" % w.get_node("Sprite").animation)
	check(w.look_px > 150.0 and cam.position.y > 100.0, "and the camera goes down with his gaze: %.0f" % cam.position.y)
	check(hollow.seen > 0.6, "the earth over the cellar thins away: %.2f" % hollow.seen)
	Input.action_release("move_down")
	await frames(40)
	check(not w.looking_down and w.look_px < 10.0 and cam.position.y < -50.0, "let go, he looks up again and the camera comes back")
	Input.action_press("move_down")
	Input.action_press("move_right")
	await frames(40)
	check(not w.looking_down, "walking with the stick low is only walking")
	Input.action_release("move_right")
	Input.action_release("move_down")
	await walk(2410)
	await frames(10)
	Input.action_press("move_down")
	await frames(2)
	await press("jump")
	Input.action_release("move_down")
	await frames(60)
	check(w.global_position.y > 690.0, "down and jump on the odd board drops him in %s" % w.global_position)
	await walk(2640)
	await frames(10)
	check(PM.has(&"wing1_book2", "items", "yesterday_cellar_page"), "the cellar keeps a page")
	await walk(2470)
	await leap_to(2410)
	check(absf(w.global_position.y - 700.0) < 4.0, "up on the step under the board %s" % w.global_position)
	await leap("jump", 34)
	await frames(30)
	check(absf(w.global_position.y - 600.0) < 4.0, "and up through the board into the house %s" % w.global_position)

	# book 1: the cistern under the tower square
	root.get_node("WorldManager").current_book = null
	await enter("res://worlds/books/stopped_clocks/stopped_clocks.tscn")
	w.global_position = Vector2(9100, 598)
	w.reset_physics_interpolation()
	await frames(30)
	var cis: Node = W.get_node("Cistern")
	check(cis.seen < 0.05, "the cistern is hidden from the street")
	Input.action_press("move_down")
	await frames(160)
	check(cis.seen > 0.6, "looking down shows it: %.2f" % cis.seen)
	Input.action_release("move_down")
	await frames(10)
	await walk(8990)
	Input.action_press("move_down")
	await frames(2)
	await press("jump")
	Input.action_release("move_down")
	await frames(60)
	check(w.global_position.y > 690.0, "down into the cistern %s" % w.global_position)
	await walk(9240)
	await frames(10)
	check(PM.has(&"wing1_book1", "items", "clocks_cistern_page"), "and the page held under the still water's drop")
	print("RESULT passed=%d failed=%d" % [passed, failed])
	quit(1 if failed > 0 else 0)
