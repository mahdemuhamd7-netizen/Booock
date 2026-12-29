extends SceneTree
## Book 2, yesterday: played through with the real controls, from the broken door to the record.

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

func enter() -> void:
	if W:
		W.queue_free()
		await frames(3)
	W = load("res://worlds/books/yesterday/yesterday.tscn").instantiate()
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
	PM.save_path = "user://test_book2.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	await enter()
	await talk_through()
	check(W.event("arrived"), "the arrival line is the story's own first sentence")

	# 1. the broken door: today its boards are jammed in the frame
	await walk(1000, 200)
	check(w.global_position.x < 885.0, "the broken door blocks the way %s" % w.global_position)
	await press("interact")
	await frames(20)
	check(W.get_node("Door").back, "a touch sends the door back to yesterday, whole and open")
	await walk(1000)
	check(w.global_position.x > 960.0 and solved("door"), "through the doorway")
	await frames(200)
	check(W.talking(), "and only then the sound of its breaking reaches him")
	await talk_through()

	# 2. the square of dust: the thing that goes back carries whoever stands on it
	var cart: Node = W.get_node("Cart")
	var ladder: Node = W.get_node("Ladder")
	var plank: Node = W.get_node("Plank")
	await walk(1215)
	await press("jump", 30)
	check(not plank.back, "the boards on their bracket are out of a jump's reach from the street")
	await frames(40)
	await touch_at(1110)
	check(ladder.back, "the ladder goes back across the pit")
	await walk(1545)
	await leap_to(1600)
	check(absf(w.global_position.y - 520.0) < 4.0, "up on the broken cart, past the pit %s" % w.global_position)
	await press("interact")
	check(cart.back and not ladder.back, "the cart goes back, and the ladder comes home to today")
	await frames(140)
	check(absf(w.global_position.x - 1235.0) < 30.0 and absf(w.global_position.y - 520.0) < 4.0, "the cart carried him back over the pit with it %s" % w.global_position)
	await leap_to(1312)
	check(PM.has(B, "items", "yesterday_page"), "from it, the window's ledge and the hidden page %s" % w.global_position)
	await leap_to(1235)
	check(absf(w.global_position.y - 520.0) < 4.0, "and back on it %s" % w.global_position)
	await press("interact")
	check(plank.back and not cart.back, "from the cart the boards are in reach: they lean where they leaned")
	await frames(140)
	check(absf(w.global_position.x - 1600.0) < 30.0, "and the cart going home bears him over the pit again %s" % w.global_position)
	await walk(1960)
	check(solved("dust") and absf(w.global_position.y - 350.0) < 6.0, "up the plank to the high street %s" % w.global_position)

	# 3. the house of the letter
	var house: Node = W.get_node("House")
	await walk(2450)
	await frames(30)
	await press("interact")
	await frames(10)
	await talk_through()
	check(W.get_node("House")._letter_read, "the letter is read before its writer wrote it")
	check(house.LETTER.size() == 6 and house.LETTER.filter(func(k): return k in house.ORDER) == house.ORDER, "the mantel's order is the letter's own, less the two that leaked in")
	for pair in [[2835.0, 2920.0], [2625.0, 3000.0], [3225.0, 3080.0], [2695.0, 3160.0]]:
		await touch_at(pair[0])
		check(house.carried != "", "picked up %s" % house.carried)
		await touch_at(pair[1])
	check(house.is_solved(), "the mantel stands as the letter tells it: %s" % [house.slot])
	await talk_through()
	await walk(3360)
	check(w.global_position.x > 3320.0, "the back door lets him through")

	# 4. yesterday's market: his trace holds the light plate, ink holds over the pit, the crate is rewound
	if not "time_stop" in PM.abilities:
		PM.abilities.append("time_stop")
	var m: Node = W.get_node("Market")
	var o: Vector2 = m.global_position
	m._rewind()
	await frames(200)
	check(m.crate_u == 0.0 and m._crate_touch.enabled, "with the shutter up the crate slides back into the pit, to be tried again")
	await walk(o.x + 170.0)
	await walk(o.x + m.PLATE_C.x)
	check(m.plate_c_pressed(), "a plate by the pit's edge")
	await until(func(): return m.bars >= 1.0, 60)
	check(m.bars >= 1.0, "sinks the shutter in the crate's way")
	await frames(180)
	await walk(o.x + m.PLATE_A.x)
	await frames(70)
	check(not m.plate_a_pressed() and m._press_a > 0.2, "the gate's plate gives a little under him, and no more: it waits for his trace")
	check(not m.take.is_empty() and m.prints.size() > 2, "his footprints keep the walk, with both the places he stood")
	await walk(o.x + 170.0)
	check(m.bars == 0.0, "the shutter stands again when he leaves")
	await press("interact")
	await walk(o.x + 300.0)
	await until(func(): return m.echo_t > 0.5 and m.plate_c_pressed() and m.bars >= 1.0, 900)
	check(m.bars >= 1.0, "his trace from yesterday goes to the pit's plate first and keeps the shutter down")
	check(m.lift == 0.0, "one plate is not enough")
	await walk(o.x + m.PIT_X.x - 14.0)
	await press("time_stop")
	check(not root.get_node("AbilityManager").time_runs(), "time held at the pit's edge")
	for step in 4:
		if w.global_position.x > o.x + m.PIT_X.y + 4.0:
			break
		Input.action_press("move_right")
		Input.action_press("jump")
		await until(func(): return not w.is_on_floor(), 30)
		await until(func(): return w.velocity.y > 60.0, 90)
		Input.action_release("jump")
		if w.global_position.x < o.x + m.PIT_X.y + 4.0:
			Input.action_press("move_down")
			await press("attack")
			Input.action_release("move_down")
		await until(func(): return w.is_on_floor(), 90)
		Input.action_release("move_right")
		await frames(2)
	check(w.global_position.x > o.x + m.PIT_X.y and w.global_position.y < o.y + 10.0, "a way of ink over the pit, kept wet while time stands")
	await walk(o.x + m.PLATE_B.x)
	await frames(20)
	check(not m.plate_b_pressed() and m.lift < 0.1, "the heavy plate does not go down for a person")
	await walk(o.x + 915.0)
	await press("interact")
	await until(func(): return m.crate_u >= 1.0, 400)
	check(m.plate_b_pressed(), "the crate goes back up the way it fell, onto the heavy plate")
	await until(func(): return m.plate_a_pressed(), 1500)
	check(m.plate_a_pressed(), "and his trace, its first errand done, has gone back to hold the gate's plate")
	await until(func(): return m.lift > 0.6, 300)
	await walk(o.x + 915.0)
	await hop(o.x + 1075.0)
	await walk(4560)
	check(w.global_position.x > 4500.0 and m.is_solved(), "both plates down: the gate lets him on")

	# 5. the corridor of traces: one person's walk, followed past three walls
	var c: Node = W.get_node("Corridor")
	var cx: float = c.global_position.x
	await walk(cx + 520.0)
	await press("interact")
	await frames(30)
	check(w.global_position.x < cx + 60.0, "the wet trail was a memory from elsewhere: back to the start")
	await talk_through()
	await walk(cx + 280.0)
	await leap_to(cx + 365.0)
	check(absf(w.global_position.y - 510.0) < 4.0, "up on the first ledge %s" % w.global_position)
	await walk(cx + 520.0)
	await press("interact")
	await frames(20)
	check(w.global_position.x < cx + 60.0, "the cane on the wrong side is another man's walk")
	await walk(cx + 280.0)
	await leap_to(cx + 350.0)
	await leap_to(cx + 430.0)
	check(absf(w.global_position.y - 420.0) < 4.0, "up on the second ledge %s" % w.global_position)
	await walk(cx + 520.0)
	await press("interact")
	await frames(20)
	check(c.section() == 1, "his own walk goes through the first wall %s" % w.global_position)
	await walk(cx + 890.0)
	await press("interact")
	await frames(20)
	check(c.section() == 2, "carrying the box, deep steps and no cane: through the second %s" % w.global_position)
	await walk(cx + 1020.0)
	await leap_to(cx + 1105.0)
	await walk(cx + 1259.0)
	await press("interact")
	await frames(20)
	check(W.get_node("WallGate").back, "the dust remembers a doorway in the last wall")
	await press("interact")
	await frames(20)
	check(c.section() == 3 and not c.is_solved(), "and through it %s" % w.global_position)

	# his own steps, left before he walked them
	var o2: Node = W.get_node("OwnSteps")
	var ox: float = o2.global_position.x
	await walk(ox + 200.0)
	await frames(10)
	check(o2.leg == 0 and w.global_position.x < ox + 176.0, "a foot where no print is: back to the first step %s" % w.global_position)
	await walk(ox + 138.0)
	await leap_to(ox + 260.0)
	check(o2.leg == 1, "over the gap in the prints %s" % w.global_position)
	await walk(ox + 482.0, 600)
	await walk(ox + 436.0)
	await leap_to(ox + 380.0)
	check(o2.leg == 0, "he stood there a while; leaving that out is another walk")
	await walk(ox + 138.0)
	await leap_to(ox + 260.0)
	await walk(ox + 482.0)
	await frames(60)
	await walk(ox + 436.0)
	check(o2.leg == 2 and o2.done, "stood, and turned back %s" % w.global_position)
	await leap_to(ox + 380.0)
	check(o2.leg == 3, "up on the ledge %s" % w.global_position)
	await walk(ox + 332.0)
	await walk(ox + 385.0)
	await leap_to(ox + 520.0)
	check(o2.leg == 5, "across to the other ledge %s" % w.global_position)
	await walk(ox + 583.0)
	await walk(ox + 660.0)
	await frames(50)
	check(c.is_solved(), "the walk and its trace are one: the door stands open %s" % w.global_position)
	await walk(ox + 760.0)
	check(w.global_position.x > ox + 730.0, "and he goes through it %s" % w.global_position)

	# 6. the room of cracks: out over the cracked tiles, the key, and back over what he left standing
	var r: Node = W.get_node("Cracks")
	var rx: float = r.global_position.x
	var tx := func(i: int) -> float: return rx + r.START + (i + 0.5) * r.TILE
	# the greedy way: every tile in turn
	await walk(tx.call(0), 300)
	check(r.under(w) == 0 and not r.fallen[0], "a cracked tile bears him %s" % w.global_position)
	await walk(tx.call(1))
	check(r.fallen[0], "and falls behind him")
	await walk(tx.call(3))
	await walk(tx.call(4) + 10.0)
	await frames(40)
	check(w.global_position.x < rx + 190.0 and not r.fallen[0] and r.fallen[4], "over the edge: the room goes back to how it stood %s" % w.global_position)
	# the way that leaves a way back
	await walk(rx + 188.0)
	await hop(tx.call(1))
	check(r.under(w) == 1 and not r.fallen[0], "over the first onto the sand-cracked one %s" % w.global_position)
	await walk(tx.call(2) + 16.0)
	check(r._aimed == 4, "from the tile's edge he looks to the second one on: %d" % r._aimed)
	await press("interact")
	await frames(34)
	check(r.held == 4 and not r.fallen[4], "one fallen tile stands as yesterday")
	await hop(tx.call(4))
	await walk(tx.call(5))
	check(r.under(w) == 5 and not r.fallen[3], "tile 3 left whole for the way back %s" % w.global_position)
	await press("interact")
	await frames(34)
	check(r.held == 6 and r.fallen[4], "sending another back, the first falls again")
	await walk(tx.call(6) + 16.0)
	await hop(tx.call(8))
	await walk(rx + 900.0)
	check(r.has_key and not r.fallen[7] and not r.fallen[3], "the key, with a way back left standing %s" % w.global_position)
	await walk(tx.call(9) - 16.0)
	await hop(tx.call(7))
	check(r.under(w) == 7, "back over the gap %s" % w.global_position)
	await walk(tx.call(7) - 16.0)
	check(r._aimed == 5, "looking back to the second one on: %d" % r._aimed)
	await press("interact")
	await frames(34)
	await hop(tx.call(5))
	await walk(tx.call(5) - 16.0)
	await hop(tx.call(3))
	await walk(tx.call(3) - 16.0)
	await hop(tx.call(1))
	await walk(rx + r.LOCK_X)
	check(not r.is_solved(), "not before the lock is turned %s" % w.global_position)
	await press("interact")
	await frames(34)
	check(r.is_solved() and not r.fallen.has(true), "the key turns, and every tile stands for good")
	await walk(rx + 900.0)
	await frames(60)
	check(r._gone, "at the far end the floor's own crack gives way")
	await walk(7450)
	await frames(60)
	check(w.global_position.y > 880.0, "down into the passage %s" % w.global_position)
	await walk(7820)
	await leap_to(7880)
	await leap_to(7970)
	await leap_to(8060)
	await leap_to(8150)
	check(w.global_position.x > 8090.0 and absf(w.global_position.y - 600.0) < 4.0, "up the shaft to the record room %s" % w.global_position)

	# 7. the record: the key in two halves, each hung in the light that lands it on the plate
	var rec: Node = W.get_node("Record")
	var spot := func(i: int) -> float: return 8090.0 + rec.SPOTS[i].x
	await touch_at(8740)
	check(W.get_node("Key").back and rec.piece_at(6) == "" and rec.piece_at(7) == "stray", "the key whole again as yesterday: the third piece was never part of it")
	await frames(80)
	check(not rec.open, "but by the sun alone its shadow hangs small and low")
	await touch_at(8280)
	check(W.get_node("Candle").back and not W.get_node("Key").back and rec.piece_at(6) == "bow", "the candle burns, and the key is broken again: one thing at a time")
	await touch_at(spot.call(6))
	check(rec.piece_at(-1) == "bow", "the bow in his hand")
	await touch_at(spot.call(4))
	check(rec.piece_at(4) == "bow" and not rec.fits("bow"), "on the last peg the sun lands it in place, but too small")
	await press("interact")
	await touch_at(spot.call(2))
	check(rec.fits("bow"), "nearer the flame its shadow fills the outline")
	await touch_at(spot.call(7))
	await touch_at(spot.call(3))
	await frames(80)
	check(rec.piece_at(3) == "stray" and not rec.open, "the stray piece's shadow has teeth the lock does not know")
	await touch_at(8205)
	check(W.get_node("Ledgers").back and not W.get_node("Candle").back, "the ledgers piled as yesterday, and the candle out")
	await leap_to(8205)
	check(w.global_position.y < 510.0, "up on the pile %s" % w.global_position)
	await leap_to(8130)
	check(w.global_position.y < 415.0, "up on the shelf %s" % w.global_position)
	await walk(8122)
	await press("interact")
	await frames(10)
	check(rec.piece_at(-1) == "bit", "the true bit in his hand")
	await walk(8180)
	await frames(30)
	await touch_at(spot.call(3))
	check(rec.piece_at(3) == "bit" and rec.piece_at(-1) == "stray" and not rec.open, "changed for the stray one, and the bow waits for its light")
	await touch_at(8280)
	await frames(90)
	check(rec.open, "the candle burning again: two shadows, one key, and the lock turns")
	await walk(8830)
	await frames(80)
	await press("interact")
	await frames(10)
	await talk_through()
	check(PM.book(B).completed and solved("record"), "the record ends the book")
	await walk(8910)
	check(W.get_node("LastExit").enabled, "the way out is there")
	var all_ok := true
	for i in W.PLACES.size():
		all_ok = all_ok and W.solved(i)
	check(all_ok, "all seven places settled")

	# coming back: everything stays as it was left
	await enter()
	check(W.get_node("Door").back and W.get_node("Plank").back and W.get_node("Ladder").back, "the door, the ladder and the plank stay as yesterday")
	check(W.get_node("House").lift == 1.0 and W.get_node("Market").lift == 1.0 and W.get_node("Record").open, "the doors and the case stay open")
	print("GAMETIME %.1f s" % (Engine.get_physics_frames() / 60.0))
	print("RESULT passed=%d failed=%d" % [passed, failed])
	quit(1 if failed > 0 else 0)
