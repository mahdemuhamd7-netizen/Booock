class_name Grade
extends CanvasLayer
## Darker corners over the world, under the buttons, like old paper under a lamp.
## Drawn as a ring of soft-edged triangles round the screen's edge, so the middle of the picture,
## most of it, costs nothing. (A full-screen pass with grain cost about 3 ms; this is a fraction.)

const STRENGTH := 0.6
const SEGMENTS := 32

class Ring extends Control:
	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var r := get_rect()
		var c := r.size * 0.5
		var inner := Vector2(c.x * 0.95, c.y * 0.88)
		var dark := Color(0.02, 0.015, 0.01, STRENGTH)
		var clear := Color(0.02, 0.015, 0.01, 0.0)
		for k in SEGMENTS:
			var a0 := TAU * k / SEGMENTS
			var a1 := TAU * (k + 1) / SEGMENTS
			var i0 := c + Vector2(cos(a0), sin(a0)) * inner
			var i1 := c + Vector2(cos(a1), sin(a1)) * inner
			var o0 := c + _to_edge(Vector2(cos(a0), sin(a0)), c)
			var o1 := c + _to_edge(Vector2(cos(a1), sin(a1)), c)
			draw_polygon(PackedVector2Array([i0, i1, o1, o0]), PackedColorArray([clear, clear, dark, dark]))

	## How far from the centre, along d, the screen's corner-reaching edge lies (a little past it).
	func _to_edge(d: Vector2, half: Vector2) -> Vector2:
		var t := minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001)) * 1.5
		return d * t

func _ready() -> void:
	layer = 1
	Fx.finery(self, 1)
	add_child(Ring.new())
