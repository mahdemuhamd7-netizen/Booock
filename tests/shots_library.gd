extends Node
## Takes still pictures around the library for review: -- --shots-library (needs a real display).

const OUT := "/tmp/libshots/"
const SPOTS := [
	["hall_ground", Vector2(4000, 618)], ["hall_left_stair", Vector2(3700, 618)], ["gallery_1", Vector2(3300, 58)],
	["gallery_2", Vector2(3300, -502)], ["dome", Vector2(4200, -502)], ["right_gallery_1", Vector2(5100, 58)],
	["wing1_door", Vector2(2850, 618)], ["wing1_mid", Vector2(1650, 618)], ["wing1_end", Vector2(700, 618)],
	["wing2", Vector2(6600, 618)], ["wing3", Vector2(2200, 58)], ["wing4", Vector2(6400, 58)],
	["wing5", Vector2(2000, -502)], ["wing6", Vector2(6800, -502)], ["seal2", Vector2(5550, 618)],
]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var lib := SceneManager.current_world()
	var w: CharacterBody2D = lib.get_node("Wanderer")
	var cam: Camera2D = w.get_node("Camera")
	for s in SPOTS:
		w.global_position = s[1]
		w.velocity = Vector2.ZERO
		w.reset_physics_interpolation()
		cam.reset_smoothing()
		for i in 50:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(OUT + s[0] + ".png")
	get_tree().quit()
