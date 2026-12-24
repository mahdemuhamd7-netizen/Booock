extends Node
## Sound: plays the game's effects and the air of each place. Files are made by tools/make_sounds.py,
## which also sets their levels, so everything here plays at 0 dB unless asked otherwise.
## A name with numbered files (step_stone1, step_stone2...) plays one of them, never the same twice running.

const FAR := 900.0        # past this a sound in the world is not heard
const VOICES := 14
const FADE := 2.2

var place := ""           # the ambience playing now
var last := &""           # the last effect asked for (tests)
var _files := {}          # name -> its streams
var _prev := {}
var _flat: Array[AudioStreamPlayer] = []
var _world: Array[AudioStreamPlayer2D] = []
var _air: Array[AudioStreamPlayer] = []
var _air_now := 0
var _airs := {}
var _fade: Tween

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
		w.bus = &"SFX"
		w.max_distance = FAR
		w.attenuation = 1.6
		w.panning_strength = 0.7
		add_child(w)
		_world.append(w)
	for i in 2:
		var a := AudioStreamPlayer.new()
		a.bus = &"Ambience"
		add_child(a)
		_air.append(a)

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
	var p: Node = _free_voice(_flat if at == null else _world)
	p.stream = stream
	p.pitch_scale = randf_range(1.0 - vary, 1.0 + vary)
	p.volume_db = db
	if at != null:
		p.global_position = at
		p.max_distance = reach
	p.play()

## A looping sound that rides on a node (the lift's chains); free the player to stop it.
func attach_loop(id: StringName, on: Node2D) -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.stream = _pick(String(id))
	p.bus = &"SFX"
	p.max_distance = FAR
	on.add_child(p)
	p.play()
	return p

## Crossfades to a place's air; an unknown place keeps the hall's.
func ambience(id: String) -> void:
	if not _airs.has(id):
		id = "hall"
	if id == place:
		return
	place = id
	var old := _air[_air_now]
	_air_now = 1 - _air_now
	var new := _air[_air_now]
	new.stream = _airs[id]
	new.volume_linear = 0.0
	new.play(randf() * 15.0)
	if _fade:   # a change of mind mid-fade: carry on from where the volumes are
		_fade.kill()
	_fade = create_tween().set_parallel()
	_fade.tween_property(new, "volume_linear", 1.0, FADE)
	_fade.tween_property(old, "volume_linear", 0.0, FADE)
	_fade.chain().tween_callback(old.stop)

func _pick(id: String) -> AudioStream:
	var all: Array = _files.get(id, [])
	if all.is_empty():
		push_warning("no sound called " + id)
		return null
	var i := randi() % all.size()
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
