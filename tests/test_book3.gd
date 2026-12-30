extends SceneTree
## Book 3, tomorrow: played through with the real controls, from the dry seedling to the three pages.

var passed := 0
var failed := 0
var PM: Node
var W: Node
var w: CharacterBody2D
const B := &"wing1_book3"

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

var demo := OS.get_environment("DEMO") != ""

func talk_through() -> void:
	var box: Node = W.get_node("UI/DialogueBox")
	for i in 40:
		if not box.is_open():
			break
		if demo:
			await frames(90)
		box.advance()
		await frames(4)
	await frames(30)

func enter() -> void:
	if W:
		W.queue_free()
		await frames(3)
	W = load("res://worlds/books/tomorrow/tomorrow.tscn").instantiate()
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

## straight up from where he stands, ending when he lands again
func vjump() -> void:
	Input.action_press("jump")
	var up := false
	for i in 90:
		await physics_frame
		if not w.is_on_floor():
			up = true
		elif up:
			break
	Input.action_release("jump")
	await frames(4)

func use(x: float) -> void:
	await walk(x)
	await frames(4)
	await press("interact")
	await frames(16)
	if demo:
		await frames(40)

func o3(n: Node) -> float:
	return n.global_position.x

func ahead() -> bool:
	return W.ahead

## from the bank onto the barge, under the chain of a morning
func _to_barge(n: Node, m: int) -> void:
	var o: Vector2 = n.global_position
	var x: float = n._barge.global_position.x
	await walk(o.x + 535.0)
	if x > o.x + 700.0:
		await hop(o.x + 740.0)
	await hop(x)
	await walk(clampf(o.x + n.CHAINS[m].x, x - 50.0, x + 50.0))

func _to_bank(n: Node) -> void:
	var o: Vector2 = n.global_position
	if w.global_position.x > o.x + 700.0:
		await hop(o.x + 740.0)
	await hop(o.x + 520.0)

func _run() -> void:
	PM = root.get_node("ProgressManager")
	PM.save_path = "user://test_book3.json"
	if demo:
		root.get_node("Settings").change("language", "ar")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	PM.abilities.append("time_stop")
	await enter()
	await talk_through()
	check(not ahead(), "the book begins today")

	# 1. the gate of tomorrow: the seedling watered today is a tree tomorrow
	await use(640.0)
	check(W.get_node("Gate").watered, "the seedling is watered")
	await use(430.0)
	check(ahead(), "through the dawn arch into tomorrow")
	await walk(650.0)
	for k in 3:
		await vjump()
	check(w.global_position.y < 330.0, "up the tree's branches: %s" % [w.global_position])
	await walk(592.0)
	await vjump()
	check(PM.has(B, "items", "tomorrow_tree_page"), "a hidden page in the tree's top")
	await hop(660.0)
	await hop(760.0)
	await talk_through()
	check(W.solved(0), "on top of the cliff")

	# 2. the fork: lit to cross the bridge, dark to go through the open gate
	var f: Node = W.get_node("Fork")
	await walk(1180.0)
	await use(1250.0)
	check(not ahead(), "back to today to choose")
	await use(1340.0)
	check(f.lamp, "the lamp is lit")
	await use(1250.0)
	check(ahead() and f.full(), "tomorrow's city is full of life")
	await talk_through()
	check(PM.book(B).events.get("city", false), "he has seen the city empty and thriving")
	await walk(1900.0)
	check(w.global_position.x > 1850.0, "over the bridge built by tomorrow")
	await walk(2400.0)
	check(w.global_position.x < 2400.0 and not W.solved(1), "the living city's crowd holds the gate")
	await use(1900.0)
	await use(1790.0)
	check(f.full_canal, "the sluice opened from the far bank")
	await use(1900.0)
	await walk(1745.0)
	await hop(1560.0)
	await hop(1370.0)
	check(w.global_position.x < 1400.0 and w.global_position.y < 610.0, "back over the boat, the bridge drawn up %s" % w.global_position)
	await use(1250.0)
	await use(1340.0)
	check(not f.lamp, "the lamp put out")
	await use(1250.0)
	await walk(1375.0)
	await hop(1495.0)
	await hop(1625.0)
	await hop(1745.0)
	check(w.global_position.x > 1715.0 and w.global_position.y < 610.0, "over the empty city's floating timbers %s" % w.global_position)
	await walk(2560.0)
	check(W.solved(1), "through the empty city's open gate")

	# 3. the builder's yard: first what helps tomorrow and spoils the day after, then what serves both
	var y: Node = W.get_node("Yard")
	var good: Array = []
	for br in 3:
		for la in [false, true]:
			for sh in [false, true]:
				y.bricks = br; y.ladder = la; y.shutter = sh; y.second = true
				if br != 0 and y.built_boards() and y.door_dry():
					good.append([br, la, sh])
	check(good == [[2, true, true]], "one way of twelve serves both days: %s" % [good])
	y.bricks = 0; y.ladder = false; y.shutter = true; y.second = false
	await use(2800.0)
	await use(3000.0)
	await use(3290.0)
	await use(3380.0)
	check(y.built_wall() and y.built_boards(), "wall and boards by tomorrow: %s %s %s" % [y.bricks, y.ladder, y.shutter])
	await use(2800.0)
	await walk(3120.0)
	await hop(3185.0)
	await hop(3300.0)
	await hop(3460.0)
	check(w.global_position.y < 410.0, "up on the ledge %s" % w.global_position)
	await use(3480.0)
	check(y.second, "one day further")
	await walk(3700.0, 90)
	check(w.global_position.x < 3570.0 and not W.solved(2), "the plaster never dried behind the shut window")
	await walk(3420.0)
	await walk(3340.0)
	await walk(3260.0)
	await frames(40)
	await walk(3200.0)
	await walk(3100.0)
	await use(2800.0)
	check(not ahead() and not y.second, "back to today")
	await use(3380.0)
	await use(3000.0)
	check(y.shutter and y.bricks == 2 and y.built_boards(), "the window open, and the bricks hold the ladder's foot")
	await use(2800.0)
	await walk(3140.0)
	await hop(3210.0)
	await hop(3300.0)
	await hop(3460.0)
	await use(3480.0)
	await walk(3640.0)
	check(W.solved(2), "through the dry door the day after: %s" % [w.global_position])

	# 4. the corridor of danger: the post knocked upright, the valve shut, then through tomorrow
	var d: Node = W.get_node("Danger")
	await walk(3995.0)
	await press("interact")
	await frames(16)
	check(not ahead(), "today in the corridor")
	await strike_point(Vector2(4160.0, 550.0))
	check(d.propped, "the loose post knocked upright under the beam")
	await use(4380.0)
	check(d.valve_shut, "the valve shut")
	await use(3990.0)
	check(ahead() and not d.beam_down() and not d.flooded(), "tomorrow: the beam holds and the floor is dry")
	await walk(5040.0)
	check(W.solved(3), "out through the door the keeper opened")

	# 5. the square of carts: a market day, and the carts held still
	var q: Node = W.get_node("Square")
	await use(5200.0)
	await use(5100.0)
	check(q.market, "the market bell rung")
	await use(5200.0)
	check(ahead() and q.busy(), "tomorrow is a market day")
	var AM: Node = root.get_node("AbilityManager")
	for attempt in 4:
		if w.global_position.x > o3(q) + 950.0:
			break
		await until(func(): return AM.stop_left <= 0.0 and AM.stop_rest <= 0.0, 400)
		await walk(5250.0)
		await press("time_stop")
		var carts: Array = q._carts.duplicate()
		carts.sort_custom(func(m, n): return m.global_position.x < n.global_position.x)
		for b in carts:
			if w.global_position.x < b.global_position.x - 90.0:
				await walk(b.global_position.x - 90.0)
			await hop(b.global_position.x)
		await hop(w.global_position.x + 150.0)
	await walk(6210.0)
	check(W.solved(4), "over the held carts and out by the lowered gate: %s" % [w.global_position])

	# 6. the dawn clock: one and two drops, then up on the float into tomorrow
	var c: Node = W.get_node("Clock")
	await use(6350.0)
	check(not ahead(), "today at the clock")
	var ways := 0
	for i in 27:
		c.poured = [i % 3, i / 3 % 3, i / 9]
		if c.water() == 3 and c.small() == 2:
			ways += 1
	c.poured = [0, 0, 0]
	check(ways == 2, "two ways of 27 lift the float and clear the doorway: %d" % ways)
	await use(6500.0)
	await use(6580.0)
	check(c.water() == 3 and c.small() != 2, "one and two drops lift the float, and leave the bar down")
	await use(6500.0)
	await use(6500.0)
	await use(6580.0)
	await use(6660.0)
	check(c.water() == 3 and c.small() == 2, "four in the tower and two in the small basin: %d %d" % [c.water(), c.small()])
	await walk(6750.0)
	await hop(6830.0)
	await frames(10)
	await press("interact")
	await frames(20)
	check(ahead() and w.global_position.y < 270.0, "the float carries him up into tomorrow: %s" % [w.global_position])
	await walk(7020.0)
	check(W.solved(5), "through the doorway his shape stood in")

	# 7. three mornings: one decision that serves the still one, the wind and the rain
	var n: Node = W.get_node("Mornings")
	var only: Array = []
	for r in 3:
		for st in 3:
			for sa in 3:
				if range(3).all(func(m): return n.reaches(m, r, st, sa)):
					only.append([r, st, sa])
	check(only == [[1, 1, 1]], "one decision of 27 serves all three mornings: %s" % [only])
	var o: float = n.global_position.x
	await walk(o + 330.0)
	if ahead():
		await use(o + 110.0)
	# a wrong decision first: good for the still morning alone
	await use(o + 110.0)
	check(ahead() and n.morning == 0, "the first arch leads to the still morning")
	await _to_barge(n, 0)
	await press("interact")
	check(n.drawn == [true, false, false], "from the barge at the first ring the still morning's bolt is drawn %s" % w.global_position)
	await _to_bank(n)
	await use(o + 110.0)
	await use(o + 390.0)
	check(n.ring == 1 and n.drawn == [false, false, false], "the ring changed today, tomorrow is another and the bolt shoots back")
	await use(o + 460.0)
	await use(o + 530.0)
	check(n.stones == 1 and n.sail == 1, "a stone aboard and the sail at its first notch")
	for m in 3:
		await use(o + 110.0 + m * 100.0)
		check(ahead() and n.morning == m, "morning %d" % m)
		await _to_barge(n, m)
		await press("interact")
		check(n.drawn[m], "its bolt is drawn from the barge %s" % (w.global_position - n.global_position))
		if m < 2:
			await _to_bank(n)
			await use(o + 110.0 + m * 100.0)
	check(W.solved(6), "three bolts drawn in one tomorrow: the door opens")
	await hop(o + 940.0)
	await hop(o + 1130.0)
	if w.global_position.x < o + 1100.0:
		await _to_barge(n, 2)
		await hop(o + 940.0)
		await hop(o + 1130.0)
	await walk(o + 1400.0)
	check(w.global_position.x > o + 1360.0, "over the basin and through the door %s" % (w.global_position - n.global_position))

	# 8. the last room: three pages
	await walk(8840.0)
	await use(8960.0)
	await talk_through()
	await use(9180.0)
	await talk_through()
	await use(8850.0)
	await use(9290.0)
	check(W.get_node("Pages").gathered, "the loose leaves gathered today")
	await use(8850.0)
	await use(9400.0)
	await talk_through()
	check(W.solved(7) and PM.book(B).completed, "the three pages read: the book is complete")
	await walk(9500.0)
	check(W.get_node("LastExit").enabled, "the way out is there")

	# coming back: everything stays as it was left
	await enter()
	await frames(10)
	var all_ok := true
	for i in W.PLACES.size():
		all_ok = all_ok and W.solved(i)
	check(all_ok, "all eight places settled")
	check(W.get_node("Gate")._branches[0].disabled == false, "the tree stands today too, once climbed")
	check(W.get_node("Fork")._gate[0].disabled and not W.get_node("Fork")._bridge[0].disabled, "the bridge and the open gate stay")
	w.global_position = Vector2(5640, 598)
	await walk(5700.0)
	await press("jump", 24)
	await frames(20)
	check(PM.has(B, "items", "tomorrow_square_page"), "the page over the square is reached from its ground")
	print("GAMETIME %.1f s" % (Engine.get_physics_frames() / 60.0))
	print("RESULT passed=%d failed=%d" % [passed, failed])
	quit(1 if failed > 0 else 0)
