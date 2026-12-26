extends SceneTree
## Stills of the on-screen controls with each sign on the interact button, for review.

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("Settings").change("language", "ar")
	var PM: Node = root.get_node("ProgressManager")
	PM.save_path = "user://shots_controls.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PM.save_path))
	PM.reset()
	PM.set_event(&"wing1_book2", "arrived", true)
	var W: Node = load("res://worlds/books/yesterday/yesterday.tscn").instantiate()
	root.add_child(W)
	await frames(30)
	var tc: Node = W.get_node("UI/TouchControls")
	tc.set_stop_visible(true)
	var out := OS.get_environment("SHOTS")
	var labels := ["تكلّم", "اقرا الصفحة", "رجّعه لأمس", "اسمع", "شيل", "ادخل", "الساعات", "شغّل الآلة"]
	for i in labels.size():
		W.get_node("Interactor").set_physics_process(false)
		tc.set_interact(labels[i])
		await frames(30)
		var img: Image = root.get_viewport().get_texture().get_image()
		img.get_region(Rect2i(780, 380, 500, 340)).save_png(out + "/ctl_%d.png" % i)
	quit()
