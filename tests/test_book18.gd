extends SceneTree
## Book 18, the seed of ink: each room walked with the real controls along the way its finder gives, and what
## must not work. ONLY=<hall> walks one, ONLY=rules none.

const B := &"wing6_book3"
const SHOPS := 8
## l r: to the next cell. L R: a hop up to it. u: up by a jump. d: down through the floor. + and a digit: that seed planted. -: the seed taken up. *: on a bud.
const WAYS := ["rrrrr+0r+1ll*lllLR*", "rrr+2rrrr+0llllL*rrrrrrrRLRu*", "+3rr+0rrrrrrRLLL+1ll*lll*rrrrrrrrR*", "rr+1rrrrrrrRLR+3llllllll-+0L+4rrrr*r*rrrrr*", "rrrrrrrrrr+5LRR+4Lll+3rr-+0llll*ll*lll*", "rrrr+5l+1rrrrrr+6lll*llllLLuu*", "rrrrrrrrr+7rRLuL+3r+0ld-+4l*ll*l*ll*", "rrrrrrrrrrr+5lllllll+7rrrrrRRuu+3d-+4ll*lllllll*l*rRuR*"]
const SEVEN := [0, 1, 1, 1, 2, 0, 1]            # the pan of each shard
const TEN := [0, 1, 2, 1, 2, 2, 0, 1, 1, 2]
var passed := 0
var failed := 0
var PM: Node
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

func let_go() -> void:
	for a in ["move_left", "move_right", "move_down", "jump"]:
		Input.action_release(a)

func enter() -> void:
	if W:
		W.queue_free()
		await frames(3)
	W = load("res://worlds/books/ink_seed/ink_seed.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(20)
	await talk()

func talk() -> void:
	var box: Node = W.get_node("UI/DialogueBox")
	for i in 60:
		if not box.is_open():
			break
		box.advance()
		await frames(4)
	await frames(24)

func shop_of(k: int) -> Node2D:
	return W.get_node("Hall%d" % k)

func walk(x: float, near := 6.0) -> bool:
	for i in 700:
		var d := x - w.global_position.x
		if absf(d) < near:
			break
		Input.action_release("move_left" if d > 0 else "move_right")
		Input.action_press("move_right" if d > 0 else "move_left", clampf(absf(d) / 60.0, 0.4, 1.0))
		await physics_frame
	let_go()
	await frames(8)
	return absf(x - w.global_position.x) < 30.0

func put(at: Vector2) -> void:
	w.global_position = at
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(24)
	await talk()

func at(f: Node2D) -> Vector2:
	return w.global_position - f.global_position

func down() -> void:
	Input.action_press("move_down")
	await frames(3)
	await press("jump")
	Input.action_release("move_down")
	await frames(36)

## one move of a way, from the middle of a cell to the middle of the next
func move(f: Node2D, m: String) -> void:
	var c := floori((at(f).x - f.LEFT) / f.CELL)
	var x: float = f.global_position.x + f.LEFT + (c + 0.5) * f.CELL
	match m:
		"l", "r":
			await walk(x + f.CELL * (-1.0 if m == "l" else 1.0))
			await frames(34)
		"L", "R":
			var s := -1.0 if m == "L" else 1.0
			await walk(x + s * 20.0)
			Input.action_press("jump")
			Input.action_press("move_left" if m == "L" else "move_right")
			while (x + s * f.CELL - w.global_position.x) * s > 14.0:
				await physics_frame
			let_go()
			await frames(36)
			await walk(x + s * f.CELL)
		"u":
			await walk(x)
			await press("jump", 40)
			await frames(44)
		"d": await down()
		"-":
			await walk(x)
			await press("interact")
			await frames(44)
		"*":
			await walk(x)
			await frames(30)
		_:
			await walk(x)
			await press("interact")
			await frames(4)
			var pouch: Node = W.pouch
			for i in 9:
				if pouch.laws[pouch.at] == int(m[1]):
					break
				await press("move_right")
			await press("interact")
			await frames(50)

func follow(f: Node2D, moves: Array) -> void:
	for m in moves:
		await move(f, m)
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", at(f).round(), " ", f.planted, " ", f.open)

func moves_of(way: String) -> Array:
	var out := []
	var i := 0
	while i < way.length():
		out.append(way.substr(i, 2) if way[i] == "+" else way[i])
		i += out[-1].length()
	return out

func _run() -> void:
	PM = root.get_node("ProgressManager")
	var only := OS.get_environment("ONLY")
	PM.save_path = "user://test_book18_%s.json" % only
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	await enter()
	if only in ["", "rules"]:
		await _rules()
	for k in SHOPS:
		if only != "" and only != str(k):
			continue
		var f := shop_of(k)
		await put(f.global_position + Vector2(100, -2))
		await walk(f.global_position.x + f.LEFT + 50.0)
		await frames(40)
		check(W.seeds() >= mini(8, k + 2), "room %d: its seed is his" % k)
		var way := moves_of(WAYS[k])
		await follow(f, way.slice(0, -2))
		check(not f.is_solved() and not f._gate.disabled, "room %d: one bud short, the door is shut" % k)
		await follow(f, way.slice(-2))
		check(f.is_solved() and f.open.all(func(o): return o), "room %d: all in bloom, it opens" % k)
		var laid: Array = f.planted.duplicate()
		await frames(40)
		for i in 5:
			if at(f).y < -20.0:
				await down()
		await walk(f.global_position.x + 1580.0)
		await talk()
		check(at(f).x > 1500.0, "room %d: and he goes on" % k)
		await enter()
		f = shop_of(k)
		check(f.is_solved() and f._gate.disabled and f.planted == laid and not laid.is_empty(), "room %d: still so after a new start" % k)
	if only in ["", "side"]:
		await _side()
	if only in ["", "ending"]:
		await _ending()
	if only in ["", "keeper"]:
		await _keeper()
	for k in 4:
		if only in ["", "fight%d" % k]:
			await _fight(k)
	if only in ["", "blows"]:
		await _blows()
	if only in ["", "heart"]:
		await _heart()
	if only == "planted":
		await _planted()
	print("book 18: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

## the laws done here again, on rows of text
func _told(f: Node2D) -> Array:
	var g: Array = []
	for r in 5:
		var s := ""
		for c in 12:
			s += "#" if r > 0 and f.first >> (r * 12 + c) & 1 else "."
		g.append(s)
	var before := g.duplicate()
	for law in f.base + f.planted.map(func(p): return p.y):
		var n := [".".repeat(12)]
		for r in range(1, 5):
			var s := ""
			for c in 12:
				var here: bool = g[r][c] == "#"
				var on := false
				match law:
					0: on = g[r][11 - c] == "#"
					1: on = g[5 - r][c] == "#"
					2: on = here or (c > 0 and g[r][c - 1] == "#")
					3: on = c < 6 and (here or g[r][11 - c] == "#")
					4: on = g[r][(c + 9) % 12] == "#"
					5: on = here or (r > 1 and g[r - 1][c] == "#")
					6: on = here or before[r][c] == "#"
					7: on = r < 4 and g[r + 1][c] == "#"
				s += "#" if on else "."
			n.append(s)
		before = g
		g = n
	return g

func _wrong(f: Node2D) -> int:
	var g := _told(f)
	var bad := 0
	for r in range(1, 5):
		for c in 12:
			var own: bool = Vector2i(c, r) in f.beds or Vector2i(c, r) in f.buds
			bad += 1 if f.is_ledge(Vector2i(c, r)) != (own or g[r][c] == "#") else 0
	return bad

func _rules() -> void:
	var f := shop_of(0)
	check(W.seeds() == 0, "he comes with no seeds")
	await put(f.global_position + Vector2(30, -2))
	await walk(f.global_position.x + 1580.0)
	check(at(f).x < f.gate_x, "no way past the room along the ground")
	check(W.seeds() == 2, "the first two are his as he goes in")
	W.give(8)
	seed(18)
	var bad := 0
	var tried := 0
	for k in SHOPS:
		f = shop_of(k)
		for n in 300:
			var i: int = randi() % f.beds.size()
			var had: Array = f.planted.duplicate()
			var hold: Array = f.held()
			if had.any(func(p): return p.x == i):
				f.use(i)
				bad += 1 if f.planted.size() != had.size() - 1 else 0
			else:
				f.plant(i, hold[randi() % hold.size()])
				bad += 1 if f.planted.size() != had.size() + 1 or not f.held().size() == hold.size() - 1 else 0
				f.plant(i, f.held()[0] if not f.held().is_empty() else 0)       # one to a bed
				bad += 1 if f.planted.size() != had.size() + 1 else 0
			tried += 1
			bad += _wrong(f)
			bad += 1 if f.open.any(func(o): return o) or f.is_solved() else 0
			if n % 60 == 59:
				await frames(2)
				for c: Vector2i in f._floors:
					bad += 1 if f._floors[c].disabled == f.is_ledge(c) else 0
		await put(f.global_position + f._again.position + Vector2(0, -2))
		await press("interact")
		check(f.planted.is_empty() and f.now == _bare(f) and not f.is_solved(), "room %d: begun again, all is as it was" % k)
	check(bad == 0, "the rooms are as the laws make them, in their order (%d plantings, %d wrong)" % [tried, bad])
	# a bud in the dark stays shut, and one in the light opens and shuts again
	f = shop_of(0)
	f._read("row ............\nrow ............\nrow ....#.......\nrow ............\nbed 0 2\nbed 0 3\nbud 0 4\nbud 0 6")
	f._places()
	f._law()
	await put(f.global_position + f.foot(Vector2i(4, 0)) + Vector2(0, -2))
	await frames(40)
	check(not f.open[0], "a bud under a ledge stays shut")
	await walk(f.global_position.x + f.foot(Vector2i(6, 0)).x)
	check(f.open[1], "one in the moon's light opens")
	await walk(f.global_position.x + f.foot(Vector2i(4, 0)).x)
	f.plant(0, 0)
	check(not f.open[1], "and shuts when a seed goes in")
	await frames(50)
	check(f.open[0] and not f.is_solved(), "the ledge gone over to the other side, the first opens")
	# the pouch: a tap shows, a second plants, and beside it nothing is planted
	await walk(f.global_position.x + f.foot(Vector2i(3, 0)).x)
	await press("interact")
	check(W.pouch.visible and w.frozen and not 0 in W.pouch.laws, "the pouch opens with the seeds he still has")
	await _tap(W.pouch.spot_of(3).get_center())
	check(W.pouch.visible and W.pouch.at == 3, "a tap shows what one does")
	var law: int = W.pouch.laws[3]
	await _tap(W.pouch.spot_of(3).get_center())
	await frames(20)
	check(not W.pouch.visible and f.planted.size() == 2 and f.planted[1] == Vector2i(1, law) and not w.frozen, "a second plants it")
	await press("interact")
	await frames(20)
	check(f.planted.size() == 1, "it can be taken up again")
	await press("interact")
	await _tap(Vector2(20, 20))
	await frames(20)
	check(not W.pouch.visible and f.planted.size() == 1 and not w.frozen, "a tap beside it shuts it, and nothing is planted")
	await walk(f.global_position.x - 80.0)
	await frames(4)
	check(f.planted.is_empty() and W.seeds() == 8, "gone from the room, his seeds are with him")

func _bare(f: Node2D) -> int:
	var m: int = f.first
	var before := m
	for k in f.base:
		var n: int = f.under(k, m, before)
		before = m
		m = n
	return m

func _tap(p: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		root.push_input(e, true)
		await frames(3)

func _side() -> void:
	await put(W.get_node("AsideDoor").global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var a: Node2D = W.get_node("Aside")
	check(a.inside() and not W.get_node("AsideOut").is_open(), "the door before the fifth room leads to the shards, and its far door is shut")
	await _shards(a, SEVEN)
	await frames(10)
	await walk(W.get_node("AsideOut").global_position.x)
	await press("interact")
	await frames(20)
	await talk()
	check(absf(w.global_position.x - W.get_node("AsideIn").global_position.x) < 40.0 and not shop_of(4).is_solved(), "and its door comes out past the fifth room")
	var d: Node2D = W.get_node("SealedDoor")
	check(not d.is_open(), "the sealed door waits for its pages")
	for k in [2, 6]:
		var f := shop_of(k)
		f.solve()
		f._stand()
		f._page()
		await put(f.global_position + f.foot(Vector2i(f.page_column, 0)) + Vector2(0, -2))
		for i in 8:
			await press("jump", 24)
			await frames(40)
		check(at(f).y < -360.0, "room %d: once it is joined he climbs to its page" % k)
	check(d.is_open(), "both pages found over the top, it opens")
	await put(d.global_position + Vector2(0, -2))
	await press("interact")
	await frames(20)
	var r: Node2D = W.get_node("SecretRoom")
	check(r.inside(), "and leads to the ten shards")
	await _shards(r, TEN)
	check(await walk(r.global_position.x + r.length - 90.0), "and the way to the page is free")
	await enter()
	check(W.get_node("Aside").is_solved() and W.get_node("SecretRoom").is_solved(), "both stay settled after a new start")

func _shards(a: Node2D, pans: Array) -> void:
	await _touch(a, 0)
	await walk(a.global_position.x + 230.0)
	await press("interact")
	check(a.lies.all(func(p): return p == -1), "begun again, all are out of the pans")
	for i in pans.size():
		check(not a.is_solved(), "before shard %d they are not even" % i)
		for n in pans[i] + 1:
			await _touch(a, i)
	check(a.is_solved() and a.weight(0) == a.weight(1) and a.weight(1) == a.weight(2), "all in, the three weigh the same")

func _touch(a: Node2D, i: int) -> void:
	await walk(a.global_position.x + a.shard_x(i))
	await press("interact")
	await frames(6)

func _ending() -> void:
	var p: Node2D = W.get_node("HeartDoor")
	await put(p.global_position + Vector2(100, -2))
	await walk(p.global_position.x + p.DOOR)
	await frames(3)
	check(W.get_node("Interactor").current == p._door, "at the garden's end stands the way to the heart of the library")
	check(ResourceLoader.exists(p.HEART), "and there is somewhere behind it")
	await walk(W.width - 70.0)
	await frames(3)
	check(W.get_node("Interactor").current == W.get_node("LastExit"), "the way back to the library is beside it")

# --- the Keeper of the Index, and what comes after ------------------------------------------------------------

const ROUNDS := ["+5rrrrrrRuuRrr+1llllllllll-+7rrr*rr*", "rrrrr+5lllLuL+3rrrrr-+4L*rrrrr*", "rrrrrrrr+3lllll+0rrRRR+4l*ll*", "rrr+2LLRR+0rrRL+4rr*rrRRuu*"]

func hall() -> void:
	if W:
		W.queue_free()
		await frames(3)
	W = load("res://worlds/books/index_keeper/index_keeper.tscn").instantiate()
	root.add_child(W)
	w = W.get_node("Wanderer")
	await frames(20)
	await talk()

## each round along its finder's way, his blows held off; then what is saved
func _keeper() -> void:
	await hall()
	var f: Node2D = W.get_node("Hall")
	check(not f.is_solved() and f.held().size() == 7 and f.base == [0], "he lays a law first, and that seed is his")
	await put(f.global_position + Vector2(100, -2))
	await walk(f.global_position.x + 1600.0)
	check(at(f).x < f.gate_x, "no way past him along the ground")
	for k in 4:
		check(f.turn == k and f.planted.is_empty(), "round %d begins bare" % (k + 1))
		f._clock = 9999.0
		await put(f.global_position + Vector2(60, -2))
		await walk(f.global_position.x + 250.0)
		await follow(f, moves_of(ROUNDS[k]))
		if k < 3:
			await frames(110)
	await frames(260)
	await talk()
	check(f.is_solved() and f._gate.disabled and not W.health.visible, "after the fourth he is calm, and the way is open")
	await put(f.global_position + Vector2(1500, -2))
	check(at(f).x > f.gate_x, "and he goes past")
	await hall()
	f = W.get_node("Hall")
	check(f.is_solved() and f._gate.disabled and f.buds.is_empty(), "still so after a new start")
	await enter()
	check(w.global_position.x > W.get_node("HeartDoor").global_position.x, "the book now opens at its last door")

## a round with his blows falling, by a player who sees them gather, gets out of their way, and finds his way again
func _fight(k: int) -> void:
	await hall()
	var f: Node2D = W.get_node("Hall")
	f._begin(k)
	var falls := [0]
	W.health.spent.connect(func(): falls[0] += 1)
	await put(f.global_position + Vector2(60, -2))
	await walk(f.global_position.x + 250.0)
	var want := _cell(f)
	for m in moves_of(ROUNDS[k]):
		if m in ["l", "r", "L", "R", "u", "d"]:
			want = _after(f, want, m)
			continue
		for i in 100:
			if f._rest > 0.0 or f.turn != k:
				break
			if _cell(f) == want:                 # there: planting comes before anything, for it holds the time
				break
			await _clear_of(f, want.x)
			var way := _way(f, _cell(f), want)
			if way == "":
				break
			await move(f, way[0])
		if f._rest > 0.0:
			break
		await move(f, m)
		if OS.get_environment("SAY") != "":
			print("  ", m, " ", at(f).round(), " ", want, " ", f.planted, " ", f.open, " ", W.health.left)
	for i in 60:
		if f._rest > 0.0:
			break
		var shut := range(f.buds.size()).filter(func(j): return not f.open[j])
		if shut.is_empty() or _cell(f) == f.buds[shut[0]]:
			await frames(10)
			continue
		await _clear_of(f, f.buds[shut[0]].x)
		var way := _way(f, _cell(f), f.buds[shut[0]])
		if way != "":
			await move(f, way[0])
		if OS.get_environment("SAY") != "":
			print("  ", way, " ", at(f).round(), " ", snappedf(f._clock, 0.1), " ", W.health.left)
	check(f._rest > 0.0 and falls[0] == 0, "round %d is won at the first try with his blows falling, by getting out of their way: %d of 5 left" % [k + 1, W.health.left])

func _cell(f: Node2D) -> Vector2i:
	return Vector2i(clampi(floori((at(f).x - f.LEFT) / f.CELL), 0, 11), f.storey())

## the cell a move leads to on the ledges as they now are, or the same one if it leads nowhere
func _after(f: Node2D, c: Vector2i, m: String) -> Vector2i:
	var to := c
	match m:
		"l", "r": to.x += 1 if m == "r" else -1
		"L", "R": to += Vector2i(1 if m == "R" else -1, 1)
		"u": to.y += 1
		"d": to.y -= 1
	if to.x < 0 or to.x > 11 or to.y < 0 or (m in ["L", "R", "u"] and not f.is_ledge(to)):
		return c
	while to.y > 0 and not f.is_ledge(to):
		to.y -= 1
	return to

func _way(f: Node2D, from: Vector2i, to: Vector2i) -> String:
	var ways := {from: ""}
	var line := [from]
	while not line.is_empty():
		var c: Vector2i = line.pop_front()
		if c == to:
			return ways[c]
		for m in ["l", "r", "L", "R", "u", "d"]:
			var n := _after(f, c, m)
			if not ways.has(n):
				ways[n] = ways[c] + m
				line.append(n)
	return ""

## waits out what threatens the place he is in: aside on the same storey, the way he was going if he can, else down under the ledge he stood on; over a line by a leap
func _clear_of(f: Node2D, goal: int) -> void:
	var danger := func(b):
		if b.kind == f.DRAWER:
			return b.t < f.FALL + 0.1
		return b.t < f.RUN[f.turn] and b.at - f.storey() in [0, 1]
	while f._clock < 0.25 or f.blows.any(danger):
		var c := _cell(f)
		var falls: Array = f.blows.filter(func(b): return b.kind == f.DRAWER and b.t < f.FALL).map(func(b): return b.at)
		var struck := func(x: int): return x in falls and f.stop(x) >= -f.ROW * c.y - 10.0
		if struck.call(c.x) and w.is_on_floor():
			var ways: Array = range(12).filter(func(x): return not struck.call(x) and range(mini(x, c.x), maxi(x, c.x) + 1).all(func(y): return c.y == 0 or f.is_ledge(Vector2i(y, c.y))))
			ways.sort_custom(func(a, b): return absi(a - c.x) * 20 + absi(a - goal) < absi(b - c.x) * 20 + absi(b - goal))
			if not ways.is_empty() and absi(ways[0] - c.x) <= 2:
				await walk(f.global_position.x + f.LEFT + (ways[0] + 0.5) * f.CELL)
			elif f.blows.any(func(b): return b.kind == f.DRAWER and b.t > -0.55):
				await down()
		await _leap(f)
	while not w.is_on_floor():
		await physics_frame

func _leap(f: Node2D) -> void:
	for b in f.blows:
		if b.kind == f.LINE and b.at == f.storey() and w.is_on_floor() and absf((f.LEFT + 12 * f.CELL - at(f).x) / (12 * f.CELL) * f.RUN[f.turn] - b.t - 0.16) < 0.06:
			await press("jump", 16)
	await physics_frame

func _blows() -> void:
	await hall()
	var f: Node2D = W.get_node("Hall")
	f._read("row ............\nrow ............\nrow ............\nrow ....#.......\nbed 0 0\nbud 0 11")
	f._places()
	f._law()
	f._clock = 9999.0
	var h: Node = W.health
	var cell := func(c: int, r: int): return f.global_position + f.foot(Vector2i(c, r)) + Vector2(0, -2)
	await put(cell.call(6, 0))
	f._send(f.DRAWER, 6)
	await frames(70)
	check(h.left == 5, "a drawer is shown for a second and more before it falls")
	await frames(40)
	check(h.left == 4, "standing still, it strikes")
	await frames(90)
	await put(cell.call(6, 0))
	f._send(f.DRAWER, 6)
	await walk(cell.call(7, 0).x)
	await frames(100)
	check(h.left == 4, "one step aside, it does not")
	await put(cell.call(4, 0))
	f._send(f.DRAWER, 4)
	await frames(120)
	check(h.left == 4, "under a ledge, it does not")
	await put(cell.call(4, 1))
	f._send(f.DRAWER, 4)
	await frames(120)
	check(h.left == 3, "on top of that ledge, it does")
	await frames(90)
	await put(cell.call(6, 0))
	f._send(f.LINE, 0)
	await frames(130)
	check(h.left == 2, "a line strikes who stands on its storey")
	await frames(90)
	await put(cell.call(6, 0))
	f._send(f.LINE, 0)
	while f.blows[0].t < 0.02:
		await physics_frame
	await press("jump", 20)
	await frames(80)
	check(h.left == 2, "leapt, it does not")
	await put(cell.call(4, 1))
	f._send(f.LINE, 0)
	await frames(130)
	check(h.left == 2, "nor on the storey above")
	# nothing moves while the pouch is open
	await put(cell.call(0, 0))
	f._send(f.DRAWER, 0)
	await press("interact")
	await frames(200)
	check(W.pouch.visible and h.left == 2 and f.blows[0].t < -1.0, "the pouch open, all stands still")
	W.pouch.done(-1)
	await frames(200)
	# to the end of his strength, in the third round
	f._begin(2)
	f._clock = 9999.0
	h.left = 1
	var bare: int = range(12).filter(func(c): return f.stop(c) == 0.0)[0]
	await put(cell.call(bare, 0))
	f._send(f.DRAWER, bare)
	await frames(190)
	check(f.turn == 0 and h.left == 5 and at(f).x < f.LEFT and f.planted.is_empty() and f.blows.is_empty(), "his strength gone, it begins again from the first round")
	# left to stand there, every round's blows do come
	for k in 4:
		f._begin(k)
		f._clock = 0.1
		var had: int = f._count
		await put(f.global_position + Vector2(f.LEFT + 550.0, -2))
		await frames(400)
		check(f._count > had and f.turn == k, "round %d: his blows come" % (k + 1))

func _heart() -> void:
	PM.mark(B, "puzzles", "index_keeper")
	await hall()
	var p: Node2D = W.get_node("Places")
	for k in 3:
		await put(p.global_position + Vector2(p.AT[k] - 170.0, -2))
		await walk(p.global_position.x + p.AT[k])
		check(p._spots[k].prompt == "اسمع الثمن", "place %d: its price comes first" % (k + 1))
		await press("interact")
		await talk()
		check(p.asked == k and int(PM.book(B).events.get("ending", 0)) == 0, "place %d: told, and nothing planted yet" % (k + 1))
		await walk(p.global_position.x + p.AT[k] - 170.0)
		check(p.asked == -1, "place %d: he may still go away" % (k + 1))
	for n in [1, 2, 3]:
		PM.set_event(B, "ending", n)
		var e: Node2D = load("res://worlds/books/index_keeper/ending.tscn").instantiate()
		var over := [false]
		root.add_child(e)
		e.ended.connect(func(): over[0] = true)
		await frames(10)
		var said := 0
		for i in 80:
			if over[0]:
				break
			if e.box.is_open():
				e.box.advance()
				said += 1
			await frames(8)
		check(over[0] and e.which == n and said > 14, "ending %d is told to its end" % n)
		e.queue_free()
		await frames(4)
		var lib: Node = load("res://worlds/library_heart/library_heart.tscn").instantiate()
		root.add_child(lib)
		await frames(12)
		var after: Array = lib.get_children().filter(func(c): return c.get_script() and c.get_script().resource_path.ends_with("after_ending.gd"))
		check(after.size() == 1 and after[0].which == n, "ending %d: the heart of the library is changed by it" % n)
		lib.queue_free()
		await frames(4)

## the planting itself, inside the game's own main scene, through to the library and in again
func _planted() -> void:
	PM.mark(B, "puzzles", "index_keeper")
	W.queue_free()
	W = null
	var SM := root.get_node("SceneManager")
	var host := Node.new()
	root.add_child(host)
	SM.set_host(host)
	for n in [3, 1]:
		await SM.goto("res://worlds/books/index_keeper/index_keeper.tscn")
		W = SM.current_world()
		w = W.get_node("Wanderer")
		await frames(30)
		await talk()
		var p: Node2D = W.get_node("Places")
		await put(p.global_position + Vector2(p.AT[n - 1], -2))
		await press("interact")
		await talk()
		await press("interact")
		await frames(120)
		var e: Node = SM.current_world()
		check(e.name == "Ending" and e.which == n and PM.book(B).completed, "planted in place %d, its ending comes and the book is done" % n)
		for i in 120:
			if not is_instance_valid(e) or SM.current_world() != e:
				break
			if e.box.is_open():
				e.box.advance()
			await frames(10)
		await frames(300)
		check(SM.current_world() != null and SM.current_world().get_node_or_null("Keeper") != null, "and after it he is in the heart of the library")
	check(PM.book(B).events.endings.map(func(x): return int(x)) == [3, 1], "both endings are kept")
