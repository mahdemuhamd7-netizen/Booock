extends SceneTree
## The library itself: the round hall on three storeys, six wings around it, eighteen books standing
## in them, the stairs up the hall, and wings opening one after another.
## godot --headless --path . -s tests/test_library.gd

var fails := 0
var passes := 0
var PM: Node
var BM: Node
var LM: Node
var SM: Node
var w: CharacterBody2D
var room: Node

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
		print("PASS ", what)
	else:
		fails += 1
		printerr("FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func put(pos: Vector2) -> void:
	w.global_position = pos
	w.velocity = Vector2.ZERO
	w.reset_physics_interpolation()
	await frames(12)

func press(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(1)

func press_event(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await frames(1)

## Jump from where the Wanderer stands onto the top of `r`, the way a player would: walk up close,
## then jump and steer toward its middle. True if he lands on it.
func hop(r: Rect2) -> bool:
	var dir := signf(r.get_center().x - w.global_position.x)
	var near_edge := r.position.x if dir > 0.0 else r.end.x
	var inside := w.global_position.x > r.position.x and w.global_position.x < r.end.x
	if not inside:
		var key := "move_right" if dir > 0.0 else "move_left"
		Input.action_press(key)
		for i in 120:
			if (near_edge - w.global_position.x) * dir < 70.0 or not w.is_on_floor():
				break
			await physics_frame
	Input.action_press("jump")
	var left := false
	for i in 90:
		var dx: float = r.get_center().x - w.global_position.x
		Input.action_release("move_left")
		Input.action_release("move_right")
		if dx > 10.0:
			Input.action_press("move_right")
		elif dx < -10.0:
			Input.action_press("move_left")
		await physics_frame
		if not w.is_on_floor():
			left = true
		elif left:
			break
	Input.action_release("jump")
	Input.action_release("move_left")
	Input.action_release("move_right")
	await frames(8)
	return w.is_on_floor() and absf(w.global_position.y - r.position.y) < 3.0

func wait_until(cond: Callable, limit := 600) -> bool:
	for i in limit:
		if cond.call():
			return true
		await physics_frame
	return false

func _run() -> void:
	root.get_node("Settings").change("language", "ar")   # the place names are checked in Arabic
	PM = root.get_node("ProgressManager")
	BM = root.get_node("BookManager")
	LM = root.get_node("LibraryManager")
	SM = root.get_node("SceneManager")
	var AM: Node = root.get_node("AbilityManager")
	PM.save_path = "user://test_library_save.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(20)
	var lib: Node = SM.current_world()
	w = lib.get_node("Wanderer")
	room = lib.get_node("Room")
	var R: GDScript = room.get_script()
	var L: GDScript = load("res://resources/library/library_layout.gd")
	var touch: Node = lib.get_node("UI/TouchControls")
	var hud: Node = lib.get_node("UI/HUD")

	# what ties the wings to the index: a vein to every last book, dull until its wing opens
	var life: Node = lib.get_children().filter(func(n: Node) -> bool: return "paths" in n)[0]
	check(life.paths.size() == 6 and life.is_open(1) and range(2, 7).all(func(i: int) -> bool: return not life.is_open(i)), "only the first wing's vein is alight at the start")
	var ends_ok := true
	for id in life.paths:
		var plan: Array = L.WINGS[id]
		ends_ok = ends_ok and absf(life.paths[id][-1].x - (plan[2] + plan[1] * room.wings[id].STATIONS[2][0])) < 1.0 and absf(life.paths[id][-1].y - L.storey_y(plan[0])) < 40.0
	check(ends_ok, "every vein ends under its wing's last book")
	life.wing_opened(2)
	check(life.is_open(2), "a vein lights when its wing opens")
	# the lit pages lead from the index to the next book, whichever it is, by a way that can be walked
	var Way: GDScript = load("res://worlds/library_heart/next_way.gd")
	var books: Array = BM.catalogue_order()
	for k in 18:
		PM.reset()
		for b in books.slice(0, k):
			PM.book(b.id).completed = true
		var lead: Node2D = Way.new()
		lib.add_child(lead)
		var stand: Array = life.get_script().get_script_constant_map().L.STANDS[k % 3]
		var plan: Array = L.WINGS[k / 3 + 1]
		var last: Vector2 = lead.way.get_point_position(lead.way.point_count - 1)
		check(lead.book == books[k] and last.distance_to(Vector2(plan[2] + plan[1] * stand[0], L.storey_y(plan[0]) + stand[1])) < 80.0, "with %d books finished the pages lead to book %d" % [k, k + 1])
		if plan[0] == "upper":
			var on := range(1, 7).all(func(i: int) -> bool: return room.ledges.any(func(r: Rect2) -> bool: return i == 1 or r.grow_individual(10, 110, 10, 0).has_point(lead.way.get_point_position(i))))
			check(on, "book %d: they rise over the ledges themselves" % (k + 1))
		lead.free()
	for b in books:
		PM.book(b.id).completed = true
	check(Way.next_book() == null, "and lead nowhere once all are finished")
	PM.reset()
	var note: Node2D = lib.get_children().filter(func(n: Node) -> bool: return "topic" in n)[0]
	check(note.global_position.distance_to(L.START) < 100.0, "how to walk and jump is pinned up where he starts")
	note.use(w)
	await frames(2)
	check(lib.get_node("UI/DialogueBox").is_open() and note.is_read(), "and can be read there")
	while lib.get_node("UI/DialogueBox").is_open():
		lib.get_node("UI/DialogueBox").advance()
		await frames(2)
	await create_timer(0.4).timeout
	check(not w.frozen, "and lets him go")
	# layout, from the plan's data
	check(room.wings.size() == 6, "six wings around the hall")
	var slots_ok := true
	var wing_books := 0
	var books_inside := true
	for id in room.wings:
		var ws: Node = room.wings[id]
		var wd: Array = L.WINGS[id]
		slots_ok = slots_ok and is_equal_approx(ws.global_position.y, L.storey_y(wd[0])) and ws.dir == wd[1] and is_equal_approx(ws.global_position.x, wd[2]) and ws.wing.id == id
		for b in ws.books:
			wing_books += 1
			books_inside = books_inside and b.data.wing_id == id and ws.contains(b.global_position + Vector2(0, -4))
	check(slots_ok, "each wing stands where the plan puts it: Time and Matter up, Shadows and Dreams on the ground, Memory in the archive, the Deleted wing deep")
	check(wing_books == 18 and books_inside, "the eighteen books stand inside their wings (%d)" % wing_books)
	check(w.global_position.distance_to(L.START) < 4.0, "the Wanderer starts where the plan says")
	var cam: Camera2D = w.get_node("Camera")
	check(cam.limit_top <= int(L.TOP) and cam.limit_bottom >= int(R.DEEP_Y) and cam.limit_right >= int(L.WIDTH), "the camera can follow from the dome to the deep archive")
	await frames(120)
	check(absf(cam.zoom.x - L.ZOOM.hall) < 0.05, "the camera stands back in the great hall (%.2f)" % cam.zoom.x)

	# no dash at the start
	check(not w.dash_unlocked and not touch.buttons().has("dash"), "no dash at the start, and no dash button")
	var x0 := w.global_position.x
	await press("dash")
	await frames(10)
	check(w.state != w.State.DASH and absf(w.global_position.x - x0) < 4.0, "pressing dash does nothing yet")

	# up the hall's left stair to the upper storey, and along to the Time wing's door
	var chain: Array = []
	for c in R.CLIMB:
		chain.append(Rect2(R.COLUMNS[c[1]], c[0], R.LEDGE_W, 14))
	var to_upper: Array = []
	for sh in R.SHELVES.slice(0, 2):
		to_upper.append(Rect2(sh[0], sh[2], sh[1] - sh[0], 14))
	for i in 5:
		to_upper.append(chain[i])
	to_upper.append(Rect2(R.HALL_X0, R.LEVELS[1], R.GALLERY_W, 14))
	await put(Vector2(R.HALL_X0 + 400.0, R.FLOOR_Y - 2.0))
	var reached := 0
	for t in to_upper:
		if not await hop(t):
			printerr("  missed the step at %s, standing at %s" % [t, w.global_position])
			break
		reached += 1
	check(reached == to_upper.size(), "he climbs from the floor to the upper storey (%d of %d steps)" % [reached, to_upper.size()])
	var seal1: Node = room.wings[1].seal
	check(seal1.is_whole() and LM.wing_open(1), "the Time wing is open; its seal waits for him")
	Input.action_press("move_left")
	await wait_until(func(): return w.global_position.x < R.HALL_X0 + 100.0, 240)
	Input.action_release("move_left")
	await frames(140)
	check(seal1.is_gone() and LM.seal_broken(1), "the Time wing's seal breaks as he comes to its door, and is saved")
	Input.action_press("move_left")
	await frames(60)
	Input.action_release("move_left")
	await frames(10)
	check(hud.get_node("Title").text == "جناح الزمن" or w.global_position.x < R.HALL_X0, "and he walks into the Time wing")

	# on up to the top storey
	var to_top: Array = chain.slice(5)
	to_top.append(Rect2(R.HALL_X0, R.LEVELS[2], R.GALLERY_W, 14))
	await put(Vector2(R.HALL_X0 + 540.0, R.LEVELS[1] - 2.0))
	reached = 0
	for t in to_top:
		if not await hop(t):
			printerr("  missed the step at %s, standing at %s" % [t, w.global_position])
			break
		reached += 1
	check(reached == to_top.size() and R.level_of(w.global_position.y) == 2, "and on up to the top gallery (%d of %d)" % [reached, to_top.size()])
	Input.action_press("move_right")
	await wait_until(func(): return w.global_position.x > R.CENTER_X, 400)
	Input.action_release("move_right")
	check(w.is_on_floor() and R.level_of(w.global_position.y) == 2, "the top bridge carries him across the hall")

	# the hidden reading room: a wall of pages only a dash breaks
	var wall: Node = room.get_node("DashWall")
	await put(Vector2(wall.global_position.x - 120.0, R.LEVELS[2] - 2.0))
	Input.action_press("move_right")
	await frames(60)
	Input.action_release("move_right")
	check(not wall.broken and w.global_position.x < wall.global_position.x, "walking into the wall of pages does nothing")
	for b in BM.wing(4).books:
		pass
	PM.book(L.DASH_FROM_BOOK).completed = true
	AM.refresh()
	await frames(2)
	check(AM.has(&"dash") and w.dash_unlocked and touch.buttons().has("dash"), "finishing the Matter wing's book earns the dash, and its button appears")
	await put(Vector2(wall.global_position.x - 80.0, R.LEVELS[2] - 2.0))
	Input.action_press("move_right")
	await frames(2)
	await press("dash")
	await frames(30)
	Input.action_release("move_right")
	check(wall.broken and LM.found("top_reading_room"), "a dash breaks through into the hidden reading room")
	Input.action_press("move_right")
	await frames(40)
	Input.action_release("move_right")
	check(w.global_position.x > wall.global_position.x + 30.0, "and he walks in")

	# down the well to the archive, and back up its stair
	await put(Vector2(R.WELL.get_center().x, R.FLOOR_Y - 2.0))
	check(w.is_on_floor(), "the landing over the well holds him")
	Input.action_press("move_down")
	await frames(2)
	await press("jump")
	Input.action_release("move_down")
	await frames(40)
	check(w.global_position.y > R.FLOOR_Y + 30.0, "down and jump drops through the landing into the well")
	await put(Vector2(R.WELL_COLUMNS[1] + 50.0, R.LOWER_Y - 2.0))
	var up: Array = []
	for c in R.WELL_CLIMB:
		up.append(Rect2(R.WELL_COLUMNS[c[1]], c[0], R.WELL_LEDGE_W, 14))
	up.append(Rect2(R.WELL.end.x, R.FLOOR_Y, 200, 14))
	reached = 0
	for t in up:
		if not await hop(t):
			printerr("  missed the step at %s, standing at %s" % [t, w.global_position])
			break
		reached += 1
	check(reached == up.size(), "the well's stair climbs back to the ground floor (%d of %d)" % [reached, up.size()])

	# the archive hall and its name
	await put(Vector2(3700.0, R.LOWER_Y - 2.0))
	await frames(240)
	check(hud.get_node("Title").text == "قاعة الأرشيف", "the archive hall is named")

	# the lift: ground, archive, deep archive
	var lift: Node = room.get_node("Lift")
	await put(Vector2(lift.global_position.x, R.FLOOR_Y - 2.0))
	await frames(4)
	var interactor: Node = lib.get_node("Interactor")
	check(interactor.current != null and interactor.current.prompt == "انزل", "standing on the lift offers to go down")
	await press("interact")
	await wait_until(func(): return not lift.moving, 600)
	await frames(10)
	check(lift.at == 1 and absf(w.global_position.y - R.LOWER_Y) < 4.0, "the lift carries him down to the archive")
	await press("interact")
	await wait_until(func(): return not lift.moving, 600)
	await frames(10)
	check(lift.at == 2 and absf(w.global_position.y - R.DEEP_Y) < 4.0, "and on to the deep archive")
	await frames(240)
	check(hud.get_node("Title").text == "الأرشيف العميق", "the deep archive is named")
	check(interactor.current != null and interactor.current.prompt == "اصعد", "at the bottom it offers to go up")
	await press("interact")
	await wait_until(func(): return not lift.moving, 600)
	await press("interact")
	await wait_until(func(): return not lift.moving, 600)
	await frames(10)
	check(lift.at == 0 and absf(w.global_position.y - R.FLOOR_Y) < 4.0, "and back up to the ground floor")

	# the cracked floor gives way to a downward slash
	var crack: Node = room.get_node("CrackedFloor")
	await put(Vector2(crack.global_position.x + 50.0, R.FLOOR_Y - 2.0))
	check(w.is_on_floor() and not crack.broken, "the cracked floor holds when walked on")
	Input.action_press("jump")
	await frames(14)
	Input.action_release("jump")
	await wait_until(func(): return w.velocity.y > 0.0 and w.global_position.y > R.FLOOR_Y - 60.0, 90)
	Input.action_press("move_down")
	await press("attack")
	Input.action_release("move_down")
	await frames(40)
	check(crack.broken and LM.found("fallen_floor"), "a downward slash breaks it open (at %s, state %s, aim %s)" % [w.global_position, w.state, w.attack_aim])
	await frames(80)
	check(w.global_position.y > R.FLOOR_Y + 300.0, "and he drops into the archive")

	# the false bookcase past the test shelf
	var niche: Node = room.get_node("BehindIndex")
	await put(Vector2(niche.global_position.x + 90.0, R.FLOOR_Y - 2.0))
	await frames(10)
	check(LM.found("behind_index"), "walking into the false bookcase finds the hidden niche")

	# wing two stays shut until wing one is finished
	var seal2: Node = room.wings[2].seal
	check(not LM.wing_open(2) and not BM.is_open(BM.wing(2).books[0]), "the Shadows wing and its books are sealed")
	# no way over a whole seal: from every height on the hall side, running and jumping at it,
	# he never gets past it (there used to be an open gap between the seal's top and the ceiling)
	var over := []
	for id in [2, 3, 4, 5, 6]:
		var wsec: Node = room.wings[id]
		var sl: Node = wsec.seal
		if not sl.is_whole():
			continue
		var dir: float = signf(wsec.x_of(1.0))
		var floor_y: float = sl.global_position.y
		for spot in [[25.0, 360.0], [25.0, 470.0], [70.0, 400.0], [70.0, 500.0], [150.0, 40.0], [150.0, 300.0], [300.0, 480.0]]:
			var h: float = spot[1]
			await put(Vector2(sl.global_position.x - dir * spot[0], floor_y - h))
			var key := "move_left" if dir < 0.0 else "move_right"
			Input.action_press(key)
			for k in 4:
				Input.action_press("jump")
				await frames(14)
				Input.action_release("jump")
				await frames(10)
			Input.action_release(key)
			if (w.global_position.x - sl.global_position.x) * dir > 0.0:
				over.append("%d from %d,%d" % [id, int(spot[0]), int(h)])
	check(over.is_empty(), "no whole seal can be jumped over from any height %s" % [over])
	await put(Vector2(seal2.global_position.x + 120.0, R.FLOOR_Y - 2.0))
	Input.action_press("move_left")
	await frames(70)
	Input.action_release("move_left")
	check(w.global_position.x > seal2.global_position.x + 10.0 and seal2.is_whole(), "a sealed door stops him")
	await frames(4)
	check(interactor.current == seal2, "standing at the seal offers to read it")
	await press("interact")
	await frames(10)
	var dialogue: Node = lib.get_node("UI/DialogueBox")
	check(dialogue.visible and seal2.text().contains("جناح الزمن"), "reading it says the Time wing opens it")
	for i in 12:
		await press_event("interact")
		await frames(20)
		if not dialogue.visible:
			break
	await frames(30)
	for b in BM.wing(1).books:
		PM.book(b.id).completed = true
	check(LM.wing_complete(1) and LM.wing_open(2) and not LM.wing_open(3), "finishing the Time wing opens the Shadows wing, and only that")
	await frames(140)
	check(seal2.is_gone(), "the Shadows seal breaks with the Wanderer beside it")
	Input.action_press("move_left")
	await frames(60)
	Input.action_release("move_left")
	check(w.global_position.x < seal2.global_position.x - 40.0, "and he walks into the Shadows wing")
	await frames(240)
	check(hud.get_node("Title").text == "جناح الظلال", "the title names the Shadows wing")
	check(absf(cam.zoom.x - L.ZOOM.wing) < 0.05, "the camera comes in close in a wing (%.2f)" % cam.zoom.x)
	await put(Vector2(6800.0, R.DEEP_Y - 2.0))
	await frames(240)
	check(hud.get_node("Title").text == "الجناح المحذوف", "the Deleted wing keeps its own name, deep down")

	# no way over a seal: from floor to ceiling every sealed wing is shut, and a jump off the well's ledges is stopped
	var space := w.get_world_2d().direct_space_state
	for id in [3, 4, 5, 6]:
		var wd: Array = L.WINGS[id]
		var floor_y: float = L.storey_y(wd[0])
		var open_at := []
		for h in range(10, 511, 20):
			var from := Vector2(wd[2] - wd[1] * 45.0, floor_y - h)
			if space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(wd[1] * 130.0, 0), 1)).is_empty():
				open_at.append(h)
		check(open_at.is_empty(), "wing %d is shut above its seal too %s" % [id, open_at])
	await put(Vector2(3150.0, 758.0))
	Input.action_press("move_left")
	for i in 60:
		if w.global_position.x < 3075.0:
			break
		await physics_frame
	Input.action_press("jump")
	await frames(90)
	Input.action_release("jump")
	Input.action_release("move_left")
	check(w.global_position.x > room.wings[3].seal.global_position.x, "jumping off the well's ledge does not carry him over the Memory seal (x %.0f)" % w.global_position.x)

	var People: GDScript = load("res://characters/people/library_person.gd")   # by path: the class uses autoloads, which are not there yet when this script compiles
	# the library's people: a greeting when he comes near, and every act ends back in the habit
	var scribe: Node2D = lib.get_node("Room/MemoryScribe")
	await put(Vector2(scribe.global_position.x + 600.0, R.LOWER_Y - 2.0))
	await put(Vector2(scribe.global_position.x + 90.0, R.LOWER_Y - 2.0))
	check(scribe.act == "greet" and scribe.facing == 1, "the Memory Scribe turns and greets him")
	for id in ["MemoryScribe", "PageMerchant", "LanternBearer"]:
		var p: Node2D = lib.get_node("Room/" + id)
		var ended := true
		for what in People.ACTS[p.kind]:
			p.play(what)
			for i in int(p.length(what) * 60.0) + 20:
				await physics_frame
				if p.act == "":
					break
			ended = ended and p.act == ""
		check(ended, id + " finishes each act and goes back to the habit")

	# left alone they stroll, and never out of their own stretch
	await put(Vector2(4200.0, R.FLOOR_Y - 2.0))
	for id in L.ROAM:
		var p: Node2D = lib.get_node("Room/" + String(id).to_pascal_case())
		var from := p.position.x
		p.play("")
		p._stroll()
		await frames(400)
		var home: float = L.PEOPLE[id][1]
		check(absf(p.position.x - from) > 20.0 and p.position.x >= home + L.ROAM[id].x - 0.5 and p.position.x <= home + L.ROAM[id].y + 0.5, "%s walks within its own place (%.0f to %.0f)" % [p.name, from, p.position.x])

	# every place has its own air to hear and to see, and the effects run and clear away
	var sound: Node = root.get_node("Sound")
	for id in ["hall", "archive", "deep", "wing1", "wing2", "wing3", "wing4", "wing5", "wing6"]:
		check(sound._airs.has(id) and AreaAir.PLACES.has(id), id + " has a sound and an air of its own")
	await put(Vector2(3800.0, R.LOWER_Y - 2.0))
	check(sound.place == "archive" and lib.get_node("Air").place == "archive", "going down to the archive changes both")
	for id in People.HEARD:
		for what in People.HEARD[id]:
			check(sound.has(People.HEARD[id][what]), "%s has a sound for '%s'" % [id, what])
	for id in ["step_stone", "step_wood", "jump", "land", "land_hard", "skid", "dash", "slash", "pogo", "lever", "gate", "pickup", "secret",
			"lift_loop", "lift_stop", "seal_crack", "seal_break", "floor_break", "pages_burst", "page", "ink", "panel_open", "panel_close", "book_open", "book_shut", "reveal"]:
		check(sound.has(id), "there is a sound file for " + id)
	var fx := Fx.new()   # one of its own: the library's keeps catching sparks from candles
	lib.add_child(fx)
	# what falls comes to rest on the floor, on a ledge too, and never sinks through
	for spot in [Vector2(3800.0, R.LOWER_Y), Vector2(L.PEOPLE.page_merchant[1] - 200.0, R.LEVELS[1])]:
		fx.shards(Rect2(spot + Vector2(-10, -60), Vector2(20, 10)), 12, Color.GRAY, Vector2.ZERO)
		for i in 8:
			fx.drop(spot + Vector2(0, -50), Vector2(randf_range(-80, 80), 0), Color.BLACK)
		var lowest := -INF
		for i in 40:
			await physics_frame
			for p in fx._p:
				lowest = maxf(lowest, p[0].y)
		var lying: int = fx._p.filter(func(p): return p[10]).size()
		check(absf(lowest - spot.y) < 1.5 and lying > 0, "chips and ink land on the floor at y %.0f (lowest %.1f, %d lying)" % [spot.y, lowest, lying])
		await frames(100)
	for zone in ["hall", "archive", "deep", "wing1", "wing2", "wing3", "wing4", "wing5", "wing6"]:
		check(room.space_of(zone).has_area(), "the open space of " + zone + " is known")
	fx.sparks(w.global_position, Vector2.UP, 20)
	fx.shards(Rect2(w.global_position, Vector2(20, 20)), 20, Color.GRAY)
	fx.letters(w.global_position, 10)
	fx.motes(w.global_position, 10)
	fx.ring(w.global_position, 40.0)
	fx.flash(w.global_position, 40.0)
	fx.shake(10.0)
	check(fx.count() >= 62, "bursts of every kind appear")
	await frames(200)
	check(fx.count() == 0 and fx._shaken == Vector2.ZERO, "then clear, and the camera comes back to rest (%d left)" % fx.count())

	# what was found and earned is kept
	PM.save_game()
	PM.load_game()
	check(LM.seal_broken(1) and LM.seal_broken(2) and not LM.seal_broken(3), "broken seals are kept in the save")
	check(LM.found("top_reading_room") and LM.found("fallen_floor") and LM.found("behind_index") and AM.has(&"dash"), "hidden places found and the dash are kept in the save")

	print("\n%d passed, %d failed" % [passes, fails])
	quit(1 if fails > 0 else 0)
