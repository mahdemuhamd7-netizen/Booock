extends "res://tests/demo_books.gd"
## Records a walk through the new library: the first wing's seal falling, its three books on their
## lecterns, the climb up the round hall past the sealed doors to the dome, and (for the recording
## only) the second wing opening once the first wing's books are marked finished.
## xvfb-run godot --path . --write-movie out.avi --fixed-fps 60 -- --demo-library

func jump_hold(on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 6
	e.position = touch().button_center("jump")
	e.pressed = on
	Input.parse_input_event(e)

## Walk up close, jump and steer onto the top of r, as the tests do.
func hop(r: Rect2) -> void:
	var dir := signf(r.get_center().x - w().global_position.x)
	var near_edge := r.position.x if dir > 0.0 else r.end.x
	var inside := w().global_position.x > r.position.x and w().global_position.x < r.end.x
	if not inside:
		stick(Vector2(dir, 0))
		for i in 120:
			if (near_edge - w().global_position.x) * dir < 70.0 or not w().is_on_floor():
				break
			await get_tree().physics_frame
	jump_hold(true)
	var left := false
	for i in 90:
		var dx: float = r.get_center().x - w().global_position.x
		if dx > 10.0:
			stick(Vector2.RIGHT)
		elif dx < -10.0:
			stick(Vector2.LEFT)
		else:
			stick_off()
		await get_tree().physics_frame
		if not w().is_on_floor():
			left = true
		elif left:
			break
	jump_hold(false)
	stick_off()
	await wait(10)

## A running jump from x_from that clears everything up to x_to.
func jump_over(x_from: float, x_to: float) -> void:
	var dir := signf(x_to - x_from)
	stick(Vector2(dir, 0))
	await until(func(): return (w().global_position.x - x_from) * dir >= 0.0, 160)
	jump_hold(true)
	await until(func(): return (w().global_position.x - x_to) * dir >= 0.0, 120)
	jump_hold(false)
	await until(func(): return w().is_on_floor(), 120)
	stick_off()

func note(what: String) -> void:
	print("demo: %s at %s frame %d" % [what, w().global_position, Engine.get_physics_frames()])

func read_book(book: Node2D) -> void:
	note("to book " + book.name)
	await run_to(book.global_position.x + (8.0 if book.global_position.x > w().global_position.x else -8.0))
	await wait(20)
	if not touch().buttons().has("talk"):
		printerr("demo: no book in reach at %s (book %s)" % [w().global_position, book.global_position])
		return
	await button("talk")
	await wait(110)
	await tap_at(panel_rect_back())
	await wait(40)

func climb(targets: Array) -> void:
	for t in targets:
		await hop(t)
		note("hop %s" % t.position)

func _play() -> void:
	var R := LibraryHeart
	await wait(60)
	# first, to the stone index: the camera lifts to the Astral Index turning above it
	note("astral index")
	await run_to(R.INDEX_X - 210.0)
	await wait(240)
	await button("jump")
	await wait(80)
	await run_to(R.SHELVES[0][0] + 100.0)
	await wait(20)
	# up the left stair of the hall to the upper storey
	var chain: Array = []
	for c in R.CLIMB:
		chain.append(Rect2(R.COLUMNS[c[1]], c[0], R.LEDGE_W, 14))
	var to_upper: Array = []
	for sh in R.SHELVES.slice(0, 2):
		to_upper.append(Rect2(sh[0], sh[2], sh[1] - sh[0], 14))
	for i in 5:
		to_upper.append(chain[i])
	to_upper.append(Rect2(R.HALL_X0, R.LEVELS[1], R.GALLERY_W, 14))
	await run_to(R.SHELVES[0][0] + 100.0)
	await wait(10)
	await climb(to_upper)
	# to the Time wing's door: its seal gives way, and a look inside
	await run_to(R.HALL_X0 + 120.0)
	await wait(130)
	await run_to(R.HALL_X0 - 700.0)
	await wait(40)
	await run_to(R.HALL_X0 + R.GALLERY_W - 70.0)
	await wait(20)
	# on up to the top storey, and across the top bridge to the wall of pages
	var to_top: Array = chain.slice(5)
	to_top.append(Rect2(R.HALL_X0, R.LEVELS[2], R.GALLERY_W, 14))
	await climb(to_top)
	await run_to(R.HALL_X1 - 40.0)
	await wait(90)
	# drop from the bridge down into the hall
	await run_to(R.CENTER_X + 300.0)
	await wait(10)
	stick(Vector2.DOWN)
	await wait(2)
	await button("jump")
	stick_off()
	await until(func(): return w().is_on_floor() and w().global_position.y > 600.0, 300)
	await wait(30)
	# down the well to the archive
	await run_to(R.WELL.get_center().x)
	await wait(20)
	stick(Vector2.DOWN)
	await wait(2)
	await button("jump")
	stick_off()
	await until(func(): return w().is_on_floor() and w().global_position.y > 1100.0, 300)
	note("in the archive")
	await wait(40)
	# along the archive past the Memory Scribe and the Page Merchant, to the lift
	await run_to(5150.0)
	await wait(20)
	if touch().buttons().has("talk"):
		await button("talk")   # call the lift down
	var lift: Node = world().get_node("Room/Lift")
	await until(func(): return not lift.moving and lift.at == 1, 400)
	await run_to(lift.global_position.x)
	await wait(20)
	await button("talk")       # ride down
	await until(func(): return not lift.moving and lift.at == 2, 400)
	note("deep archive")
	await wait(30)
	# past the Lantern Bearer to the Deleted wing's seal
	await run_to(5150.0)
	await wait(40)
	await run_to(5420.0)
	await wait(10)
	if touch().buttons().has("talk"):
		await button("talk")
		await wait(170)
		await tap_at(Vector2(640, 360))
	await wait(60)
	get_tree().quit()
