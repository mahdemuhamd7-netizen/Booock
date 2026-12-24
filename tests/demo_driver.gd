extends Node
## Plays the room by itself, pressing the on-screen buttons like a thumb would.
## Used to record the feedback video: godot --path . --write-movie out.avi -- --demo

var w: Wanderer
var touch: TouchControls
var box: DialogueBox

func _ready() -> void:
	var main := get_parent()
	w = main.get_node("Wanderer")
	touch = main.get_node("UI/TouchControls")
	box = main.get_node("UI/DialogueBox")
	_play.call_deferred()

func _touch(idx: int, button: String, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = touch.button_center(button) if button != "" else get_viewport().get_visible_rect().size * 0.5
	e.pressed = down
	Input.parse_input_event(e)

func _stick(dir: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = touch.stick_home()
	e.pressed = true
	Input.parse_input_event(e)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = touch.stick_home() + dir * 60.0
	Input.parse_input_event(d)

func _stick_release() -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = touch.stick_home()
	e.pressed = false
	Input.parse_input_event(e)

func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func until(cond: Callable, limit := 900) -> void:
	for i in limit:
		if cond.call():
			return
		await get_tree().physics_frame

func hop(hold: int) -> void:
	_touch(1, "jump", true)
	await wait(hold)
	_touch(1, "jump", false)

func _play() -> void:
	await wait(75)
	_stick(Vector2.RIGHT)
	await until(func(): return w.global_position.x >= 250.0)
	await hop(20)
	await until(func(): return w.global_position.x >= 495.0)
	await hop(22)
	await until(func(): return w.global_position.x >= 790.0)
	await wait(6)
	_touch(3, "attack", true)
	await wait(3)
	_touch(3, "attack", false)
	await until(func(): return w.global_position.x >= 960.0)
	_stick_release()
	await wait(35)
	_touch(0, "talk", true)
	await wait(6)
	_touch(0, "talk", false)
	while box.is_open():
		await until(func(): return box.line_done())
		await wait(50)
		_touch(2, "", true)
		await wait(2)
		_touch(2, "", false)
		await wait(4)
	await until(func(): return not w.frozen)
	await wait(50)
	_stick(Vector2.RIGHT)
	await wait(30)
	_touch(3, "dash", true)
	await wait(3)
	_touch(3, "dash", false)
	_stick(Vector2.RIGHT)
	await until(func(): return w.global_position.x >= 1845.0)
	await hop(20)
	await until(func(): return w.is_on_floor() and w.global_position.y < 530.0, 120)
	_stick_release()
	await wait(25)
	_touch(3, "attack", true)
	await wait(3)
	_touch(3, "attack", false)
	await wait(30)
	_stick(Vector2.LEFT)
	await until(func(): return w.global_position.x <= 1905.0, 120)
	await hop(22)
	await until(func(): return w.is_on_floor() and w.global_position.y < 440.0, 120)
	await wait(10)
	_stick_release()
	await wait(70)
	get_tree().quit()
