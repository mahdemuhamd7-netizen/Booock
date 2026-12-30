extends SceneTree
## Opens the exported game itself on the machine it is for: the title, the library and the first book are drawn, its
## words are told and a save is written and read. The exported game takes it from outside:
## forgotten-library.exe -s tests/look_build.gd   (pictures go where SHOTS says)

var out := OS.get_environment("SHOTS")
var failed := 0

func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed += int(not ok)

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	var seen := {}
	for y in range(0, img.get_height(), 40):
		for x in range(0, img.get_width(), 40):
			seen[img.get_pixel(x, y).to_html()] = true
	check(seen.size() > 60, "%s is drawn: %d colours in %s" % [name, seen.size(), img.get_size()])

func _initialize() -> void:
	print("%s | %s | %s | %s" % [OS.get_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	print("data: " + OS.get_user_data_dir())
	await process_frame
	var PM := root.get_node("ProgressManager")
	var SM := root.get_node("SceneManager")
	var WM := root.get_node("WorldManager")
	var BM := root.get_node("BookManager")
	change_scene_to_file("res://scenes/boot.tscn")
	await create_timer(9.0).timeout
	print("window %s of screen %s" % [DisplayServer.window_get_size(), DisplayServer.screen_get_size()])
	await shot("title")
	var title: Node = root.find_children("*", "TitleScreen", true, false)[0]
	title.leave()
	await create_timer(6.0).timeout
	if OS.has_feature("pc"):
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = DisplayServer.window_get_size() / 2
		click.global_position = click.position
		click.pressed = true
		Input.parse_input_event(click)
		await create_timer(0.3).timeout
		check(root.find_children("*", "TouchControls", true, false)[0].by_keys, "a mouse does not bring the painted touch buttons")
	await shot("library")
	check(PM.save_game() and PM.load_game() and PM.has_journey(), "a save is written and read back")
	var data: Resource = BM.catalogue.all_books()[0]
	WM.current_book = data
	await SM.goto(data.world_scene, false)
	var from := Engine.get_frames_drawn()
	await create_timer(5.0).timeout
	print("frames a second: %d" % ((Engine.get_frames_drawn() - from) / 5))
	await shot("book")
	print("%d failed" % failed)
	quit(mini(failed, 1))
