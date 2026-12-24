extends Node
## Records the book system and the new controls: run, dash trail, slashes, pogo, open a test book,
## solve its lever, leave through the exit page, then visit wing one and a sealed book.
## xvfb-run godot --path . --write-movie out.avi --fixed-fps 60 -- --demo-books

var ui_scale := 1.0

func world() -> Node:
	return SceneManager.current_world()

func w() -> CharacterBody2D:
	return world().get_node("Wanderer")

func touch() -> TouchControls:
	return world().get_node("UI/TouchControls")

func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func until(cond: Callable, limit := 1200) -> void:
	for i in limit:
		if cond.call():
			return
		await get_tree().physics_frame

func tap_at(pos: Vector2, idx := 3, hold := 3) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = true
	Input.parse_input_event(e)
	await wait(hold)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await wait(2)

func button(name: String) -> void:
	# a jump is held for a full jump; other buttons are quick taps
	await tap_at(touch().button_center(name), 3, 16 if name == "jump" else 3)

func stick(dir: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = touch().stick_home()
	e.pressed = true
	Input.parse_input_event(e)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = touch().stick_home() + dir * 70.0
	Input.parse_input_event(d)

func stick_off() -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = touch().stick_home()
	e.pressed = false
	Input.parse_input_event(e)

func run_to(x: float) -> void:
	stick(Vector2.RIGHT if x > w().global_position.x else Vector2.LEFT)
	var right := x > w().global_position.x
	await until(func(): return w().global_position.x >= x if right else w().global_position.x <= x)
	stick_off()

func _ready() -> void:
	_play.call_deferred()

func _play() -> void:
	await wait(80)
	var x0 := LibraryHeart.HALL_X0
	# run, dash with its trail, side and upward slashes
	await run_to(x0 + 420)
	stick(Vector2.RIGHT)
	await wait(10)
	await button("dash")
	await wait(30)
	stick_off()
	await wait(20)
	await button("attack")
	await wait(30)
	stick(Vector2.UP)
	await wait(3)
	await button("attack")
	stick_off()
	await wait(40)
	# pogo off the hanging orbs
	await run_to(x0 + 830)
	await wait(10)
	await button("jump")
	await wait(22)
	stick(Vector2(0.3, 1.0).normalized())
	await wait(4)
	await button("attack")
	await wait(26)
	await button("attack")
	stick_off()
	await until(func(): return w().is_on_floor())
	await wait(30)
	# the first test book
	await run_to(LibraryHeart.TEST_SHELF_X - 14)
	await wait(40)
	await button("talk")
	await wait(90)
	var panel: BookPanel = world().get_node("UI/BookPanel")
	await tap_at(panel.button_rect("enter").get_center())
	await until(func(): return world().scene_file_path.contains("test_book_1") and not WorldManager.busy, 900)
	await wait(50)
	await run_to(660)
	stick(Vector2.RIGHT)
	await button("jump")
	await until(func(): return w().is_on_floor() and w().global_position.y < 520.0, 90)
	stick_off()
	await wait(10)
	await run_to(782)
	await wait(10)
	await wait(10)
	await button("talk")
	await wait(80)
	await run_to(1000)
	await wait(30)
	await run_to(1500)
	await wait(30)
	await run_to(345)
	await wait(20)
	await button("talk")
	await until(func(): return world().scene_file_path.contains("library") and not WorldManager.busy, 900)
	await wait(50)
	# out into the wing of Time, up its steps to a sealed book
	await run_to(2300)
	await wait(10)
	# up the wing's steps: jump, steer in the air toward the next step, let go over it
	var wx := LibraryHeart.WING_X[0]
	var targets := []
	for st in WingSection.STEPS:
		targets.append(wx + st.x + 50.0)
	targets.append(wx + WingSection.LANDING.position.x + 40.0)
	await run_to(targets[0] - 70.0)
	for t in targets:
		await wait(8)
		var jt := InputEventScreenTouch.new()
		jt.index = 6
		jt.position = touch().button_center("jump")
		jt.pressed = true
		Input.parse_input_event(jt)
		await wait(3)
		stick(Vector2.RIGHT)
		await until(func(): return w().global_position.x >= t - 38.0, 60)
		stick_off()
		await until(func(): return w().is_on_floor() and w().velocity.y >= 0.0, 90)
		jt = jt.duplicate()
		jt.pressed = false
		Input.parse_input_event(jt)
	await run_to(wx + WingSection.LANDING.position.x + 60.0)
	await wait(30)
	await button("talk")
	await wait(120)
	await tap_at(panel_rect_back())
	await wait(80)
	get_tree().quit()

func panel_rect_back() -> Vector2:
	return (world().get_node("UI/BookPanel") as BookPanel).button_rect("back").get_center()
