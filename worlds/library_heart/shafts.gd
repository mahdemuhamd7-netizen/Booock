extends Node2D
## Light falling into the hall: straight down from the dome's opening onto the index, and slanting
## amber beams from the three great windows. Drawn once; the shader (light_shaft) makes them ripple
## and fills them with drifting, lit dust.

const GOLD := Color(0.95, 0.72, 0.42)
const AMBER := Color(1.0, 0.62, 0.3)
const WINDOWS := [3640.0, 4200.0, 4760.0]   # the great windows, as in room.gd
const WINDOW_FOOT := -600.0

func _ready() -> void:
	Fx.finery(self, 1)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/light_shaft.gdshader")
	material = mat

func _beam(poly: PackedVector2Array, col: Color, a_top: float, a_bottom: float) -> void:
	var top := col * Color(1, 1, 1, a_top)
	var bottom := col * Color(1, 1, 1, a_bottom)
	draw_polygon(poly, PackedColorArray([top, top, bottom, bottom]))

func _draw() -> void:
	var y0 := LibraryHeart.TOP_Y + 60.0
	for i in 3:
		var x := LibraryHeart.INDEX_X - 80.0 + i * 70.0
		_beam(PackedVector2Array([Vector2(x - 20, y0), Vector2(x + 30, y0), Vector2(x + 110, 620), Vector2(x - 40, 620)]), GOLD, 0.06, 0.0)
	# the windows' light slants down across the hall to the right, as if the sun stood low
	for wx in WINDOWS:
		var w := 120.0 if wx == 4200.0 else 90.0
		_beam(PackedVector2Array([Vector2(wx - w * 0.5, WINDOW_FOOT), Vector2(wx + w * 0.5, WINDOW_FOOT),
			Vector2(wx + w * 0.5 + 520.0, 620.0), Vector2(wx - w * 0.5 + 300.0, 620.0)]), AMBER, 0.075, 0.0)
