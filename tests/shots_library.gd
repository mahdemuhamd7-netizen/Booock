extends Node
## Takes still pictures around the library for review: -- --shots-library (needs a real display).

const OUT := "/tmp/libshots/"
const ONLY_ENV := "SHOTS_ONLY"
const SPOTS := [
	["start", Vector2(3500, 618)], ["well", Vector2(3170, 618)], ["archive", Vector2(3700, 1178)], ["archive_right", Vector2(4900, 1178)],
	["deep", Vector2(5080, 1738)], ["wing6", Vector2(6200, 1738)], ["wing3", Vector2(1800, 1178)], ["wing1", Vector2(2000, 58)],
	["wing2", Vector2(2000, 618)], ["wing4", Vector2(6400, 58)], ["wing5", Vector2(6400, 618)], ["top", Vector2(4110, -502)],
	["top_right", Vector2(5300, -502)], ["crack", Vector2(4850, 618)], ["stall", Vector2(5010, 58)], ["lift", Vector2(5300, 618)],
	["index", Vector2(3990, 618)], ["windows", Vector2(4500, -502)],
	["archive_left", Vector2(3330, 1178)], ["deep_left", Vector2(5000, 1738)],
	["seal_shadows", Vector2(3110, 618)], ["seal_matter", Vector2(5290, 58)],
]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var lib := SceneManager.current_world()
	var w: CharacterBody2D = lib.get_node("Wanderer")
	var cam: Camera2D = w.get_node("Camera")
	var only := OS.get_environment(ONLY_ENV).split(",", false)
	for s in SPOTS:
		if only.size() > 0 and not (s[0] in only):
			continue
		w.global_position = s[1]
		w.velocity = Vector2.ZERO
		w.reset_physics_interpolation()
		cam.reset_smoothing()
		cam.offset = lib.get_node("Room").look_at_from(s[1])
		for i in 50:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(OUT + s[0] + ".png")
	get_tree().quit()
