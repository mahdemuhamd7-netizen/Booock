class_name Atmosphere
extends Node2D
## The air of a place, laid in depth: bands of haze between the far town and the near one (so the far is
## paler, as distance makes it), slanting beams of the place's light, a low mist that drifts in front of
## the Wanderer's feet, the rim of that light along his edge, and a wave of bent light when a puzzle gives
## or time is stopped. Drawn once and moved, never redrawn; the costly parts show only on better phones.

const MOODS := {
	# the stopped city at midnight: a low amber moon on the right, a warm haze
	&"wing1_book1": {"fog": Color(0.72, 0.44, 0.3), "fog_a": 0.15, "mist": Color(0.86, 0.6, 0.42),
		"shaft": Color(1.0, 0.76, 0.48), "slant": 0.45, "rim": Color(1.0, 0.76, 0.45), "from": Vector2(0.6, -1.0),
		"open": [Vector2(0, 11000)]},
	# yesterday's town at sunset: the sun low on the left, a rose haze, long warm beams
	&"wing1_book2": {"fog": Color(0.86, 0.5, 0.4), "fog_a": 0.18, "mist": Color(0.96, 0.64, 0.46),
		"shaft": Color(1.0, 0.64, 0.36), "slant": 1.4, "rim": Color(1.0, 0.62, 0.36), "from": Vector2(-1.0, -0.3),
		"open": [Vector2(-200, 1300), Vector2(1560, 1900), Vector2(2700, 3270), Vector2(3320, 4440)]},
	# tomorrow's town at first light: the sun coming up on the right, a blue haze warming to gold
	&"wing1_book3": {"fog": Color(0.66, 0.62, 0.86), "fog_a": 0.14, "mist": Color(0.86, 0.8, 0.96),
		"shaft": Color(1.0, 0.84, 0.6), "slant": -1.2, "rim": Color(1.0, 0.82, 0.58), "from": Vector2(1.0, -0.35),
		"open": [Vector2(-200, 3800), Vector2(5000, 6880)]},
	# the town that does not trust the light: a violet night, the lamps' own gold at his edge
	&"wing2_book1": {"fog": Color(0.42, 0.34, 0.6), "fog_a": 0.14, "mist": Color(0.5, 0.42, 0.7),
		"shaft": Color(0.6, 0.5, 0.86), "slant": 0.8, "rim": Color(1.0, 0.8, 0.5), "from": Vector2(-0.5, -1.0),
		"open": [Vector2(-200, 1000)]},
	# inside the great lighthouse: sea haze, and the flames' own orange at his edge
	&"wing2_book2": {"rim": Color(1.0, 0.7, 0.4), "from": Vector2(0.4, -1.0)},
	# the halls of black glass: a cold light with a little of the reflections' rose
	&"wing2_book3": {"rim": Color(0.9, 0.74, 0.82), "from": Vector2(-0.4, -1.0)},
	# the field of names: a low rose sun, chalk in the air
	&"wing3_book1": {"rim": Color(1.0, 0.78, 0.62), "from": Vector2(0.5, -1.0)},
	# the city asleep at noon: a high pale sun
	&"wing3_book2": {"rim": Color(1.0, 0.94, 0.74), "from": Vector2(0.2, -1.0)},
	# the palace of doors: chandeliers from above, and the light at each corridor's end
	&"wing5_book3": {"rim": Color(1.0, 0.82, 0.55), "from": Vector2(0.2, -1.0)},
	# the deleted wing: blank paper gives back the light from everywhere, and he is the one dark thing in it
	&"wing6_book1": {"rim": Color(0.62, 0.7, 0.9), "from": Vector2(0.4, -1.0)},
	# the white page: as in the wing before it, a little colder
	&"wing6_book2": {"rim": Color(0.55, 0.68, 0.95), "from": Vector2(0.4, -1.0)},
	# the garden of ink: the moon behind him, and gold from the roots
	&"wing6_book3": {"rim": Color(0.7, 0.82, 1.0), "from": Vector2(0.5, -1.0)},
	# the child's room: the moon through the window, warm as a night lamp
	&"wing5_book2": {"rim": Color(1.0, 0.86, 0.58), "from": Vector2(0.4, -0.9)},
	# the last garden: green light through glass, from high behind him
	&"wing5_book1": {"rim": Color(0.92, 1.0, 0.72), "from": Vector2(-0.4, -0.8)},
	# the turned sea: the light comes from under, the water is over him
	&"wing4_book3": {"rim": Color(1.0, 0.86, 0.72), "from": Vector2(0.2, 0.8)},
	# the mechanical city: a low sun through the smoke
	&"wing4_book2": {"rim": Color(1.0, 0.78, 0.46), "from": Vector2(0.6, -0.7)},
	# the glass kingdom: pale light off the sea before morning
	&"wing4_book1": {"rim": Color(0.72, 1.0, 0.94), "from": Vector2(-0.4, -0.8)},
	# the post office at dusk: the low sun behind the envelopes
	&"wing3_book3": {"rim": Color(1.0, 0.74, 0.5), "from": Vector2(0.9, -0.5)},
	# the library: lamp and window light, amber from above
	&"library": {"rim": Color(1.0, 0.76, 0.44), "from": Vector2(-0.3, -1.0)},
}
const SHOCK_TIME := 0.55

var mood: Dictionary
var width := 2000.0
var ground_y := 600.0
var _sprite: AnimatedSprite2D
var _rim: ShaderMaterial
var _haze: Node2D
var _mist: Node2D
var _shock: ColorRect
var _shock_t := -1.0
var _shock_at := Vector2.ZERO
var _shock_tint := Color(0, 0, 0, 0)
var _t := 0.0

## Lays the air of `key` over `world`, whose Wanderer is `wanderer`.
static func lay(world: Node2D, wanderer: Node2D, key: StringName, world_width := 2000.0) -> Atmosphere:
	var a := Atmosphere.new()
	if OS.get_environment("NO_ATMOS") != "":   # for pictures of how it looked before
		a.mood = {}
		return a
	a.mood = MOODS.get(key, MOODS[&"library"])
	a.width = world_width
	world.add_child(a)
	a._build(world, wanderer)
	return a

func _build(world: Node2D, wanderer: Node2D) -> void:
	if mood.has("fog"):
		# the haze sits just behind the near town, so everything further is seen through it
		var par := Parallax2D.new()
		par.scroll_scale = Vector2(0.9, 1.0)
		_haze = Haze.new()
		_haze.atmos = self
		par.add_child(_haze)
		world.add_child(par)
		var near := world.get_node_or_null("Near")
		if near:
			world.move_child(par, near.get_index() + 1)
		var beams := Parallax2D.new()
		beams.scroll_scale = Vector2(0.95, 1.0)
		var b := Beams.new()
		b.atmos = self
		beams.add_child(b)
		world.add_child(beams)
		world.move_child(beams, par.get_index() + 1)
		Fx.finery(beams, 1)
		# dark shapes hanging close in front, high up, framing the view as it passes; never over the floor
		var front := Parallax2D.new()
		front.scroll_scale = Vector2(1.25, 1.0)
		front.z_index = 4
		var fr := Frame.new()
		fr.atmos = self
		front.add_child(fr)
		add_child(front)
		Fx.finery(front, 1)
		# a low mist in front of everything at the feet of the street
		_mist = Mist.new()
		_mist.atmos = self
		_mist.z_index = 3
		add_child(_mist)
		Fx.finery(_mist, 1)
	# the light catching his edge
	_sprite = wanderer.get_node_or_null("Sprite") as AnimatedSprite2D
	if _sprite and _sprite.material == null:
		_rim = ShaderMaterial.new()
		_rim.shader = load("res://shaders/rim_light.gdshader")
		_rim.set_shader_parameter("rim", mood["rim"])
		_sprite.material = _rim
	# the wave of bent light, over the world and under the buttons
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	_shock = ColorRect.new()
	_shock.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shockwave.gdshader")
	_shock.material = m
	_shock.visible = false
	layer.add_child(_shock)
	ProgressManager.marked.connect(_on_marked)
	AbilityManager.time_held.connect(_on_time)

func _exit_tree() -> void:
	if ProgressManager.marked.is_connected(_on_marked):
		ProgressManager.marked.disconnect(_on_marked)
	if AbilityManager.time_held.is_connected(_on_time):
		AbilityManager.time_held.disconnect(_on_time)

func _on_marked(_id: StringName, list: String, _value: String) -> void:
	if list == "puzzles":
		wave(Color(1.0, 0.85, 0.55, 0.12))

func _on_time(on: bool) -> void:
	wave(Color(0.7, 0.85, 1.0, 0.25 if on else 0.08))
	# the dust in the air holds still with everything else
	for air in get_tree().get_nodes_in_group("air"):
		for p in air.get_children():
			if p is CPUParticles2D:
				p.speed_scale = 0.03 if on else 1.0

## A wave of bent light from where the Wanderer stands.
func wave(tint: Color) -> void:
	if Fx.quality < 1 or _sprite == null:
		return
	_shock_t = 0.0
	_shock_tint = tint
	_shock_at = _sprite.get_global_transform_with_canvas().origin + Vector2(0, -30)
	_shock.visible = true

func _process(delta: float) -> void:
	_t += delta
	if _rim:
		var f: Vector2 = mood["from"]
		_rim.set_shader_parameter("from", Vector2(-f.x if _sprite.flip_h else f.x, f.y))
	if _haze:
		_haze.position.x = sin(_t * 0.05) * 80.0
	if _mist:
		_mist.position.x = fmod(_t * 14.0, 600.0)
	if _shock_t >= 0.0:
		_shock_t += delta
		var u := _shock_t / SHOCK_TIME
		var vp := get_viewport().get_visible_rect().size
		var m := _shock.material as ShaderMaterial
		m.set_shader_parameter("centre", _shock_at / vp)
		m.set_shader_parameter("aspect", vp.x / vp.y)
		m.set_shader_parameter("radius", u * 0.9)
		m.set_shader_parameter("force", 0.025 * (1.0 - u))
		m.set_shader_parameter("tint", Color(_shock_tint, _shock_tint.a * (1.0 - u)))
		if u >= 1.0:
			_shock_t = -1.0
			_shock.visible = false

## Many coloured quads as one mesh, so a whole layer of air costs one draw call, not hundreds.
static func quads(list: Array) -> ArrayMesh:
	var v := PackedVector2Array()
	var c := PackedColorArray()
	for q in list:
		var pts: PackedVector2Array = q[0]
		var cols: PackedColorArray = q[1]
		for i in [0, 1, 2, 0, 2, 3]:
			v.append(pts[i])
			c.append(cols[i])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	if not v.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## bands of haze along the whole world, patchy, paler at their edges
class Haze extends Node2D:
	var atmos: Atmosphere
	var _mesh: ArrayMesh      # the canvas does not keep it alive by itself
	func _draw() -> void:
		var c: Color = atmos.mood["fog"]
		var a: float = atmos.mood["fog_a"]
		var q := []
		for band in [[atmos.ground_y - 190.0, 150.0, 1.0], [atmos.ground_y - 360.0, 90.0, 0.55]]:
			var mid: float = band[0]
			var h: float = band[1]
			var x := -600.0
			while x < atmos.width + 600.0:
				var w := 300.0
				var p0: float = (0.6 + 0.4 * sin(x * 0.0031) * sin(x * 0.0017 + 1.3)) * a * band[2]
				var p1: float = (0.6 + 0.4 * sin((x + w) * 0.0031) * sin((x + w) * 0.0017 + 1.3)) * a * band[2]
				var clear := Color(c, 0.0)
				var m0 := Color(c, p0)
				var m1 := Color(c, p1)
				q.append([PackedVector2Array([Vector2(x, mid - h), Vector2(x + w, mid - h), Vector2(x + w, mid), Vector2(x, mid)]), PackedColorArray([clear, clear, m1, m0])])
				q.append([PackedVector2Array([Vector2(x, mid), Vector2(x + w, mid), Vector2(x + w, mid + h * 0.7), Vector2(x, mid + h * 0.7)]), PackedColorArray([m0, m1, clear, clear])])
				x += w
		_mesh = Atmosphere.quads(q)
		draw_mesh(_mesh, null)

## slanting beams of the place's light, rippling and full of lit dust (light_shaft)
class Beams extends Node2D:
	var atmos: Atmosphere
	var _mesh: ArrayMesh      # the canvas does not keep it alive by itself
	func _ready() -> void:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/light_shaft.gdshader")
		mat.set_shader_parameter("dust", 0.6)
		material = mat
	func _draw() -> void:
		var c: Color = atmos.mood["shaft"]
		var slant: float = atmos.mood["slant"]
		var q := []
		var top := atmos.ground_y - 520.0
		var x := 200.0
		var k := 0
		while x < atmos.width:
			var w := 60.0 + (k % 3) * 40.0
			var run := (atmos.ground_y - top) * slant
			var ta := Color(c, 0.07)
			var bot := Color(c, 0.0)
			q.append([PackedVector2Array([Vector2(x, top), Vector2(x + w, top), Vector2(x + w + run + 60.0, atmos.ground_y), Vector2(x + run, atmos.ground_y)]), PackedColorArray([ta, ta, bot, bot])])
			x += 620.0 + (k % 4) * 170.0
			k += 1
		_mesh = Atmosphere.quads(q)
		draw_mesh(_mesh, null)

## a low mist at the feet, in front of all
class Mist extends Node2D:
	var atmos: Atmosphere
	var _mesh: ArrayMesh      # the canvas does not keep it alive by itself
	func _draw() -> void:
		var c: Color = atmos.mood["mist"]
		var y := atmos.ground_y
		var q := []
		var x := -1200.0
		while x < atmos.width + 1200.0:
			var w := 200.0
			var a0 := (0.5 + 0.5 * sin(x * 0.0104720)) * 0.11
			var a1 := (0.5 + 0.5 * sin((x + w) * 0.0104720)) * 0.11
			q.append([PackedVector2Array([Vector2(x, y - 34), Vector2(x + w, y - 34), Vector2(x + w, y + 4), Vector2(x, y + 4)]), PackedColorArray([Color(c, 0.0), Color(c, 0.0), Color(c, a1), Color(c, a0)])])
			x += w
		_mesh = Atmosphere.quads(q)
		draw_mesh(_mesh, null)

## close, dark shapes at the top of the view: chains and hanging signs in the clock city, washing lines
## and eaves in yesterday's town. Only above the play, so they frame it and hide nothing.
class Frame extends Node2D:
	var atmos: Atmosphere
	func _draw() -> void:
		var ink := Color(0.03, 0.02, 0.025, 0.85)
		var top := atmos.ground_y - 330.0   # the view's top edge is near 370 above the floor
		var warm: bool = atmos.mood["slant"] > 1.0
		var spots: Array[float] = []
		var k := 0
		for span: Vector2 in atmos.mood.get("open", []):
			var wx := span.x + 300.0
			while wx < span.y - 200.0:
				spots.append(wx * 1.25)       # this layer runs at 1.25 the camera: where it meets that street
				wx += 1500.0 + (spots.size() % 3) * 400.0
		for x in spots:
			if warm:
				# a washing line sagging between two eaves, a cloth or two on it
				var a := Vector2(x, top + 40.0)
				var b := Vector2(x + 380.0, top + 60.0)
				draw_colored_polygon(PackedVector2Array([Vector2(x - 40, top - 400), Vector2(x + 14, top - 400), Vector2(x + 8, top + 50), Vector2(x - 34, top + 56)]), ink)
				var pts := PackedVector2Array()
				for i in 11:
					var u := i / 10.0
					pts.append(a.lerp(b, u) + Vector2(0, sin(u * PI) * 40.0))
				draw_polyline(pts, ink, 2.0, true)
				for c in 2:
					var p := pts[3 + c * 4]
					draw_colored_polygon(PackedVector2Array([p, p + Vector2(40, 2), p + Vector2(36, 54), p + Vector2(4, 50)]), Color(0.16, 0.08, 0.08, 0.7))
			else:
				# a chain hanging from above with a dead watch on it
				var ch := 60.0 + (k % 3) * 40.0
				var links := PackedVector2Array()
				for i in int((ch + 300.0) / 14.0):
					var y0 := top - 300.0 + i * 14.0
					var o := 4.0 if i % 2 == 0 else 1.0   # links seen face on and edge on, in turn
					links.append_array([Vector2(x - o, y0 - 6), Vector2(x - o, y0 + 6), Vector2(x + o, y0 - 6), Vector2(x + o, y0 + 6)])
				draw_multiline(links, ink, 2.5)
				Painted.mid(self, Painted.city("watch"), Vector2(x, top + ch + 18.0), 84.0, Color(0.36, 0.27, 0.23))
			k += 1
