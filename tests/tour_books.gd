extends Node
## Walks up to the first book of every wing and waits by it, for review video: -- --tour-books.

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var lib := SceneManager.current_world()
	var w: CharacterBody2D = lib.get_node("Wanderer")
	var cam: Camera2D = w.get_node("Camera")
	var room: Node = lib.get_node("Room")
	for id in [1, 2, 3, 4, 5, 6]:
		var ws: Node2D = room.wings[id]
		var key := "move_left" if ws.x_of(1.0) < 0.0 else "move_right"
		w.global_position = ws.global_position + Vector2(ws.x_of(250.0), -2.0)
		w.velocity = Vector2.ZERO
		w.reset_physics_interpolation()
		cam.reset_smoothing()
		for i in 30:
			await get_tree().physics_frame
		var book: Node2D = ws.books[0]
		Input.action_press(key)
		while (book.global_position.x - w.global_position.x) * ws.x_of(1.0) > 20.0:
			await get_tree().physics_frame
		Input.action_release(key)
		for i in 150:
			await get_tree().physics_frame
	get_tree().quit()
