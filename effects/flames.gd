class_name Flames
extends Node2D
## The living flames of every candle in the library. The candles themselves are painted once with the
## rooms; each reports its wick here, and only the flames on screen are drawn and flicker.

var _wicks := {}   # position -> [height, colour, phase]
var _t := 0.0

func _ready() -> void:
	add_to_group("flames")
	light_mask = 2

## Called by whatever paints a candle; painting it again changes nothing.
static func light(on: Node, at: Vector2, height := 9.0, colour := Color(1.0, 0.72, 0.36)) -> void:
	var f := on.get_tree().get_first_node_in_group("flames") as Flames
	if f and not f._wicks.has(at):
		f._wicks[at] = [height, colour, fmod(at.x * 0.73 + at.y, TAU)]

func count() -> int:
	return _wicks.size()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	view = view.grow(40.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	for at: Vector2 in _wicks:
		if not view.has_point(at):
			continue
		var w: Array = _wicks[at]
		var ph: float = w[2]
		var f := 0.85 + 0.12 * sin(_t * 9.0 + ph) + 0.08 * sin(_t * 23.0 + ph * 3.0)
		var h: float = w[0] * f
		var lean := (sin(_t * 2.3 + ph) + 0.6 * sin(_t * 5.1 + ph * 2.0)) * 1.3
		var col: Color = w[1]
		SoftGlow.paint(self, at - Vector2(0, h * 0.5), h * 4.2, Color(col, 0.26 * f))
		var r := h * 0.27
		draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.6, 0), at + Vector2(-r, -h * 0.32), at + Vector2(-r * 0.45 + lean * 0.5, -h * 0.7), at + Vector2(lean, -h), at + Vector2(r * 0.5 + lean * 0.5, -h * 0.66), at + Vector2(r, -h * 0.3), at + Vector2(r * 0.6, 0)]), col)
		draw_circle(at + Vector2(lean * 0.15, -h * 0.3), r * 0.55, Color(1.0, 0.95, 0.8))
		if fx and randf() < 0.0022:
			fx.motes(at - Vector2(0, h), 1, col, 1.0)
