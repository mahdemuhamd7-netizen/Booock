extends SceneTree
## Book 1, the stopped clocks: played through with the real controls, from the way in to the torn page.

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

## up a hand of the great clock (1 the long, 2 the short), or down to the floor
func stand_on(dial: Node, which: int) -> void:
	for n in 4:
		if (dial.under() + 1 == which if which > 0 else w.global_position.y > 590.0) and w.is_on_floor():
			return
		if which == 0:
			Input.action_press("move_down")
			await press("jump")
			Input.action_release("move_down")
			await frames(40)
		else:
			var x: float = dial.global_position.x + dial.tip(which - 1).x
			if w.global_position.y > 590.0:
				await walk(x)
			await hop(x)

func until(cond: Callable, limit := 900) -> bool:
	for i in limit:
		if cond.call():
			return true
		await physics_frame
	return false

## whether some climb reaches the ledge in the wheel's one turn, free to jump as often as he likes each beat
func wheel_climb(g: Node, m: int) -> bool:
	var on: Array = []
	for t in g.HOLES:
		var h: Array = range(4).map(func(i): return g.PINNED[i] if m >> ((g.COMBS[i] + t) % 8) & 1 else g.REST[i])
		for i in 4:
			if h[i] <= 1 and not i in on:
				on.append(i)
		var k := 0
		while k < on.size():
			for j in 4:
				var d: int = absi(j - on[k])
				if not j in on and ((d == 1 and h[j] <= h[on[k]] + 1) or (d == 2 and h[j] <= h[on[k]] - 3)):
					on.append(j)
			k += 1
		if 3 in on and h[3] >= g.LEDGE_UP - 1:
			return true
	return false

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

	# the sand rooms
	var sand: Node = W.get_node("SandA")
	await walk(3490, 200)
	check(w.global_position.x < 3495.0, "the first chamber stands full of sand %s" % w.global_position)
	await walk(3260)
	await press("interact")
	await frames(240)
	check(sand.top(0) == 600.0 and sand.top(1) == 260.0, "the wheel runs the sand to the other side")
	await walk(3590)
	await press("interact")
	await frames(240)
	check(absf(w.global_position.y - 260.0) < 3.0, "the rising sand carries him up %s" % w.global_position)
	await walk(3400)
	check(PM.has(&"wing1_book1", "items", "clocks_page") and PM.has(&"wing1_book1", "areas", "sand_secret"), "a page is hidden behind the wall up there")
	await walk(3900)
	await leap_to(4050)
	await walk(4700)
	check(w.global_position.x > 4660.0 and w.global_position.y > 590.0, "over the wall, down and out %s" % w.global_position)
	# a filling chamber never catches someone in its doorway
	await walk(4870)
	await press("interact")
	await walk(4781, 60)
	await frames(260)
	check(absf(w.global_position.y - 260.0) < 3.0, "up the second pair, even from its doorway %s" % w.global_position)
	await walk(5090)
	await leap_to(5200)
	await walk(5370)
	await frames(40)
	check(w.global_position.y > 590.0, "down into the fourth chamber %s" % w.global_position)
	await press("interact")
	await frames(240)
	await walk(5900)
	check(absf(w.global_position.y - 260.0) < 3.0, "and up to the terrace %s" % w.global_position)
	await press("interact")
	await frames(90)
	check(PM.has(&"wing1_book1", "puzzles", "clock_sand") and W.awake[2] > 0.5, "its lever wakes the third quarter")

	var sand_b: Node = W.get_node("SandB")
	await frames(150)
	check(sand_b.top(1) > 590.0, "the fourth chamber's sand ran home by itself behind him")
	# the way back is never shut: down from the terrace and out by the wheels
	await walk(5450)
	await walk(5370)
	await press("interact")
	await frames(240)
	await frames(200)
	check(absf(w.global_position.y - 260.0) < 3.0, "with the clock right, the sand he turns up stays %s" % w.global_position)
	await walk(5250)
	await leap_to(5200)
	await walk(4690)
	check(w.global_position.x < 4720.0 and w.global_position.y > 590.0, "back out of the second pair %s" % w.global_position)
	w.global_position = Vector2(5900, 258)

	# the square of the moment: the story's opening, then three townsfolk to notice on their odd beat
	await walk(6300, 900)
	check(w.global_position.x > 6120.0 and w.global_position.y > 590.0, "through the sand gate and down %s" % w.global_position)
	await frames(10)
	check(W._talking and W.get_node("UI/DialogueBox").is_open(), "the story's opening is told among the townsfolk")
	await talk_through()
	check(not w.frozen, "and he can move again")
	check(not await walk(7200, 400), "the way on is shut until he has noticed them")
	var first: Node = W.get_node("Moment1")
	await walk(first.global_position.x - 30.0)
	while first.is_odd():
		await frames(1)
	await press("interact")
	check(not PM.has(&"wing1_book1", "puzzles", "moment_1"), "looked at on an ordinary beat, nothing is different")
	for n in ["Moment1", "Moment2", "Moment3"]:
		var p: Node = W.get_node(n)
		await walk(p.global_position.x - 30.0)
		for i in 400:
			if p.is_odd():
				break
			await frames(1)
		await press("interact")
		await frames(5)
	check(W.noticed_count() == 3, "noticed on their odd beat, all three show their moment")
	check(PM.has(&"wing1_book1", "puzzles", "clock_moments") and W.get_node("UI/DialogueBox").is_open(), "and the story goes on")
	await talk_through()
	await frames(60)
	check(W.get_node("MomentGate").get_child(0).disabled, "the way to the tower opens")

	# the canal: its water stopped with the city. A downward slash into it throws up a splash that stays
	# frozen, a crown to stand on; the canal holds three at once, a fourth thaws the oldest
	var canal: Node = W.get_node("Canal")
	await walk(7215)
	await leap_to(7300.0)
	check(w.global_position.x < 7230.0 and w.global_position.y < 602.0, "into the still water: he is set back on the near bank %s" % w.global_position)
	await walk(7215)
	await splash(7360.0)
	check(canal.crowns.size() == 1, "a slash into the still water leaves a frozen crown %s" % w.global_position)
	check(absf(w.global_position.y - 672.0) < 4.0, "and he lands on it %s" % w.global_position)
	await splash(7520.0)
	await splash(7680.0)
	check(canal.crowns.size() == 3 and absf(w.global_position.y - 672.0) < 4.0, "three crowns across the canal %s %s" % [canal.crowns, w.global_position])
	await leap_to(7830.0)
	check(await walk(7815) and w.global_position.y < 602.0, "and he steps up onto the far bank %s" % w.global_position)
	check(PM.has(&"wing1_book1", "puzzles", "bridge"), "the canal's way is set for good")
	# off the crowns into the water, once the way is set: he is put back on the bank, the crowns stay
	await walk(7700)
	await walk(7560)
	await frames(60)
	check(w.global_position.y < 680.0 and canal.crowns.size() == 3, "a fall into the canal never leaves him stuck below %s" % w.global_position)
	await leap_to(7830.0)
	if w.global_position.x < 7790.0:
		await walk(7215)
		await leap_to(7360.0)
		await leap_to(7520.0)
		await leap_to(7680.0)
		await leap_to(7830.0)
	await walk(7815)
	check(w.global_position.x > 7790.0 and w.global_position.y < 602.0, "and the crowns still carry him over %s" % w.global_position)

	# the house that knocks back: knock, and it answers short, long, short; knock it back the same
	var door: Node = W.get_node("StreetDoor")
	var kp: Vector2 = door.global_position + door.knocker()
	await walk(kp.x - 26.0)
	await frames(6)
	await press("attack")
	await frames(24)
	await press("attack")
	for i in 200:
		if door._answer >= 0.0:
			break
		await frames(1)
	check(door._answer >= 0.0, "two knocks are not its knock: the house knocks its own way back")
	for i in 300:
		if door._answer < 0.0:
			break
		await frames(1)
	check(door._marks == [false, true, false], "and its knock shows on the lintel: short, long, short")
	for gap in [0.45, 1.0, 0.45]:
		await press("attack")
		await frames(int(gap * 60.0) - 4)
	await press("attack")
	await frames(150)
	check(door.is_saved() and door.lift > 0.9, "knocked back the same, the door is opened from inside")
	await walk(7990)
	check(PM.has(&"wing1_book1", "items", "clocks_door_page") and PM.has(&"wing1_book1", "puzzles", "street_door"), "inside lies a page")
	await walk(7815)
	# over the house roof and down the far side
	await leap_to(7852)
	check(w.global_position.y < 502.0, "up on the step %s" % w.global_position)
	await leap_to(7960)
	check(w.global_position.y < 400.0, "and onto the roof %s" % w.global_position)
	await walk(7978)
	check(not root.get_node("AbilityManager").has(&"time_stop"), "no stopping of time yet")
	await press("interact")
	await frames(10)
	check(root.get_node("AbilityManager").has(&"time_stop"), "the pocket watch on the roof gives the stopping of time")
	check(not W.get_node("UI/TouchControls")._talk_shown, "and its button goes with it")
	check(W.get_node("UI/DialogueBox").is_open() and W.get_node("UI/DialogueBox")._lines == DialogueLines.GUIDE["watch"], "a page of how to play tells what the watch does")
	await talk_through()
	await walk(8150)
	check(w.global_position.x > 8100.0, "down past the house %s" % w.global_position)

	# the wall of ledges: they slide out of it in a quick ripple and never stay; hold time while all four
	# are out, and climb
	var AM: Node = root.get_node("AbilityManager")
	var beams := [W.get_node("Beam0"), W.get_node("Beam1"), W.get_node("Beam2"), W.get_node("Beam3")]
	await walk(8370)
	check(not await walk(8560, 200), "the wall stands in the way")
	await walk(8370)
	for i in 300:
		if beams.all(func(b): return b.amount > 0.99):
			break
		await frames(1)
	await press("time_stop")
	check(not AM.time_runs(), "time holds")
	var held_at: Array = beams.map(func(b): return b.position.x)
	await frames(30)
	check(beams.map(func(b): return b.position.x) == held_at, "and the ledges hold with it")
	for y in [500.0, 405.0, 310.0, 215.0]:
		await leap_to(8420, 4)
		check(absf(w.global_position.y - y) < 3.0, "up onto the ledge at %d %s" % [y, w.global_position])
	await leap_to(8478, 4)
	await frames(10)
	check(PM.has(&"wing1_book1", "puzzles", "wall_beams") and w.global_position.y < 142.0, "on top of the wall %s" % w.global_position)
	await frames(200)
	check(AM.time_runs() and beams.all(func(b): return b.amount > 0.99), "time runs again, and the ledges now stay out")
	await walk(8580)
	await frames(40)
	check(w.global_position.x > 8540.0 and w.global_position.y > 590.0, "down the far side %s" % w.global_position)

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

	# the bell tower: first the tune, then the bells that carry the moments' times, in time order
	var bells: Node = W.get_node("Bells")
	await walk(9880, 900)
	check(w.global_position.x > 9840.0, "on to the bell tower %s" % w.global_position)
	for i in 2:
		await his_turn(bells)
		check(bells.turn == bells.Turn.HIS and bells.tune.size() == 3 + i, "the tower plays %d notes" % bells.tune.size())
		if i == 0:
			var wrong: int = (bells.tune[0] + 1) % 5
			await strike(bells, wrong)
			check(bells.turn != bells.Turn.HIS and bells.tune.size() == 3, "a wrong bell only plays it again")
			await his_turn(bells)
		for n in bells.tune.duplicate():
			await strike(bells, n)
	await frames(30)
	check(bells.turn == bells.Turn.MOMENTS, "after the tune the tower falls silent and waits for the times")
	var order: Array = bells.moment_order()
	await strike(bells, order[1])
	check(bells.turn == bells.Turn.MOMENTS and bells.at == 0, "out of the times' order, the round starts again")
	for k in order:
		await strike(bells, k)
	await frames(90)
	check(bells.turn == bells.Turn.DONE and W.get_node("BellGate").get_child(0).disabled, "rung in the order of the times: the last gate opens")
	check(W.get_node("LatePage").visible, "and back at the city gate, a page now lies where nothing was")
	check(await walk(10800), "and lets him through")

	# the tower lock: each dial goes to the hour of the street clock under the same sign
	var lock: Node = W.get_node("Lock")
	check(not await walk(11220, 300), "the lock holds the last stair shut")
	for d in lock.dials:
		await walk(d.global_position.x - 20.0)
		for i in 12:
			if d.hour == lock.CODE[d.sign]:
				break
			await press("interact")
			await frames(4)
		check(d.hour == lock.CODE[d.sign], "the %s dial set to %d" % [d.sign, d.hour])
	await frames(60)
	check(PM.has(&"wing1_book1", "puzzles", "clock_lock") and W.get_node("LockGate").get_child(0).disabled, "three hours right: the lock gives")
	for c in ["ClueMoon", "ClueSun", "ClueStar"]:
		var clue: Node = W.get_node(c)
		check(lock.CODE[clue.sign] == clue.hour, "the %s street clock tells its dial's hour" % clue.sign)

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

	# the clockwork: one wheel of pins commands the four columns, and goes round once at a pull
	var gears: Node = W.get_node("Gears")
	check(not await walk(12800, 300), "the clockwork door holds")
	var won: Array = []
	for m in 256:
		if wheel_climb(gears, m):
			won.append(m)
	check(won.size() == 4 and won.all(func(m): return m & 0b10011111 == 0b10010010), "four pinnings of 256 reach the ledge, one but for two idle holes: %s" % [won])
	# no way onto the columns from the steps of the way in, even with time held: a screen hangs between
	w.global_position = Vector2(11980, 418)
	await frames(20)
	check(w.global_position.y < 430.0, "on the upper step of the way in %s" % w.global_position)
	await hop(12190)
	check(w.global_position.x < 12145.0 or w.global_position.y > 590.0, "the screen stops the leap %s" % w.global_position)
	await walk(12100)
	# the unpinned wheel lifts nobody
	await walk(12000)
	await walk(12118)
	await press("interact")
	await until(func(): return gears.beat < 0, 800)
	check(gears.turned == 8 and not gears.solved(), "round once, and it stops")
	for step in [[2, true], [3, true], [2, true], [1, false]]:
		await walk(12072)
		for i in step[0]:
			await press("interact")
		if step[1]:
			await walk(12032)
			await press("interact")
	check(gears.pins == [false, true, false, false, true, false, false, true] and gears.turned % 8 == 0, "pinned %s, %d" % [gears.pins, gears.turned])
	await walk(12118)
	await press("interact")
	check(gears.beat == 0, "the chain sets it going")
	await walk(11960 + gears.COLS[0])
	for go in [[1, 1], [3, 2], [5, 3], [7, 4]]:
		await until(func(): return gears.beat == go[0] and gears._clock > 0.55, 400)
		await hop(11960 + (gears.COLS + [770.0])[go[1]])
		print("  beat ", gears.beat, " ", w.global_position)
	await frames(10)
	check(gears.solved(), "up the columns in one turn, onto the ledge %s" % w.global_position)
	await walk(12690)
	await frames(60)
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

	# the great clock: the hands carry him, and turn by the wheels at their own hours
	var dial: Node = W.get_node("Dial")
	check(not await walk(14400, 300), "the dial's door holds")
	for s in [[0, 0, 0], [0, 0, 0], [0, 1, 1], [1, -1, 1], [0, 1, 0], [1, -1, 1], [0, 1, 0], [1, -1, 1], [1, -1, 1], [2, -1, 1], [2, -1, 2]]:
		await stand_on(dial, s[0])
		var before: Array = dial.hands.duplicate()
		if s[0] == 0:
			await walk(dial.global_position.x + dial.FLOOR_X[s[1]])
		if s[2] != s[0]:
			await until(func(): return root.get_node("AbilityManager").stop_rest <= 0.0)
			await press("time_stop")
		await press("interact")
		if s[2] != s[0]:
			check(not dial.still() and dial.hands == before, "wound, and waiting for time")
			await stand_on(dial, s[2])
		await until(func(): return dial.still(), 900)
		await frames(8)
		check(dial.solved() or dial.under() + 1 == s[2], "turned to %s from %s, he on %d %s" % [dial.hands, before, dial.under() + 1, w.global_position - dial.global_position])
	check(dial.hands == [0, 0] and dial.solved(), "both hands at midnight")
	await frames(60)
	check(await walk(14440), "up to the page")
	check(not PM.book(&"wing1_book1").completed, "the book is not finished before the page is read")
	await press("interact")
	await frames(10)
	check(W.get_node("UI/DialogueBox").is_open() and PM.book(&"wing1_book1").completed, "the torn page is read: the book is finished")
	await talk_through()
	check(not w.frozen, "and he is free to go back")

	# coming back later
	PM.load_game()
	await enter()
	check(not W.get_node("Bridge").get_child(0).disabled and W.get_node("Gate").get_child(0).disabled, "everything stays mended on a later visit")
	check(W.awake.all(func(a): return a == 1.0) and not W.get_node("UI/DialogueBox").is_open() and W.get_node("BellGate").get_child(0).disabled and not W.get_node("HourWheel").enabled, "time still runs, and the wheels rest")

	check(W.get_node("Canal").crowns.size() == 3 and W.get_node("StreetDoor").lift > 0.99, "the canal's crowns and the door stay set")
	await walk(470)
	check(PM.has(&"wing1_book1", "items", "clocks_late_page"), "the late page is found where the walk began")

	# the frozen birds: downward slashes from bird to bird carry him up to a roof with a page on it
	w.global_position = Vector2(6385, 598)
	w.reset_physics_interpolation()
	await frames(20)
	Input.action_press("move_right")
	Input.action_press("jump")
	var hold := 0
	var cool := 0
	for i in 160:
		await physics_frame
		cool -= 1
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release("attack")
				Input.action_release("move_down")
		for b in ["Bird0", "Bird1", "Bird2"]:
			var bp: Vector2 = W.get_node(b).global_position
			if cool <= 0 and w.velocity.y > 0 and absf(w.global_position.x - bp.x) < 40 and w.global_position.y < bp.y - 5 and w.global_position.y > bp.y - 70:
				Input.action_press("move_down")
				Input.action_press("attack")
				hold = 3
				cool = 12
		if w.global_position.x > 6800:
			Input.action_release("move_right")
	await release_all()
	check(PM.has(&"wing1_book1", "items", "clocks_bird_page") and w.global_position.y < 302.0, "slashing down from bird to bird, he reaches the roof and its page %s" % w.global_position)

	# how to play: pages pinned where each thing is first needed, glowing until read
	for n in ["GuideGate", "GuidePuzzles", "GuideSlash"]:
		check(W.get_node(n).has_method("is_read") and DialogueLines.GUIDE.has(W.get_node(n).topic), "%s says how to play" % n)
	check(DialogueLines.GUIDE.keys().all(func(k): return DialogueLines.GUIDE[k].all(func(l): return TranslationServer.get_translation_object("en").get_message(l["text"]) != "")), "every line of how to play has its English")
	# the clock puzzles hand nothing over: the shadow reads backwards, the bells carry signs, not times
	check(W.get_node("Bells").MOMENT_SIGNS.keys() == W.get_node("Bells").MOMENT_BELLS.keys(), "every bell of the moments carries a townsperson's sign")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
