extends SceneTree
## The life of a sound: every file can be played, worlds change while things sound, nothing stays behind in memory, music
## changes its mind, and the game never lets go of a voice's settings while the engine's sound thread may be reading them.
## godot --headless --path . --fixed-fps 60 -s tests/test_sound_life.gd

class Ears extends Logger:
	var heard: Array[String] = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		heard.append("%s:%d %s: %s %s" % [file, line, function, code, rationale])

const WORLDS := ["res://worlds/library_heart/library_heart.tscn", "res://worlds/books/stopped_clocks/stopped_clocks.tscn",
	"res://worlds/books/last_light/last_light.tscn"]
const PLACES := [["keeper", ""], ["archive", "stopped_clocks"], ["deep", "last_light"]]
var passed := 0
var failed := 0
var ears := Ears.new()
var sound: Node

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("PASS " if ok else "FAIL ", what)

func quiet(what: String) -> void:
	check(ears.heard.is_empty(), "%s: no error and no warning %s" % [what, ears.heard.slice(0, 4)])
	ears.heard.clear()

func wait(secs: float) -> void:
	await create_timer(secs).timeout

## by the clock on the wall, for the sound thread
func real(ms: int) -> void:
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < ms:
		await process_frame

func players() -> int:
	return root.find_children("*", "AudioStreamPlayer", true, false).size() + root.find_children("*", "AudioStreamPlayer2D", true, false).size()

func files() -> void:
	var n := 0
	var dumb := []
	for dir in ["sfx", "ambience", "books", "music", "heat"]:
		for f in ResourceLoader.list_directory("res://audio/" + dir):
			n += 1
			var stream := load("res://audio/%s/%s" % [dir, f]) as AudioStream
			var p := stream.instantiate_playback() if stream else null
			var loud := 0.0
			if p:
				p.start(0.0 if dir == "sfx" else stream.get_length() * 0.5)
				for v in p.mix_audio(1.0, 44100):
					loud = maxf(loud, maxf(absf(v.x), absf(v.y)))
			if not is_finite(loud) or loud < 0.001 or loud > 1.5:
				dumb.append("%s/%s %.4f" % [dir, f, loud])
	check(n > 100 and dumb.is_empty(), "all %d files open and sound %s" % [n, dumb])
	quiet("opening every file")

## A mix held still for a while: the frame waits for it. Without that the engine may free what the mix is reading and crash
## (docs/DEBUGGING.md, fault 9).
func guard() -> void:
	var t := Thread.new()
	var held := [false]
	t.start(func() -> void:
		AudioServer.lock()
		held[0] = true
		OS.delay_msec(300)
		AudioServer.unlock())
	while not held[0]:
		OS.delay_msec(1)
	var from := Time.get_ticks_msec()
	for i in 2:
		await process_frame
	var took := Time.get_ticks_msec() - from
	t.wait_to_finish()
	check(took > 200, "the game waits for a mix under way before old settings are freed (%d ms)" % took)

func worlds() -> void:
	var counts := []
	for turn in 4:
		for i in WORLDS.size():
			sound.ambience(PLACES[i][0], PLACES[i][1])
			sound.heat(0.6 if i == 0 and turn % 2 else 0.0)
			sound.music(["title", "epilogue", ""][i], 0.5)
			var w: Node = load(WORLDS[i]).instantiate()
			root.add_child(w)
			await process_frame
			var on := Node2D.new()
			w.add_child(on)
			for k in 20:
				sound.play([&"gate", &"slash", &"land_hard", &"solve"][k % 4], null if k % 2 else Vector2(k, 0), 0.05, 0.0, 1e6)
				if k % 5 == 0: sound.attach_loop([&"water", &"fire", &"index", &"lift_loop"][k / 5], on)
				await real(12)
			w.free()                    # while they sound
			await process_frame
		sound.ambience("hall")
		sound.music("", 0.2)
		await wait(3.0)
		await real(1500)
		counts.append([Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), players()])
	check(counts[3][2] == sound._flat.size() + sound._world.size() + 1, "after twelve worlds left while sounding only the voices and one air are left (%d)" % counts[3][2])
	check(counts[3][0] < counts[1][0] + 5 and counts[3][1] <= counts[1][1], "and nothing more in memory from one round to the next %s" % [counts])
	quiet("worlds changing as things sound")

func music() -> void:
	for i in 120:
		sound.music(["title", "epilogue", "end_author", "end_library", "end_page", ""][i * 5 % 6 if i % 7 else 0], 0.4)
		sound.ambience(["hall", "wing1", "deep"][i % 3], ["", "yesterday", "tomorrow"][i % 3])
		paused = i % 11 == 0
		await wait([0.02, 0.1, 0.3][i % 3])
	paused = false
	sound.music("title", 0.5)
	sound.ambience("hall")
	await wait(3.0)
	var beds: Array = sound._beds.keys()
	beds.sort()
	check(beds == ["ambience/hall", "music/title"], "after 120 changes of mind the last asked for are the only ones %s" % [beds])
	check(sound._beds["music/title"].playing and is_equal_approx(sound._beds["music/title"].volume_db, 0.0), "and the music plays, at its full level")
	var ref: WeakRef = weakref(sound._beds["music/title"].stream)
	sound.music("", 0.3)
	await wait(1.0)
	await real(400)
	check(ref.get_ref() == null and not sound._beds.has("music/title"), "music let go is out of memory")
	quiet("music changing")

func _run() -> void:
	OS.add_logger(ears)
	sound = root.get_node("Sound")
	root.get_node("ProgressManager").save_path = "user://test_sound_life.json"
	files()
	await guard()
	await worlds()
	await music()
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
