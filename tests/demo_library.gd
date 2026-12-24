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

func _play() -> void:
	var R := LibraryHeart
	await wait(90)
	# out of the heart toward the Time wing: its seal gives way
	await run_to(R.HALL_X0 + 120.0)
	await wait(130)
	var wing1: Node = world().get_node("Room/Wing1")
	await read_book(wing1.get_node("Book1"))
	# up the stair of bookcases to the gallery, to the second book
	for s in WingSection.STEPS:
		await hop(Rect2(wing1.global_position.x - s[1], wing1.global_position.y + s[2], s[1] - s[0], 12))
	var g := WingSection.GALLERY
	await hop(Rect2(wing1.global_position.x - g[1], wing1.global_position.y + g[2], g[1] - g[0], 14))
	await read_book(wing1.get_node("Book2"))
	# down and over the low case to the third book under the round window
	await run_to(wing1.global_position.x - 1780.0)
	await until(func(): return w().is_on_floor(), 120)
	await jump_over(wing1.global_position.x - 1830.0, wing1.global_position.x - 2060.0)
	note("over the low case")
	await read_book(wing1.get_node("Book3"))
	await wait(30)
	# back to the heart and up its stairs, past the sealed doors, to the dome
	await run_to(wing1.global_position.x - 2100.0)
	await jump_over(wing1.global_position.x - 2050.0, wing1.global_position.x - 1860.0)
	await run_to(R.SHELVES[0][0] - 60.0)
	var targets: Array = []
	for s in R.SHELVES.slice(0, 2):
		targets.append(Rect2(s[0], s[2], s[1] - s[0], 14))
	var chain: Array = []
	for c in R.CLIMB:
		chain.append(Rect2(R.COLUMNS[c[1]], c[0], R.LEDGE_W, 14))
	for i in 5:
		targets.append(chain[i])
	targets.append(Rect2(R.HALL_X0, R.LEVELS[1], R.GALLERY_W, 14))
	for t in targets:
		await hop(t)
		note("hop %s" % t.position)
	# the Memory wing's door: read its seal
	await run_to(R.HALL_X0 + 5.0)
	await wait(10)
	var inter: Node = world().get_node("Interactor")
	note("at the Memory seal, offered: %s" % [inter.current])
	await button("talk")
	await wait(150)
	await tap_at(Vector2(640, 360))
	await wait(30)
	await run_to(R.HALL_X0 + R.GALLERY_W - 70.0)
	await wait(20)
	for i in range(5, chain.size()):
		await hop(chain[i])
		note("hop %s" % chain[i].position)
	await hop(Rect2(R.HALL_X0, R.LEVELS[2], R.GALLERY_W, 14))
	await run_to(R.HALL_X0 + 560.0)
	await wait(90)
	# for the recording: mark the three Time books finished, then the Shadows wing opens
	for b in BookManager.wing(1).books:
		ProgressManager.book(b.id).completed = true
	# drop down into the open middle of the hall and run to the Shadows door
	await run_to(R.CENTER_X)
	await until(func(): return w().is_on_floor() and w().global_position.y > 600.0, 300)
	await wait(20)
	await run_to(R.HALL_X1 - 140.0)
	await wait(160)
	await run_to(R.HALL_X1 + 520.0)
	await wait(60)
	get_tree().quit()
