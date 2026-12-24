extends SceneTree
## Pictures of the library's people up close, one set per moment: needs a real display.
## godot -s tests/shots_people.gd  ->  /tmp/people/NN.png

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/people")
	RenderingServer.set_default_clear_color(Color(0.1, 0.09, 0.085))
	var stage := Node2D.new()
	stage.scale = Vector2.ONE * 4.0
	stage.position = Vector2(170, 560)
	root.add_child(stage)
	var x := 0.0
	for d in [["scribe", "ناسخة الذكريات", Color(0.72, 0.82, 0.95)], ["merchant", "بائع الصفحات", Color(0.9, 0.75, 0.45)], ["bearer", "حامل المصباح", Color(1.0, 0.82, 0.5)], ["knight", "مكان الفارس الأخير", Color(0.75, 0.75, 0.78)]]:
		var p := LibraryPerson.new()
		p.kind = d[0]
		p.colour = d[2]
		p.reserved = d[0] == "knight"
		p.facing = 1
		p.position.x = x
		x += 78.0
		stage.add_child(p)
	for f in 120:
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/people/%03d.png" % f)
	quit()
