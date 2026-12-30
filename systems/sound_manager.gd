extends Node
## Sound: plays the game's effects and the air of each place. Files are made by tools/make_sounds.py,
## which also sets their levels, so everything here plays at 0 dB unless asked otherwise.
## A name with numbered files (step_stone1, step_stone2...) plays one of them, never the same twice running.

const FAR := 900.0        # past this a sound in the world is not heard
const VOICES := 14
const FADE := 2.2
const GAP := 45           # ms: the same sound asked for again sooner than this is one sound
const SAME := 3           # so many of one sound at once, each quieter than the last
const HUSHED := -7.0      # how far the air steps back under words, a held breath or the menu
## how a place answers a sound made in it: how big it is, and how much comes back
const ROOMS := {"hall": [0.6, 0.10], "archive": [0.45, 0.08], "deep": [0.85, 0.2], "keeper": [0.7, 0.14], "tale": [0.5, 0.08],
	"last_light": [0.8, 0.16], "black_mirrors": [0.75, 0.16], "lost_names": [0.6, 0.1], "glass_kingdom": [0.7, 0.14], "mechanical_city": [0.65, 0.1],
	"seven_doors": [0.85, 0.18], "unknown_writer": [0.8, 0.16], "stopped_clocks": [0.4, 0.05], "white_page": [0.95, 0.12], "ink_seed": [0.5, 0.07]}
## what is underfoot in a book, where it is neither stone nor plank
const GROUND := {"black_mirrors": "glass", "glass_kingdom": "glass", "mechanical_city": "metal", "last_garden": "grass", "ink_seed": "grass",
	"last_letter": "paper", "unknown_writer": "paper", "white_page": "paper"}

var place := ""           # the ambience playing now
var voice := ""           # the book whose own sound lies over it
var last := &""           # the last effect asked for (tests)
var _files := {}          # name -> its streams
var _prev := {}
var _flat: Array[AudioStreamPlayer] = []
var _world: Array[AudioStreamPlayer2D] = []
var _airs := {}
var _beds := {}           # "kind/name" -> its player; what goes on sounding: the air, the book's own voice, the music, a fight's heat
var _aim := {}            # "kind/name" -> how loud it is to be, 0 to 1; those not here fade out and are gone
var _pace := {}           # "kind/name" -> seconds its fade takes
var _asked := {}          # effect -> when it was last heard, ms
var _hush := 0.0          # seconds left for the air to keep back
var _back := 0.0          # how far it has stepped back, 0 to 1
var ground := ""
var _rng := RandomNumberGenerator.new()   # its own, so that what is heard never changes what the game rolls

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f in ResourceLoader.list_directory("res://audio/sfx"):
		var stream := load("res://audio/sfx/" + f) as AudioStream
		if stream == null:
			continue
		if stream is AudioStreamOggVorbis:
			stream.loop = true
		var id := f.get_basename().rstrip("0123456789")
		_files.get_or_add(id, []).append(stream)
	for f in ResourceLoader.list_directory("res://audio/ambience"):
		var stream := load("res://audio/ambience/" + f) as AudioStreamOggVorbis
		if stream:
			stream.loop = true
			_airs[f.get_basename()] = stream
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_flat.append(p)
		var w := AudioStreamPlayer2D.new()
		w.bus = &"World"
		w.max_distance = FAR
		w.attenuation = 1.6
		w.panning_strength = 0.7
		add_child(w)
		_world.append(w)

func has(id: StringName) -> bool:
	return _files.has(String(id))

## Plays an effect: everywhere, or from a point in the world when `at` is given.
## `vary` moves the pitch a little so repeats do not sound stamped.
func play(id: StringName, at: Variant = null, vary := 0.05, db := 0.0, reach := FAR) -> void:
	last = id
	var stream := _pick(String(id))
	if stream == null:
		return
	if at != null and _too_far(at, reach):
		return
	var now := Time.get_ticks_msec()
	if now - int(_asked.get(id, -GAP)) < GAP:
		return
	_asked[id] = now
	var voices: Array = _flat if at == null else _world
	var same := voices.filter(func(v): return v.playing and v.get_meta(&"id", &"") == id and v.get_playback_position() < 0.6)
	var p: Node = _free_voice(voices if same.size() < SAME else same)
	db -= 2.0 * mini(same.size(), SAME)
	p.set_meta(&"id", id)
	p.stream = stream
	p.pitch_scale = _rng.randf_range(1.0 - vary, 1.0 + vary)
	p.volume_db = db
	if at != null:
		p.global_position = at
		p.max_distance = reach
	p.play()

## A looping sound that stands or rides on a node (a lift's chains, a fountain); free the player to stop it.
func attach_loop(id: StringName, on: Node2D, db := 0.0, reach := FAR) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.stream = _pick(String(id))
	p.bus = &"World"
	p.max_distance = reach
	p.attenuation = 1.6
	p.panning_strength = 0.7
	p.volume_db = -50.0
	on.add_child(p)
	p.play(_rng.randf() * p.stream.get_length())
	p.create_tween().tween_property(p, "volume_db", db, 0.25)
	return p

## Crossfades to a place's air, with the book's own voice over it; an unknown place keeps the hall's.
func ambience(id: String, book := "") -> void:
	if not _airs.has(id):
		id = "hall"
	if id == place and book == voice:
		return
	place = id
	voice = book
	_turn("ambience", id)
	_turn("books", book)
	_turn("heat", "")
	ground = GROUND.get(book, "")
	var r: Array = ROOMS.get(book, ROOMS.get(id, [0.4, 0.05]))
	var rev := AudioServer.get_bus_effect(AudioServer.get_bus_index(&"World"), 0) as AudioEffectReverb
	rev.room_size = r[0]
	rev.wet = r[1]

## The few places where the story is played to: "title", "epilogue", "end_author"... An empty name lets it go.
func music(id: String, secs := 3.0) -> void:
	_turn("music", id, 1.0, secs)

## Laid over a boss's air, in step with it: 0 is none, 1 his last round.
func heat(amount: float) -> void:
	_turn("heat", place if amount > 0.0 else "", amount)

## The air keeps back for so long, so that words or a moment are heard.
func hush(secs: float) -> void:
	_hush = maxf(_hush, secs)

## A book is finished: the library's own tune, five notes of it.
func finished() -> void:
	play(&"finished", null, 0.0)
	hush(4.0)

## One of its kind sounds at a time: `id` comes in, the others of the kind go out.
func _turn(kind: String, id: String, amount := 1.0, secs := FADE) -> void:
	for k: String in _aim.keys():
		if k.begins_with(kind + "/"):
			_aim.erase(k)
			_pace[k] = secs
	if id == "":
		return
	var key := kind + "/" + id
	_aim[key] = amount
	_pace[key] = secs
	if _beds.has(key):         # it was still going out: it comes back from where it is
		return
	var stream := load("res://audio/%s.ogg" % key) as AudioStreamOggVorbis
	stream.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = &"Ambience"
	p.volume_db = -80.0
	p.set_meta(&"level", 0.0)
	add_child(p)
	var air: Node = _beds.get("ambience/" + place)
	p.play(0.0 if kind == "music" else air.get_playback_position() if kind == "heat" and air else _rng.randf() * stream.get_length())
	_beds[key] = p

func _process(delta: float) -> void:
	# The engine frees a voice's replaced settings two frames on, though its sound thread may still be reading them, and
	# crashes. This call waits for the thread to be done with the piece it is mixing, so nothing older is in its hands.
	AudioServer.get_time_since_last_mix()
	_hush = maxf(0.0, _hush - delta)
	_back = move_toward(_back, 1.0 if _hush > 0.0 or get_tree().paused else 0.0, delta / (0.35 if _hush > 0.0 else 1.2))
	for key: String in _beds.keys():
		var p: AudioStreamPlayer = _beds[key]
		var level := move_toward(float(p.get_meta(&"level")), float(_aim.get(key, 0.0)), delta / float(_pace[key]))
		if level <= 0.0 and not _aim.has(key):
			_beds.erase(key)
			p.queue_free()
			continue
		p.set_meta(&"level", level)
		# a quarter of a circle, so that one going out and one coming in are together as loud as either
		var db := linear_to_db(maxf(sin(level * PI * 0.5), 0.0001)) + (0.0 if key.begins_with("music") else HUSHED * _back)
		if not is_equal_approx(db, p.volume_db):      # each setting hands the engine's sound thread new memory: only when there is something to change
			p.volume_db = db

func _pick(id: String) -> AudioStream:
	var all: Array = _files.get(id, [])
	if all.is_empty():
		push_warning("no sound called " + id)
		return null
	var i := _rng.randi() % all.size()
	if all.size() > 1 and i == _prev.get(id, -1):
		i = (i + 1) % all.size()
	_prev[id] = i
	return all[i]

func _too_far(at: Vector2, reach: float) -> bool:
	var cam := get_viewport().get_camera_2d()
	return cam != null and cam.get_screen_center_position().distance_to(at) > reach

## A voice that is idle, or the one nearest its end.
func _free_voice(voices: Array) -> Node:
	var best: Node = voices[0]
	var most := -1.0
	for v in voices:
		if not v.playing:
			return v
		var done: float = v.get_playback_position() / maxf(v.stream.get_length(), 0.01)
		if done > most:
			most = done
			best = v
	return best
