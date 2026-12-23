extends SceneTree
## Builds characters/wanderer/wanderer_frames.tres from the PNG frames (run after --import).

func _initialize() -> void:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in WandererPoses.ANIMS:
		var n: int = WandererPoses.ANIMS[anim][0]
		sf.add_animation(anim)
		sf.set_animation_speed(anim, WandererPoses.FPS)
		sf.set_animation_loop(anim, WandererPoses.ANIMS[anim][1])
		for i in n:
			sf.add_frame(anim, load("res://characters/wanderer/frames/%s/%s_%03d.png" % [anim, anim, i]))
	var err := ResourceSaver.save(sf, "res://characters/wanderer/wanderer_frames.tres")
	print("saved: ", err)
	quit(err)
