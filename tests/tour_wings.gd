extends Node
## A walk through each of the six wings for review video: -- --tour-wings (with --write-movie).

func _ready() -> void:
	_run.call_deferred()

func _hold(key: String, frames: int) -> void:
	Input.action_press(key)
	for i in frames:
		await get_tree().physics_frame
	Input.action_release(key)

func _run() -> void:
	var lib := SceneManager.current_world()
	var w: CharacterBody2D = lib.get_node("Wanderer")
	var cam: Camera2D = w.get_node("Camera")
	var room: Node = lib.get_node("Room")
	for id in [1, 2, 3, 4, 5, 6]:
		var ws: Node2D = room.wings[id]
		var key := "move_left" if ws.x_of(1.0) < 0.0 else "move_right"
		for leg in [[130.0, 330], [2040.0, 150]]:
			w.global_position = ws.global_position + Vector2(ws.x_of(leg[0]), -2.0)
			w.velocity = Vector2.ZERO
			w.reset_physics_interpolation()
			cam.reset_smoothing()
			for i in 20:
				await get_tree().physics_frame
			await _hold(key, leg[1])
	get_tree().quit()
