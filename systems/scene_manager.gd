extends CanvasLayer
## Scene Manager: swaps worlds inside the Main Scene behind a fade to black.

signal world_changed(path: String)

const FADE := 0.6
const HIM := preload("res://characters/wanderer/wanderer_frames.tres")      # every world has him: read once, not at every door
var moving := false          # one world is giving way to another: no second door opens meanwhile
var _cover: ColorRect
var _host: Node

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = ColorRect.new()
	_cover.color = Color(0.03, 0.028, 0.025)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.modulate.a = 0.0
	add_child(_cover)

## The Main Scene registers the node that holds the current world.
func set_host(host: Node) -> void:
	_host = host

## Reads a world beside the game, so the card between two worlds goes on being drawn meanwhile.
func _read(path: String) -> PackedScene:
	if DisplayServer.get_name() == "headless" or ResourceLoader.load_threaded_request(path) != OK:      # no screen, no card to draw
		return load(path)
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	return ResourceLoader.load_threaded_get(path)

func current_world() -> Node:
	return _host.get_child(0) if _host and _host.get_child_count() > 0 else null

func goto(path: String, fade := true) -> void:
	if moving:
		return
	moving = true
	if fade:
		await create_tween().tween_property(_cover, "modulate:a", 1.0, FADE).finished
	for c in _host.get_children():
		c.queue_free()
		_host.remove_child(c)
	await get_tree().process_frame      # the old world is gone before the next one is read, and its pictures with it
	Painted.forget()
	var world: Node = (await _read(path)).instantiate()
	_host.add_child(world)
	moving = false
	GameManager.current_world = path
	world_changed.emit(path)
	_cover.modulate.a = 1.0 if fade else 0.0
	if fade:
		create_tween().tween_property(_cover, "modulate:a", 0.0, FADE)
