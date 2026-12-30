extends Node
## Ability Manager: the Wanderer's lasting abilities and where each one comes from.
## An ability is earned when its source book is finished. The table lives in the library's layout data
## (resources/library/library_layout.gd) so it can be changed without touching code.

signal granted(id: StringName)
signal time_held(on: bool)

const STOP_TIME := 4.0       # seconds the stopping of time lasts
const STOP_REST := 2.0       # and how long before it can be used again
var stop_left := 0.0
var stop_rest := 0.0
var _veil := ColorRect.new()

const LAYOUT := preload("res://resources/library/library_layout.gd")

## ability -> the book that gives it
func sources() -> Dictionary:
	return {&"dash": LAYOUT.DASH_FROM_BOOK}

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.color = Color(0.55, 0.7, 0.9, 0.0)
	layer.add_child(_veil)
	add_child(layer)

## false while the Wanderer holds time still: the town's machines, sand and people wait
func time_runs() -> bool:
	return stop_left <= 0.0

func stop_time() -> bool:
	if not has(&"time_stop") or stop_left > 0.0 or stop_rest > 0.0:
		return false
	stop_left = STOP_TIME
	Sound.play(&"lift_stop", null, 0.0)
	Sound.hush(STOP_TIME)
	time_held.emit(true)
	return true

func _process(delta: float) -> void:
	if stop_left > 0.0:
		stop_left -= delta
		if stop_left <= 0.0:
			stop_rest = STOP_REST
			Sound.play(&"gate", null, 0.0, -8.0)
			time_held.emit(false)
	elif stop_rest > 0.0:
		stop_rest -= delta
	if Input.is_action_just_pressed("time_stop"):
		var w := get_tree().get_first_node_in_group("wanderer")
		if w and not w.frozen:
			stop_time()
	var want := 0.16 if stop_left > 0.0 else 0.0
	_veil.color.a = move_toward(_veil.color.a, want, delta * 0.8)

func has(id: StringName) -> bool:
	return String(id) in ProgressManager.abilities

func grant(id: StringName) -> void:
	if not has(id):
		ProgressManager.abilities.append(String(id))
		ProgressManager.save_game()
		granted.emit(id)
		var w := get_tree().get_first_node_in_group("wanderer")
		var ui: Node = w.get_parent().get_node_or_null("UI/TouchControls") if w else null
		if w:
			apply(w, ui)

## Grants whatever the finished books have earned (called by the library, whichever way he came to it).
func refresh() -> void:
	var src := sources()
	for id in src:
		if ProgressManager.book(src[id]).completed:
			grant(id)

## Puts the Wanderer's and the touch buttons' abilities in step with what has been earned.
func apply(wanderer: Node, touch: Node) -> void:
	# the books up to the one that gives the dash are made to be crossed without it, and stay so on a second reading
	var world := wanderer.get_parent()
	var book: BookData = BookManager.get_book(world.book_id) if world is BookWorld else null
	var dash := has(&"dash") and not (book and book.wing_id in [1, 2, 3, 4])
	wanderer.dash_unlocked = dash
	if touch and touch.has_method("set_dash_visible"):
		touch.set_dash_visible(dash)
	if touch and touch.has_method("set_stop_visible"):
		touch.set_stop_visible(has(&"time_stop"))
