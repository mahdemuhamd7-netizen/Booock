extends SceneTree
## Draws the sheets of the Wanderer's frames (for his shadows, traces and dash trail) with the same live puppet the game
## shows, wanderer_rig.gd. Needs a display, then an import (its SHEET lines go in art/sheets.json), then tools/build_wanderer_frames.gd:
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tools/render_wanderer.gd [-- run idle ...]

const SIZE := Vector2i(480, 360)
const PIVOT := Vector2(240, 270)       # his feet, in every frame
const PX := 3                          # frame pixels to a world pixel
const FINE := 2                        # drawn this much larger, then brought down
const GAP := 4
const ART := "res://characters/wanderer/art/"
## how he is moving while each is drawn, for the cloak
const GOING := {"walk": Vector2(120, 0), "run": Vector2(240, 0), "attack_run": Vector2(240, 0), "attack_run_b": Vector2(240, 0), "turn": Vector2(150, 0), "dash": Vector2(620, 0), "jump": Vector2(0, -420), "fall": Vector2(0, 620), "attack_down": Vector2(0, 200)}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var vp := SubViewport.new()
	vp.size = SIZE * FINE
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var hold := Node2D.new()
	hold.position = PIVOT * FINE
	hold.scale = Vector2.ONE * PX * FINE
	vp.add_child(hold)
	var names := OS.get_cmdline_user_args()
	for anim in (names if names else PackedStringArray(WandererPoses.ANIMS.keys())):
		var n: int = WandererPoses.ANIMS[anim][0]
		var loops: bool = WandererPoses.ANIMS[anim][1]
		var rig := WandererRig.new()
		hold.add_child(rig)
		var at := Vector2.ZERO
		var going: Vector2 = GOING.get(anim, Vector2.ZERO)
		var shots: Array[Image] = []
		var box := Rect2i()
		for i in range(-60, n):
			at += going / 60.0
			var name: String = anim if i >= 0 or loops else ("run" if going.x > 0.0 else "idle")
			var turns: int = WandererPoses.ANIMS[name][0]
			rig.step(1.0 / 60.0, at, name, WandererRig.moment(name, posmod(i, turns)), 1.0, Vector2.ONE, 0.0, going.y == 0.0)
			if i < 0:
				continue
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_BILINEAR)
			shots.append(img)
			box = img.get_used_rect() if i == 0 else box.merge(img.get_used_rect())
		rig.free()
		var cols := clampi(roundi(sqrt(float(n) * box.size.y / box.size.x)), 1, n)
		var cell := box.size + Vector2i.ONE * GAP
		var sheet := Image.create(cols * cell.x, ceili(float(n) / cols) * cell.y, false, Image.FORMAT_RGBA8)
		for i in n:
			sheet.blit_rect(shots[i], box, Vector2i(i % cols, i / cols) * cell)
		sheet.save_png(ProjectSettings.globalize_path(ART + anim + ".png"))
		print("SHEET ", JSON.stringify({anim: [box.position.x, box.position.y, box.size.x, box.size.y, cols, GAP]}))
	quit()
