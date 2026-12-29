extends SceneTree
## Builds characters/wanderer/wanderer_frames.tres from the sheets that tools/render_wanderer.gd draws (run after
## --import). Every frame is a window on its animation's sheet, so the empty air round him costs no memory.

const ART := "res://characters/wanderer/art/"

func _initialize() -> void:
	var sheets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ART + "sheets.json"))
	var whole := Vector2(sheets.size[0], sheets.size[1])
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in WandererPoses.ANIMS:
		sf.add_animation(anim)
		sf.set_animation_speed(anim, WandererPoses.FPS)
		sf.set_animation_loop(anim, WandererPoses.ANIMS[anim][1])
		var s: Array = sheets[anim]          # x, y, width, height, columns, gap
		var cell := Vector2(s[2], s[3])
		for i: int in WandererPoses.ANIMS[anim][0]:
			var t := AtlasTexture.new()
			t.atlas = load(ART + anim + ".png")
			t.region = Rect2(Vector2(i % int(s[4]), i / int(s[4])) * (cell + Vector2.ONE * s[5]), cell)
			t.margin = Rect2(Vector2(s[0], s[1]), whole - cell)
			sf.add_frame(anim, t)
	var err := ResourceSaver.save(sf, "res://characters/wanderer/wanderer_frames.tres")
	print("saved: ", err)
	quit(err)
