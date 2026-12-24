extends Node2D
## Soft light falling on the stone index from high above. Drawn additive.

const GOLD := Color(0.95, 0.72, 0.42)
var _t := 0.0

func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self, 1500.0):
		queue_redraw()

func _draw() -> void:
	for i in 3:
		var x := LibraryHeart.INDEX_X - 80.0 + i * 70.0
		var a := 0.05 + 0.02 * sin(_t * 0.6 + i * 2.0)
		# from the dome's round opening down to the index
		var y0 := LibraryHeart.TOP_Y + 60.0
		var poly := PackedVector2Array([Vector2(x - 20, y0), Vector2(x + 30, y0), Vector2(x + 110, 620), Vector2(x - 40, 620)])
		var top := GOLD * Color(1, 1, 1, a)
		var bottom := GOLD * Color(1, 1, 1, 0.0)
		draw_polygon(poly, PackedColorArray([top, top, bottom, bottom]))
