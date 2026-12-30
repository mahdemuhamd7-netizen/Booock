extends SceneTree
## Sound: every name asked for has its file, every book its own voice; what goes on sounding never dips or jumps as it
## changes; one sound asked for many times is not heard many times; and what comes out is never cut off at the top.

var passed := 0
var failed := 0
var sound: Node

func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS " if ok else "FAIL ", what)

func _initialize() -> void:
	_run.call_deferred()

func wait(secs: float) -> void:
	await create_timer(secs).timeout

## by the clock on the wall: voices play by it, whatever the speed the frames are run at
func real(ms: int) -> void:
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < ms:
		await process_frame

func scripts(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		scripts(dir.path_join(d), out)

## how loud a kind of bed is, all of it together (power)
func power(kind: String) -> float:
	var sum := 0.0
	for k: String in sound._beds:
		if k.begins_with(kind + "/"):
			sum += pow(sound._beds[k].volume_linear, 2.0)
	return sum

func playing(id: StringName) -> int:
	return (sound._flat + sound._world).filter(func(v): return v.playing and v.get_meta(&"id", &"") == id).size()

func _run() -> void:
	sound = root.get_node("Sound")
	var re := RegEx.create_from_string("Sound\\.(?:play|attach_loop)\\((.*)")
	var name_re := RegEx.create_from_string("&\"([a-z_0-9]+)\"")
	var all: Array = []
	for d in ["res://characters", "res://systems", "res://ui", "res://worlds"]:
		scripts(d, all)
	var asked := {}
	for f: String in all:
		for m in re.search_all(FileAccess.get_file_as_string(f)):
			for n in name_re.search_all(m.get_string(1)):
				asked[n.get_string(1)] = f
	var none := asked.keys().filter(func(n): return not sound.has(n))
	check(asked.size() > 40 and none.is_empty(), "all %d sounds asked for by name are there %s" % [asked.size(), none])
	for g in sound.GROUND.values():
		check(sound.has("step_" + g), "there are steps for " + g)

	var B := load("res://worlds/books/book_world.gd")
	var books: Array = root.get_node("BookManager").catalogue_order()
	var lacking := []
	for id in books:
		var v: String = B._voice(id)
		if v == "" or not ResourceLoader.exists("res://audio/books/%s.ogg" % v):
			lacking.append(id)
	check(books.size() == 18 and lacking.is_empty(), "each of the eighteen books has a sound of its own %s" % [lacking])
	for b in sound.ROOMS.keys() + sound.GROUND.keys():
		check(sound._airs.has(b) or ResourceLoader.exists("res://audio/books/%s.ogg" % b), "%s is a place or a book" % b)
	for id in ["title", "epilogue", "end_author", "end_library", "end_page"]:
		check(ResourceLoader.exists("res://audio/music/%s.ogg" % id), "there is music for " + id)

	# changing places, and changing one's mind half way
	sound.ambience("hall")
	await wait(2.6)
	check(absf(power("ambience") - 1.0) < 0.02, "the air comes in to its full level")
	var low := 9.0
	var jump := 0.0
	var was := {"ambience/hall": 1.0}
	for i in 5:
		sound.ambience(["wing1", "hall", "wing1", "deep", "archive"][i], ["yesterday", "", "yesterday", "", ""][i])
		var left: float = [0.9, 0.5, 2.6, 1.0, 2.6][i]
		var alone: bool = i in [0, 1, 2]
		while left > 0.0:
			await process_frame
			left -= root.get_process_delta_time()
			if alone:
				low = minf(low, power("ambience"))
			for k in sound._beds:
				var v: float = sound._beds[k].volume_linear
				jump = maxf(jump, absf(v - was.get(k, 0.0)) / maxf(1.0, root.get_process_delta_time() / 0.0167))
				was[k] = v
			for k in was.keys():
				if not sound._beds.has(k):
					was.erase(k)
	check(low > 0.9, "the air never dips as one place gives way to another (%.2f)" % low)
	check(jump < 0.06, "and nothing jumps in level (%.3f in a frame)" % jump)
	check(sound._beds.size() == 1 and sound.place == "archive", "what has faded out is gone (%s)" % [sound._beds.keys()])

	sound.ambience("wing1", "yesterday")
	sound.ambience("wing1")
	check(sound.voice == "" and not sound._aim.has("books/yesterday"), "out of the book into its wing: the book's own sound goes")
	sound.ambience("tale")
	sound.heat(0.5)
	check(is_equal_approx(sound._aim["heat/tale"], 0.5), "a fight's heat is laid over its air")
	check(absf(sound._beds["heat/tale"].stream.get_length() - sound._airs["tale"].get_length()) < 0.05, "and is as long as it, so they keep step")
	sound.ambience("hall")
	check(sound._aim.keys() == ["ambience/hall"], "and goes when the place does")

	# words, and what steps back for them
	await wait(2.6)
	sound.hush(0.5)
	await wait(0.45)
	var under: float = sound._beds["ambience/hall"].volume_db
	await wait(1.6)
	check(under < -5.0 and sound._beds["ambience/hall"].volume_db > -0.1, "the air steps back under words (%.1f dB) and returns" % under)

	# the same thing many times
	for i in 20:
		sound.play(&"gate")
	check(playing(&"gate") == 1, "asked for twenty times at once, it is heard once")
	for i in 8:
		await real(50)
		sound.play(&"gate")
	check(playing(&"gate") <= sound.SAME, "asked for again and again, never more than %d together" % sound.SAME)
	check(sound._flat.any(func(v): return v.playing and v.volume_db < -1.0), "and each quieter than the last")
	await real(1000)

	# as loud as it ever gets
	var top := -99.0
	for i in 40:
		sound.play([&"seal_break", &"floor_break", &"slash", &"hurt", &"pages_burst", &"land_hard", &"drawer_land", &"solve", &"finished"][i % 9])
		await real(30)
		top = maxf(top, AudioServer.get_bus_peak_volume_left_db(0, 0))
	check(top > -30.0 and top <= -0.9, "all at once, nothing is cut off at the top (%.1f dB)" % top)

	print("----\nSOUND: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
