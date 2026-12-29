extends SceneTree
## The Severed Tale: its rules one by one, then whole fights played with the real controls by a player who only
## looks at what is on the screen. PLAYS says how many fights (one for each dice throw), SEED the first of them.

var passed := 0
var failed := 0
var PM: Node
var AM: Node
var W: Node
var w: CharacterBody2D
var b: Node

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

func enter(dice: int) -> void:
	if W:
		W.queue_free()
		await frames(3)
	W = load("res://worlds/books/severed_tale/severed_tale.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	b = W.tale
	b.rng.seed = dice
	await frames(10)

func put(x: float, y := 598.0) -> void:
	w.global_position = Vector2(x, y)
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()

func press(action: String, hold := 2) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)
	await frames(2)

func until(cond: Callable, limit := 900) -> bool:
	for i in limit:
		if cond.call():
			return true
		await physics_frame
	return false

## opens the cut at once, in the part asked for, with all its ends lit and no hurry
func opened(part: int, tied: int) -> void:
	b.part = part
	b.tied = tied
	b.blows.clear()
	b._open()
	await until(func(): return b._shown == b.ends.size())
	b._clock = 60.0

## slashes at the loose end of height k with the real buttons
func slash(k: int) -> void:
	put(b.x - 34.0)
	Input.action_press("move_right")
	await frames(2)
	Input.action_release("move_right")
	put(b.x - 34.0 if k < 2 else b.x - 10.0)
	await frames(3)
	if k > 0:
		Input.action_press("jump")
		await frames(11 if k == 2 else 5)
	if k == 2:
		Input.action_press("move_up")
	await press("attack")
	await frames(24)
	Input.action_release("move_up")
	Input.action_release("jump")
	await until(func(): return w.is_on_floor() and w.state != 7)

func _run() -> void:
	PM = root.get_node("ProgressManager")
	AM = root.get_node("AbilityManager")
	PM.save_path = "user://test_boss_%s.json" % OS.get_environment("SEED")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	if OS.get_environment("SEED") in ["", "1"]:
		await _rules()
	await _fights()
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

func _rules() -> void:
	await enter(1)
	check(w.dash_unlocked, "he has the dash here")
	await frames(200)
	check(b.state == b.WAIT and W.health.left == 5, "nothing begins until he comes near")

	# a blow costs one leaf, then he is spared a while; the dash slips through
	b.blows.append({"kind": b.LASH, "t": -0.05, "at": b.LOW, "past": false, "of": {}})
	b.state = b.STRIKE
	b._left = 9
	b._clock = 99.0
	await frames(20)
	check(W.health.left == 4, "a low thread costs him a leaf: %d" % W.health.left)
	b.blows.append({"kind": b.LASH, "t": 0.0, "at": b.LOW, "past": false, "of": {}})
	await frames(12)
	check(W.health.left == 4, "but not two at once")
	await frames(90)
	b.blows.append({"kind": b.LASH, "t": 0.0, "at": b.HIGH, "past": false, "of": {}})
	await frames(12)
	check(W.health.left == 4, "the high one passes over him where he stands")
	put(500.0)
	b.blows.append({"kind": b.LASH, "t": -0.05, "at": b.LOW, "past": false, "of": {}})
	await press("dash", 3)
	await frames(16)
	check(W.health.left == 4, "the dash slips through: %d, to %.0f" % [W.health.left, w.global_position.x])

	# time held still: nothing moves, but he may sew
	PM.abilities.append("time_stop")
	b.blows.append({"kind": b.LASH, "t": -0.5, "at": b.LOW, "past": false, "of": {}})
	check(AM.stop_time(), "he holds time still")
	await frames(60)
	check(b.blows.size() == 1 and b.blows[0].t < -0.4, "and the thread waits with it")
	AM.stop_left = 0.01
	await frames(140)

	# yesterday comes back: the same blows, in the same order, unannounced
	b.part = 1
	b.blows.clear()
	b.strike(b.LASH)
	var first: Array = b.blows.filter(func(h): return not h.past).map(func(h): return h.at)
	var back: Array = b.blows.filter(func(h): return h.past).map(func(h): return h.at)
	check(first.size() == 3 and first == back, "in the second part every blow is dealt again: %s" % [first])
	b.part = 0
	b.blows.clear()
	b.strike(b.LASH)
	check(b.blows.size() == 2, "in the first it is dealt once")
	b.blows.clear()

	# the rain always spares a column he can reach, off the blank floor
	var fair := true
	b.part = 2
	for k in 3000:
		var from := randi() % 10
		var third := randi() % 3
		var x := from * 140.0 + 70.0
		b.white = Vector2(third, third + 1) * 1400.0 / 3.0
		if x > b.white.x and x < b.white.y:
			continue
		var c: int = b._shelter(from, x)
		var middle := c * 140.0 + 70.0
		fair = fair and absi(c - from) <= 2 and (c * 140.0 >= b.white.y - 1.0 or c * 140.0 + 140.0 <= b.white.x + 1.0) and (middle > b.white.x) == (x > b.white.x)
	check(fair, "the column spared is near, dry, and on his side of the blank floor")
	# and a falling book never pins him between itself and the blank floor or a wall
	var pinned := 0
	for third in 3:
		b.white = Vector2(third, third + 1) * 1400.0 / 3.0
		for x in range(10, 1391, 5):
			if x > b.white.x and x < b.white.y:
				continue
			var lo: float = 0.0 if x < b.white.x else b.white.y
			var hi: float = b.white.x if x < b.white.x else 1400.0
			var at: float = b._aim(x)
			pinned += 1 if at < lo + 150.0 or at > hi - 150.0 else 0
	check(pinned == 0, "a falling book leaves him floor on both its sides (%d places do not)" % pinned)
	b.white = Vector2.ZERO

	# the two waves of a landing rise beside the book before they can touch him
	b.part = 0
	b.state = b.STRIKE
	b._left = 9
	b._clock = 99.0
	W.health.left = 5
	W.health._spared = 0.0
	put(700.0 + 66.0)
	b._land({"at": 700.0, "past": false})
	await frames(16)
	check(W.health.left == 5 and b.blows.size() == 2, "a wave does not strike in the moment it is born")
	await frames(14)
	check(W.health.left == 4, "standing in its way, it does")
	b.blows.clear()
	await frames(90)

	# sewing: each height can be reached with the real buttons, and only from where it should be
	for k in 3:
		await opened(0, 0)
		b.ends = [k]
		await slash(k)
		check(b.tied == 1, "the end at height %d is tied by its slash" % k)
	await opened(0, 0)
	b.ends = [2]
	await slash(0)
	check(b.tied == 0 and b.state == b.OPEN, "a slash from the floor does not reach the top one")

	# out of order: it shuts, and nothing is tied
	await opened(1, 3)
	b.ends = [2, 0]
	await slash(0)
	check(b.tied == 3 and b.state == b.STRIKE, "the wrong end shuts the cut and ties nothing")
	await opened(1, 3)
	b.ends = [0, 2]
	await slash(0)
	check(b.tied == 4 and b.ends == [2], "the right one is tied and the next is waited for")
	await slash(2)
	check(b.tied == 5, "and then that one")

	# too slow: it shuts
	await opened(1, 5)
	b._clock = 0.05
	await frames(10)
	check(b.state == b.STRIKE and b.tied == 5, "left too long it shuts by itself")

	# out of leaves: this part again, all of them back
	W.health.left = 1
	W.health._spared = 0.0
	W.health.hurt(0.0)
	await frames(20)
	check(w.frozen and b.tied == 5, "the blow that ended it is seen before anything begins again")
	await frames(90)
	check(not w.frozen and W.health.cover < 0.01, "and he has himself back once it is light")
	check(b.state == b.WAIT and b.part == 1 and b.tied == 3 and W.health.left == 5 and w.global_position.x < 300.0, "spent, he begins this part again: %s" % [[b.state, b.part, b.tied, W.health.left, w.global_position]])

	# the blank floor
	b.part = 2
	b.tied = 7
	b._round()
	b._left = 0
	b._clock = 9.0
	var x: float = (b.white.x + b.white.y) * 0.5
	put(x)
	await frames(60)
	check(W.health.left == 5, "the floor going blank gives him time to leave")
	await frames(60)
	check(W.health.left < 5, "and hurts him once it is blank")

	# the end
	W.health.left = 5
	await opened(2, 12)
	b.ends = [0]
	var calm := [false]
	b.calmed.connect(func(): calm[0] = true)
	await slash(0)
	check(b.state == b.CALM and calm[0], "the last thread and it is at peace")
	await frames(300)
	check(b.state == b.CALM and W.health.left > 0, "and stays so")
	for a in ["move_left", "move_right", "move_up", "jump", "attack", "dash"]:
		Input.action_release(a)

# --- whole fights ------------------------------------------------------------------------------------------

var hold := {}

func want(action: String, on: bool) -> void:
	if hold.get(action, false) != on:
		hold[action] = on
		if on:
			Input.action_press(action)
		else:
			Input.action_release(action)

func go(x: float, near := 8.0) -> void:
	var d := x - w.global_position.x
	want("move_right", d > near)
	want("move_left", d < -near)

## one tick of a careful player: what is coming, and where to be
func dodge() -> void:
	var x: float = w.global_position.x
	var goal := x
	var jump := false
	var next := -INF                               # the rain that lands first
	for h in b.blows:
		if h.t > b.LAST[h.kind]:
			continue
		match h.kind:
			b.LASH:
				if h.at == b.LOW and h.t > -0.13 and h.t < 0.1:
					jump = true
			b.RAIN:
				if h.t > next and h.t > -b.EVERY[b.RAIN]:
					next = h.t
					goal = (h.at + 0.5) * 140.0
			b.SLAM:
				var at: float = h.of.at if h.past else h.at
				if h.t < 0.2 and (h.t > b.AIMED or (h.past and h.t > -0.7)) and absf(x - at) < 110.0:
					goal = at + (150.0 if (x >= at and at < 1250.0) or at < 200.0 else -150.0)
			b.WAVE:
				var d: float = x - (h.at + h.way * (60.0 + 430.0 * h.t))
				if d * h.way > 0.0 and absf(d) < 85.0:
					jump = true
	if b.white != Vector2.ZERO:                    # off the blank floor and away from its edge
		if goal > b.white.x - 40.0 and goal < b.white.y + 40.0:
			var left: bool = goal < (b.white.x + b.white.y) * 0.5
			if b.white.x < 100.0:
				left = false
			elif b.white.y > 1300.0:
				left = true
			goal = b.white.x - 45.0 if left else b.white.y + 45.0
	goal = clampf(goal, 30.0, 1370.0)
	go(goal)
	want("jump", jump and (w.is_on_floor() or w.velocity.y < 0.0))

var _swing := 0

func sew() -> void:
	var swung: bool = hold.get("attack", false)
	want("attack", false)
	if b.ends.is_empty() or swung:                 # a button has to be let go before it is pressed again
		return
	var k: int = b.ends[0]
	var stand: float = b.x - (36.0 if k < 2 else 10.0)
	if w.is_on_floor():
		want("move_up", false)
		if absf(w.global_position.x - stand) > 14.0:
			go(stand, 5.0)
			want("jump", false)
			return
		want("move_left", false)
		if k < 2 and w.facing < 0:
			want("move_right", true)
			return
		want("move_right", false)
		if b._shown < b.ends.size() or w.state == 7:
			want("jump", false)
			return
		if k == 0:
			want("attack", true)
		else:
			var held: bool = hold.get("jump", false) and _swing > 0
			want("jump", not held)
		_swing = 0
	else:
		_swing += 1
		want("move_up", k == 2)
		if _swing == (10 if k == 2 else 4):
			want("attack", true)

func _fights() -> void:
	var first := maxi(1, int(OS.get_environment("SEED")))
	var won := 0
	var plays := maxi(1, int(OS.get_environment("PLAYS")))
	for n in plays:
		await enter(first + n)
		PM.abilities.clear()
		var falls := [0]
		W.health.spent.connect(func(): falls[0] += 1)
		var hits := 0
		var was := 5
		var secs := 0.0
		while b.state != b.CALM and secs < 400.0:
			if b.state == b.WAIT:
				go(500.0)
				want("jump", false)
			elif b.state == b.OPEN:
				sew()
			else:
				want("attack", false)
				want("move_up", false)
				dodge()
			await physics_frame
			secs += 1.0 / 60.0
			if W.health.left < was:
				hits += 1
				if OS.get_environment("SAY") != "":
					print("  hit at %.1f part %d x %.0f white %s: %s" % [secs, b.part, w.global_position.x, b.white, b.blows.filter(func(h): return h.t > -0.4).map(func(h): return [h.kind, snappedf(h.t, 0.01), h.at, h.past])])
			was = W.health.left
		for a in hold:
			Input.action_release(a)
		hold.clear()
		print("fight %d: %s in %.0f s, %d hits, %d falls" % [first + n, "won" if b.state == b.CALM else "NOT WON", secs, hits, falls[0]])
		won += 1 if b.state == b.CALM else 0
	check(won == plays, "a careful player wins every fight: %d of %d" % [won, plays])
