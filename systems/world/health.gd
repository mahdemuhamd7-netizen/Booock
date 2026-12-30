class_name Health
extends Control
## What the Wanderer can still take, as leaves in the corner under the name of the place. Only a boss needs it.

signal spent

const MOST := 5
const SPARED := 1.3          # seconds after a blow in which nothing else touches him
const HURT := Color(0.85, 0.16, 0.12)
var left := MOST
var cover := 0.0             # the dark drawn over all between a fall and the next try
var _sting := 0.0            # the last blow still felt: 1 as it lands
var _spared := 0.0
var _drawn := false
var _w: Wanderer

func _init(w: Wanderer) -> void:
	_w = w
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func heal(n: int) -> void:
	left = mini(left + n, MOST)
	queue_redraw()

## A blow from `x`. The dash slips through it. True if it landed.
func hurt(x: float) -> bool:
	if _spared > 0.0 or left <= 0 or _w.frozen or _w.state == Wanderer.State.DASH:
		return false
	left -= 1
	_spared = SPARED
	_sting = 1.0
	_w.velocity = Vector2(420.0 * (1.0 if _w.global_position.x >= x else -1.0), -260.0)
	Sound.play(&"hurt", _w.global_position)
	Sound.hush(0.5)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shake(9.0)
		fx.scatter(_w.global_position, 50.0, 8)
		fx.flash(_w.global_position + Vector2(0, -24), 70.0, HURT)
	queue_redraw()
	if left == 0:
		_fall()
	return true

## The last leaf gone. All holds still on the blow that did it, long enough to see it, then goes dark; it begins again
## behind the dark.
func _fall() -> void:
	_w.frozen = true
	Sound.play(&"book_shut")
	Sound.hush(1.6)
	var t := create_tween()
	t.tween_interval(0.55)
	t.tween_property(self, "cover", 1.0, 0.3)
	t.tween_callback(spent.emit)
	t.tween_interval(0.15)
	t.tween_callback(func(): _w.frozen = false)
	t.tween_property(self, "cover", 0.0, 0.4)

func _physics_process(delta: float) -> void:
	_spared -= delta
	_w.modulate.a = 0.35 if _spared > 0.0 and fmod(_spared, 0.2) > 0.1 else 1.0

func _process(delta: float) -> void:
	_sting = maxf(0.0, _sting - delta * 1.8)
	if _sting > 0.0 or left <= 1 or cover > 0.0 or _drawn:
		_drawn = _sting > 0.0 or left <= 1 or cover > 0.0       # once more after it is over, to clear it away
		queue_redraw()

func _draw() -> void:
	if _sting > 0.0:                      # the edges of the view, never its middle, where the next blow is read
		var on := Color(HURT, 0.3 * _sting)
		var off := Color(HURT, 0.0)
		for x: float in [0.0, size.x]:
			var inner := absf(x - size.x * 0.16)
			draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(inner, 0), Vector2(inner, size.y), Vector2(x, size.y)]), PackedColorArray([on, off, off, on]))
	var leaf := Painted.of("res://worlds/books/severed_tale/art/%s.png", "leaf")
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	for k in MOST:
		var at := Vector2(Settings.safe_insets().x + 50.0 + k * 36.0, 118.0)
		var last := left == 1 and k == 0
		Painted.mid(self, leaf, at, 38.0 + (5.0 * beat if last else 0.0), (Color(1.0, 0.62, 0.52) if last else Color.WHITE) if k < left else Color(0.12, 0.08, 0.08, 0.7))
		if k == left and _sting > 0.0:                       # the one just lost, coming away
			Painted.mid(self, leaf, at + Vector2(0, 46.0 * (1.0 - _sting)), 38.0, Color(1.0, 0.5, 0.42, _sting))
	if cover > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.012, 0.015, cover))
