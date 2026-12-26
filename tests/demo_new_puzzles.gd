extends SceneTree
## Records the four new puzzles and the new life in both books, in Arabic:
## xvfb-run ... godot --path . --write-movie out.avi --fixed-fps 30 -s tests/demo_new_puzzles.gd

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

## jumps toward x and, falling toward the canal's water there, slashes down into it; ends when he lands
func splash(x: float) -> void:
	var dir := signf(x - w.global_position.x)
	var act := "move_right" if dir > 0.0 else "move_left"
	Input.action_press(act)
	Input.action_press("jump")
	var slashed := false
	for i in 120:
		await physics_frame
		if (x - w.global_position.x) * dir <= 6.0:
			Input.action_release(act)
		if i > 20:
			Input.action_release("jump")
		if not slashed and w.velocity.y > 0.0 and w.global_position.y > 690.0:
			slashed = true
			Input.action_press("move_down")
			Input.action_press("attack")
			await frames(4)
			Input.action_release("attack")
			Input.action_release("move_down")
		if slashed and w.is_on_floor():
			break
	Input.action_release(act)
	Input.action_release("jump")
	await frames(10)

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

func touch_at(x: float) -> void:
	await walk(x)
	await frames(4)
	await press("interact")
	await frames(20)

func open_book(path: String, at: Vector2) -> void:
	if W:
		W.queue_free()
		await frames(3)
	W = load(path).instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(5)
	w.global_position = at
	w.reset_physics_interpolation()
	var cam: Camera2D = w.get_node("Camera")
	cam.reset_smoothing()
	await frames(40)

func _run() -> void:
	root.get_node("Settings").change("language", "ar")
	PM = root.get_node("ProgressManager")
	PM.save_path = "user://demo_new.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	for b in [&"wing1_book1", &"wing1_book2"]:
		PM.set_event(b, "arrived", true)
	# book 1: the still canal, and the house that knocks back
	await open_book("res://worlds/books/stopped_clocks/stopped_clocks.tscn", Vector2(7150, 590))
	await walk(7215)
	await frames(20)
	await leap_to(7300.0)
	await frames(30)
	await walk(7215)
	await splash(7360.0)
	await splash(7520.0)
	await splash(7680.0)
	await leap_to(7830.0)
	await frames(30)
	var door: Node = W.get_node("StreetDoor")
	await walk(door.global_position.x + door.knocker().x - 26.0)
	await frames(10)
	await press("attack")
	await frames(24)
	await press("attack")
	for i in 400:
		if door._marks.size() == 3 and door._answer < 0.0 and i > 60:
			break
		await frames(1)
	await frames(30)
	for gap in [0.45, 1.0, 0.45]:
		await press("attack")
		await frames(int(gap * 60.0) - 4)
	await press("attack")
	await frames(150)
	await walk(7990)
	await frames(40)
	# book 2: the life of yesterday's street, the floor of cracks, the sunset shadows
	for k in ["door", "dust", "letter", "sounds", "traces"]:
		PM.mark(&"wing1_book2", "puzzles", k)
	for e in ["door", "leak", "letter", "order"]:
		PM.set_event(&"wing1_book2", e, true)
	await open_book("res://worlds/books/yesterday/yesterday.tscn", Vector2(300, 590))
	await walk(820)
	await frames(30)
	await open_book("res://worlds/books/yesterday/yesterday.tscn", Vector2(3420, 590))
	await walk(3900)
	await frames(20)
	await open_book("res://worlds/books/yesterday/yesterday.tscn", Vector2(5650, 590))
	var r: Node = W.get_node("Cracks")
	var tx := func(i: int) -> float: return r.global_position.x + r.START + (i + 0.5) * r.TILE
	await walk(r.global_position.x + 180.0)
	await leap_to(tx.call(1))
	await frames(40)
	await walk(r.global_position.x + 150.0)
	await walk(tx.call(0))
	for i in [2, 4, 5, 7, 9]:
		await leap_to(tx.call(i))
	await walk(r.global_position.x + 900.0)
	await frames(90)
	await open_book("res://worlds/books/yesterday/yesterday.tscn", Vector2(7200, 590))
	await touch_at(7480)
	await frames(60)
	await touch_at(7640)
	await frames(30)
	await touch_at(7300)
	await frames(120)
	await walk(7800)
	await frames(60)
	quit()
