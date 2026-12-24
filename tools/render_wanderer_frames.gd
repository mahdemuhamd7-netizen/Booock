extends SceneTree
## Renders every frame of the Wanderer to its own transparent PNG.
## Needs a display: xvfb-run godot --path . --rendering-driver opengl3 -s tools/render_wanderer_frames.gd
## Then: godot --headless --path . --import && godot --headless --path . -s tools/build_wanderer_frames.gd

const SIZE := Vector2i(256, 240)   # room under the feet for the downward slash
const PIVOT := Vector2(128, 180)      # feet; same point in every frame
const PX := 2.0                        # frames are drawn at twice the game size, shown at half
const OUT := "res://characters/wanderer/frames"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var rig := WandererRig.new()
	rig.position = PIVOT
	rig.scale = Vector2.ONE * PX * WandererPoses.SCALE
	vp.add_child(rig)
	for anim in WandererPoses.ANIMS:
		var dir: String = OUT + "/" + anim
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + "/" + f))
		var n: int = WandererPoses.ANIMS[anim][0]
		for i in n:
			rig.pose = WandererPoses.make(anim, i)
			rig.queue_redraw()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path("%s/%s_%03d.png" % [dir, anim, i]))
		print(anim, ": ", n, " frames")
	quit()
