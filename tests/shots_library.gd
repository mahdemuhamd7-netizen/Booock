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
	var spots: Array = SPOTS.duplicate()
	if OS.get_environment("SHOTS_WINGS") != "":
		# three looks inside every wing: by the door, at the stair, past the gallery
		var room: Node = lib.get_node("Room")
		spots = []
		for id in room.wings:
			var ws: Node2D = room.wings[id]
			for lx in [330.0, 860.0, 2050.0]:
				spots.append(["w%d_%d" % [id, int(lx)], ws.global_position + Vector2(ws.x_of(lx), -2.0)])
	if OS.get_environment("SHOTS_WINGALL") != "":
		# the whole length of every wing, floor and gallery, for checking where things stand
		var room3: Node = lib.get_node("Room")
		spots = []
		for id in room3.wings:
			var ws3: Node2D = room3.wings[id]
			for lx in [500.0, 1100.0, 1700.0, 2400.0]:
				spots.append(["a%d_%d" % [id, int(lx)], ws3.global_position + Vector2(ws3.x_of(lx), -30.0)])
			spots.append(["a%d_gal" % id, ws3.global_position + Vector2(ws3.x_of(1480.0), -282.0)])
	if OS.get_environment("SHOTS_BOOKS") != "":
		# beside each wing's first book, and up at its second
		var room2: Node = lib.get_node("Room")
		spots = []
		for id in room2.wings:
			var ws2: Node2D = room2.wings[id]
			spots.append(["b%d_1" % id, ws2.global_position + Vector2(ws2.x_of(450.0), -2.0)])
			spots.append(["b%d_2" % id, ws2.global_position + Vector2(ws2.x_of(1440.0), -282.0)])
	for s in spots:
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
