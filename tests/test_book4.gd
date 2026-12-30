extends SceneTree
## Book 4, the living shadow: its places played with the real controls, and the ways round each that must not
## work. The layout of the two doors is counted in tests/doors_solver.py, of the
## stair in tests/stair_solver.py, of the chess in tests/chess_solver.py.

var passed := 0
var failed := 0
var PM: Node
var W: Node
var w: CharacterBody2D
const B := &"wing2_book1"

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
	W = load("res://worlds/books/living_shadow/living_shadow.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(20)


func solved(k: String) -> bool:
	return PM.has(B, "puzzles", k)


func until(cond: Callable, limit := 900) -> bool:
	for i in limit:
		if cond.call():
			return true
		await physics_frame
	return false

func use(x: float) -> void:
	await walk(x)
	await frames(4)
	await press("interact")
	await frames(16)

func hold(act: String, n: int) -> void:
	Input.action_press(act)
	await frames(n)
	Input.action_release(act)

func put(x: float) -> void:
	w.global_position = Vector2(x, 598)
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(10)

func sx() -> float:
	return W.shade.global_position.x

## the two dark stretches, with the lamp at `lamp`
func darks(lamp: float) -> void:
	await use(lamp)
	await walk(1420.0)
	await frames(80)
	await walk(1800.0)
	await frames(80)
	await walk(1880.0)
	await until(func(): return W.get_node("Waiting").dark[0].lit, 300)
	await walk(2240.0)
	await until(func(): return W.get_node("Waiting").dark[1].lit, 300)
	await walk(2620.0)

func _run() -> void:
	PM = root.get_node("ProgressManager")
	PM.save_path = "user://test_book4.json"
	if demo:
		root.get_node("Settings").change("language", "ar")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	PM.abilities.append("time_stop")
	await enter()
	await talk_through()
	check(not W.shade.alive, "no shadow of his own before a lamp is lit")
	var only := OS.get_environment("ONLY")
	if only in ["", "wait"]:
		await _wait()
	if only in ["", "bridge"]:
		await _bridge()
	if only in ["", "doors"]:
		await _doors()
	if only in ["", "great"]:
		await _great()
	if only in ["", "unlit"]:
		await _unlit()
	if only in ["", "stair"]:
		await _stair()
	if only in ["", "taller"]:
		await _taller()
	if only in ["", "ownerless"]:
		await _ownerless()
	if only in ["", "ending"]:
		await _ending()
	if only in ["", "aside"]:
		await _aside()
	if only in ["", "secret"]:
		await _secret()
	await release_all()
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)

func _wait() -> void:
	await walk(640.0)
	await walk(1040.0)
	await frames(200)
	await walk(1200.0, 60)
	check(w.global_position.x < 1062.0, "the far door is shut without a shadow")
	await use(430.0)
	check(W.shade.alive, "a lamp lit, his shadow rises")
	await walk(640.0)
	await frames(70)
	await walk(1040.0)
	check(await until(func(): return absf(sx() - 640.0) < 30.0, 200), "the shadow comes to the stone after him")
	await walk(1130.0)
	check(w.global_position.x > 1090.0, "through the door it holds open")
	await walk(1000.0)
	check(w.global_position.x < 1050.0, "and he can always go back through it")
	await put(1880.0)
	await walk(2100.0, 120)
	await frames(60)
	check(w.global_position.x < 1900.0, "the dark takes him back: %.0f" % w.global_position.x)
	await darks(1190.0)
	check(not W.solved(0), "the two-second lamp leaves no time")
	await darks(1300.0)
	check(W.solved(0), "with the six-second lamp, across both: %.0f" % w.global_position.x)

func _bridge() -> void:
	var o := 2640.0
	var n: Node = W.get_node("Bridge")
	await put(o + 60.0)
	await talk_through()
	await walk(o + 700.0, 200)
	check(w.global_position.x < o + 440.0, "the bars stop him")
	await use(o + 110.0)
	await walk(o + 425.0)
	await hold("move_right", 170)
	check(await until(func(): return n.stones[0].pressed(), 300), "the shadow walks on past the bars, over a shadow, to the stone")
	await walk(o + 960.0, 300)
	check(w.global_position.x > o + 920.0, "the bridge holds while he crosses: %.0f" % (w.global_position.x - o))
	await frames(30)
	check(n.done_first(), "the first gap is behind him")
	# the second gap, with the lamp at each stop
	for s in [2, 0]:
		await until(func(): return n.stop == s, 1)
		while n.stop != s:
			await use(o + 1620.0)
		await use(o + 1700.0 - n.STOPS[s])
		await walk(o + 1660.0)
		await hold("move_right", 260)
		await frames(200)
		check(not n.stones[1].pressed() and not W.shade.alive, "the lamp at %d: the shadow does not get across" % int(n.STOPS[s]))
	while n.stop != 1:
		await use(o + 1620.0)
	await use(o + 1300.0)
	await walk(o + 1665.0)
	await frames(200)
	# up to the end of the first shadow a little at a time, then the leap
	for k in 12:
		if sx() > o + 1700.0 + 165.0:
			break
		await hold("move_right", 9)
		await frames(200)
	check(sx() > o + 1840.0 and sx() < o + 1905.0, "the shadow stands at the end of the pillar's shadow: %.0f" % (sx() - o - 1700.0))
	Input.action_press("move_right")
	await frames(3)
	Input.action_press("jump")
	await frames(30)
	Input.action_release("jump")
	await frames(130)
	Input.action_release("move_right")
	check(await until(func(): return n.stones[1].pressed(), 300), "it leaps the break and reaches the stone")
	await walk(o + 2390.0, 300)
	check(W.solved(1), "over the second gap: %.0f" % (w.global_position.x - o))

func plan(steps: Array, r: RandomNumberGenerator = null) -> void:
	for s: Array in steps:
		var n: int = s[1]
		if r:
			n += r.randi_range(-8, 8)
		if s[0] == 0:
			await frames(n)
		else:
			await hold("move_right" if s[0] > 0 else "move_left", n)

func _doors() -> void:
	var o := 5060.0
	var n: Node = W.get_node("Doors")
	await put(o + 60.0)
	await talk_through()
	# up against his first door, back to the stone, wait there until the shadow is through, then on
	var way := func() -> void:
		await walk(o + n.x_of(17), 400)
		await hold("move_right", 75)
		await walk(n.his[0].global_position.x)
		await until(func(): return sx() > o + n.x_of(18) + 14.0, 400)
	await use(o + 110.0)
	await way.call()
	check(not (sx() > o + n.x_of(18)), "the one-second lamp: the shadow is not through")
	await use(o + 170.0)
	await walk(o + 330.0)
	await frames(200)
	check(W.shade.global_position.y > 700.0, "the bars in the floor drop the shadow to the street below")
	await way.call()
	check(sx() > o + n.x_of(18), "he goes back to the stone in time and the shadow is through its door")
	await walk(o + n.x_of(21), 500)
	check(w.global_position.x > o + n.x_of(18), "his door, held by the shadow kept behind its own: %.0f, shadow %.0f" % [w.global_position.x - o, sx() - o])
	for i in 6:
		if W.solved(2):
			break
		await walk(n.his[1].global_position.x)
		await until(func(): return sx() > o + n.x_of(30) + 14.0, 300)
		await walk(o + n.x_of(46) + 10.0, 400)
	check(W.solved(2), "through the second door: %.0f, shadow %.0f" % [w.global_position.x - o, sx() - o])

## runs right to `to`, leaping at `at`
func run_leap(at: float, to: float) -> void:
	Input.action_press("move_right")
	await until(func(): return w.global_position.x >= at, 600)
	Input.action_press("jump")
	await frames(30)
	Input.action_release("jump")
	await until(func(): return w.global_position.x >= to, 600)
	Input.action_release("move_right")
	await frames(6)

## through the second street of the great shadow, the lamp drawn along when the shadow is at `pull`
func _second(o: float, n: Node, pull: float) -> bool:
	while n.stop != 0:
		await use(o + 1970.0)
	await use(o + 700.0)
	await run_leap(o + 1645.0, o + 1955.0)
	if await until(func(): return W.shade.alive and sx() > o + pull, 200):
		await press("interact")
	var on := await until(func(): return n.stones[1].pressed(), 300)
	await walk(o + 2130.0, 150)
	return on

func _great() -> void:
	var o := 7000.0
	var n: Node = W.get_node("Great")
	await put(o + 60.0)
	await use(o + 120.0)
	check(W.shade.size == 2.0, "close to the lamp the shadow is a giant")
	await run_leap(o + 165.0, o + 480.0)
	check(await until(func(): return n.stones[0].pressed(), 300), "it leaps to the high shelf and its stone gives")
	await walk(o + 600.0, 200)
	check(n.done_first() and w.global_position.x > o + 560.0, "through the first gate")
	check(not await _second(o, n, 5000.0) and sx() > o + 1340.0, "the lamp left behind: it passes the arch, too small for the shelf")
	check(not await _second(o, n, 800.0) and sx() < o + 1300.0, "drawn along too soon: too great for the arch")
	check(await _second(o, n, 1345.0), "drawn along between the two: small, then great")
	check(W.solved(3), "through the second gate: %.0f" % (w.global_position.x - o))

func _unlit() -> void:
	var o := 9200.0
	var n: Node = W.get_node("Unlit")
	await put(o + 100.0)
	await walk(o + 400.0, 150)
	await frames(40)
	check(w.global_position.x < o + 240.0, "without the lamp the dark takes him back")
	await use(o + 150.0)
	await walk(o + 560.0)
	await walk(o + 700.0, 60)
	check(w.global_position.x < o + 595.0, "by the light the door is shut")
	await press("interact")
	await frames(30)
	check(not W.shade.alive and n.shy.gone(), "the lamp out: no shadow, and the door opens")
	await walk(o + 600.0)
	await press("interact")
	await frames(34)
	check(W.shade.alive and n.shy.gone(), "lit in the doorway: it cannot close on him")
	await walk(o + 550.0)
	await frames(260)
	check(not n.stone.pressed(), "walked straight out, the shadow walks out after him")
	# again, a few steps in and back
	await walk(o + 578.0)
	await press("interact")
	await frames(34)
	await walk(o + 600.0)
	await press("interact")
	await frames(34)
	await walk(o + 665.0)
	await walk(o + 540.0)
	check(await until(func(): return n.stone.pressed() and not n.shy.gone(), 400), "a few steps in and back: the door shuts it in on the stone")
	await walk(o + 480.0)
	await press("jump", 30)
	await frames(30)
	check(w.global_position.y < 510.0, "up the step")
	await frames(200)
	await run_leap(o + 500.0, o + 850.0)
	await frames(20)
	check(W.solved(4), "over the roof before the shadow leaves: %.0f" % (w.global_position.x - o))

## the steps of tests/stair_solver.py, by time alone, the same for both
func steps(way: String) -> void:
	for c in way:
		var n: int = {"r": 15, "l": 15, "h": 30, "g": 30, "R": 45, "L": 45}[c.to_lower() if c in "rlhg" else c]
		var act := "move_right" if c in "rhR" else "move_left"
		Input.action_press(act)
		if c in "hgRL":
			await frames(3)
			Input.action_press("jump")
			n -= 3
		await frames(n)
		Input.action_release(act)
		Input.action_release("jump")
		await frames(34)

func _stair() -> void:
	var o := 10200.0
	var n: Node = W.get_node("Stair")
	await put(o + 60.0)
	await use(o + 130.0)
	await walk(o + n.x_of(2))
	await walk(o + n.x_of(5), 60)
	await frames(60)
	check(absf(w.global_position.x - o - 130.0) < 130.0 and not W.shade.alive, "a fall ends the walk for both: %.0f" % (w.global_position.x - o))
	await use(o + 130.0)
	await walk(o + n.x_of(0))
	await frames(150)
	check(W.shade.global_position.y > 750.0, "the shadow is in the street below")
	await steps("RRhRRR")
	await frames(130)
	check(not W.solved(5), "running straight on does not do: %.0f %.0f" % [(w.global_position.x - o - n.FROM) / 60.0, (sx() - o - n.FROM) / 60.0])
	await put(o + 60.0)
	await use(o + 130.0)
	await walk(o + n.x_of(0))
	await frames(150)
	for c in "RRhRrRhllLlrRh":
		await steps(c)
		if demo or OS.get_environment("TRACE") != "":
			await frames(130)
			print("  ", c, " %.2f %.2f" % [(w.global_position.x - o - n.FROM) / 60.0, (sx() - o - n.FROM) / 60.0])
	await frames(150)
	check(W.solved(5), "one way walked, right for both: %.2f %.2f" % [(w.global_position.x - o - n.FROM) / 60.0, (sx() - o - n.FROM) / 60.0])
	await walk(o + 1800.0)
	check(w.global_position.x > o + 1760.0, "and the gate is open")

## up a row of house shadows, each leap made when the shadows will stand right `ahead` seconds from now
func _climb(o: float, n: Node, row: int, ahead: float) -> bool:
	await use(o + n.LAMPS[row].x)
	await walk(o + n.FIRST[row] - 28.0)
	await frames(20)
	for k in n.COUNT[row] + 1:
		var way := -1.0 if k % 2 == 0 else 1.0
		await until(func(): return sin(TAU * (n.clock + ahead) / n.PERIOD) * way > 0.6, 500)
		Input.action_press("move_right")
		Input.action_press("jump")
		await until(func(): return w.global_position.x >= o + n.FIRST[row] + (k + 0.36) * n.W, 60)
		Input.action_release("move_right")
		await frames(12)
		Input.action_release("jump")
		await frames(24)
	await walk(o + n.stones[row].position.x + 25.0)
	return await until(func(): return n.stones[row].pressed(), int(ahead * 60.0) + 100)

func _taller() -> void:
	var o := 12000.0
	var n: Node = W.get_node("Taller")
	await put(o + 60.0)
	check(not await _climb(o, n, 0, 0.0), "leaping by where the light is now fails")
	check(await _climb(o, n, 0, 3.0), "leaping by where it will be in three seconds: up both shadows")
	await walk(o + n.gate_x(0) + 80.0)
	check(n.done_first(), "through the first gate")
	check(not await _climb(o, n, 1, 0.0), "up the longer row by where the light is now: fails")
	check(await _climb(o, n, 1, 4.0), "four shadows up, four seconds ahead")
	await walk(o + n.gate_x(1) + 90.0)
	check(W.solved(6), "through the second gate: %.0f" % (w.global_position.x - o))

## keeps by the shadow's side by looking at it
func _beside(l: Node) -> void:
	await until(func(): return l.clock < 0.2 or l.settled, 1500)
	for i in 900:
		if l.settled:
			break
		var d: float = l.global_position.x + l.BESIDE - w.global_position.x
		Input.action_release("move_left")
		Input.action_release("move_right")
		if absf(d) > 6.0:
			Input.action_press("move_right" if d > 0.0 else "move_left")
		await physics_frame
	await release_all()

func _by_heart(l: Node, early: float) -> void:
	await until(func(): return l.clock < 0.2, 1500)
	await until(func(): return l.clock >= l.WAIT - early, 600)
	for leg: Array in l.legs:
		var act := "" if leg[1] == 0 else ("move_right" if leg[1] > 0 else "move_left")
		if act != "":
			Input.action_press(act)
		await frames(int(round(leg[0] * 60.0)))
		if act != "":
			Input.action_release(act)
	await frames(int(early * 60.0) + 60)

func _ownerless() -> void:
	var o := 14300.0
	var n: Node = W.get_node("Ownerless")
	await put(o + 190.0)
	await talk_through()
	await until(func(): return n.first.clock > 6.0, 900)
	await until(func(): return n.first.clock < 0.2, 1200)
	check(not n.first.settled, "alone, or left at the start, it only begins again")
	await _beside(n.first)
	check(n.first.settled, "kept company from the first step to the last, it stays")
	await walk(o + 1120.0)
	check(w.global_position.x > o + 1080.0, "and the gate is open")
	await use(o + 1120.0)
	await walk(o + 1594.0)
	await frames(200)
	check(absf(sx() - o - 1594.0) < 40.0 and W.shade.global_position.y > 780.0, "his shadow is below, beside it: %.0f" % (sx() - o))
	await _by_heart(n.second, 0.0)
	check(not n.second.settled, "walking along with it, his shadow comes three seconds late")
	await use(o + 1120.0)
	await walk(o + 1594.0)
	await frames(200)
	await _by_heart(n.second, 3.0)
	check(n.second.settled and W.solved(7), "the walk known by heart and begun before it does")
	await walk(o + 2560.0)
	check(w.global_position.x > o + 2520.0, "the way is open")

func _ending() -> void:
	var o := 16950.0
	var n: Node = W.get_node("Lost")
	await put(o + 80.0)
	await use(o + 150.0)
	check(W.shades[0].alive and W.shades[1].alive, "one cord, two shadows")
	await hold("move_right", 420)
	await frames(400)
	check(not n.hands(), "leaning on the bars alone does nothing")
	await use(o + 150.0)
	check(W.bodies().size() == 3, "the cord calls both back to him")
	await walk(o + 880.0)
	await hold("move_right", 100)
	await frames(72)
	await walk(o + 384.0)
	await frames(78)
	await walk(o + 565.0)
	check(await until(func(): return n.hands(), 200), "three stones at once: %s" % [W.bodies().map(func(b): return int(b.global_position.x - o))])
	await use(o + n.THINGS[0])
	await use(o + n.OWNER)
	check(not W.solved(8) and n.held == -1, "a thing with a shadow of its own is not the one")
	await use(o + n.THINGS[1])
	await use(o + n.OWNER)
	check(W.solved(8), "the one that casts none is given back")
	await talk_through()
	await walk(o + 2985.0)
	check(PM.book(B).completed and W.get_node("LastExit").enabled, "the archive, and the book is done")
	check(n._faded > 0.8, "its lines have gone out before him")
	# left and come back to
	for q in W.PLACES:
		PM.mark(B, "puzzles", q[2])
	await enter()
	var l: Node = W.get_node("Lost")
	check(l.gate.gone() and l.door.gone() and W.get_node("Ownerless").second.settled and W.get_node("Taller").gates[1].gone(), "what was opened is open when he comes back")

func _aside() -> void:
	var stair := solved("stair")            # done already when the whole book is played in one run
	await put(10100.0)
	check(not W.get_node("AsideIn").is_open(), "the far door is shut at first")
	await use(W.get_node("AsideDoor").global_position.x)
	var a: Node = W.get_node("Aside")
	check(a.inside() and W.get_node("UI/HUD").title.text == a.title, "in at the chess room")
	var o: float = a.global_position.x
	await use(o + a.LEVERS[3])
	check(a.pieces[0] == Vector2i(3, 0) and a.pieces[1] == a.START[1], "the pale piece moves at once, the dark one not yet")
	await use(o + 270.0)
	check(a.pieces == a.START and a.told.is_empty(), "the pieces set back")
	for c in "rrrdrddlllulllurudd":
		await use(o + a.LEVERS["ludr".find(c)])
	check(a.is_solved(), "nineteen moves bring both home")
	await use(W.get_node("AsideOut").global_position.x)
	check(absf(w.global_position.x - 11965.0) < 30.0 and W.solved(5) == stair, "out behind the stair, which it does not solve")
	check(w.get_node("Camera").limit_right == int(W.width), "the view is the book's again")

func _secret() -> void:
	# the page inside a shadow's wall, and the one the dark covers
	await put(8300.0)
	await press("jump", 30)
	await frames(40)
	check(PM.has(B, "items", "shadow_wall_page"), "a page hidden in a wall of shadow")
	await put(9300.0)
	await use(9350.0)
	await walk(9688.0)
	w.global_position = Vector2(9698, 500)
	w.reset_physics_interpolation()
	await frames(20)
	await leap("move_left", 30)
	check(PM.has(B, "items", "shadow_dark_page"), "a page the dark covers")
	await put(240.0)
	await talk_through()
	await use(205.0)
	var r: Node = W.get_node("SecretRoom")
	check(r.inside(), "both pages open the sealed door")
	var o: float = r.global_position.x
	await use(o + 190.0)
	check(W.bodies().size() == 4, "one cord, three shadows")
	await walk(o + 745.0)
	await hold("move_right", 170)
	await frames(150)
	await walk(o + 512.0)
	await frames(36)
	await walk(o + 132.0)
	await frames(4)
	await walk(o + 335.0)
	check(await until(func(): return r.is_solved(), 100), "four stones at once: %s" % [W.bodies().map(func(b): return int(b.global_position.x - o))])
	await use(o + 60.0)
	check(absf(w.global_position.x - 205.0) < 30.0, "and back to the book")
