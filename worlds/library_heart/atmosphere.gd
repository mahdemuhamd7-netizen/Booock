extends Node2D
## Pools of light and mist over the library: lamps in the archive, each wing's colour spilling out of
## its door, moonlight in the wings' windows. One soft picture drawn additively and never redrawn,
## so it costs a phone far less than real lights.

const L := preload("res://resources/library/library_layout.gd")
const WARM := Color(1.0, 0.68, 0.36)
const COLD := Color(0.5, 0.66, 1.0)

var _tex: GradientTexture2D

func _ready() -> void:
	Fx.finery(self, 1)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	_tex = GradientTexture2D.new()
	_tex.gradient = g
	_tex.width = 128
	_tex.height = 128
	_tex.fill = GradientTexture2D.FILL_RADIAL
	_tex.fill_from = Vector2(0.5, 0.5)
	_tex.fill_to = Vector2(1, 0.5)

func _glow(at: Vector2, half: Vector2, c: Color, a: float) -> void:
	draw_texture_rect(_tex, Rect2(at - half, half * 2.0), false, Color(c, a))

func _draw() -> void:
	for x in LibraryHeart.ARCHIVE_LAMPS:
		var lamp := Vector2(x, LibraryHeart.LAMP_Y)
		_glow(lamp, Vector2(60, 60), WARM, 0.55)
		_glow(lamp + Vector2(0, 90), Vector2(260, 260), WARM, 0.2)
		_glow(Vector2(x, LibraryHeart.LOWER_Y), Vector2(210, 26), WARM, 0.3)
	var stall := Vector2(L.PEOPLE.page_merchant[1], L.storey_y(L.PEOPLE.page_merchant[0]))
	_glow(stall + Vector2(-60, -80), Vector2(200, 170), WARM, 0.26)
	_glow(stall + Vector2(-50, 0), Vector2(170, 22), WARM, 0.3)
	# the bearer carries his own light; his camp keeps a little
	_glow(Vector2(L.PEOPLE.lantern_bearer[1] - 190.0, LibraryHeart.DEEP_Y - 40.0), Vector2(170, 130), WARM, 0.2)
	# daylight from the dome's opening falls on the knight's place
	var knight := Vector2(L.PEOPLE.last_knight[1], LibraryHeart.LEVELS[2])
	_glow(knight + Vector2(0, -120), Vector2(330, 260), WARM, 0.17)
	_glow(knight, Vector2(230, 24), WARM, 0.3)
	# mist lying low in the archive and the deep passage
	for i in 6:
		_glow(Vector2(3200 + i * 400.0, LibraryHeart.LOWER_Y - 10.0), Vector2(420, 60), COLD, 0.07)
	_glow(Vector2(5100, LibraryHeart.DEEP_Y - 10.0), Vector2(420, 70), COLD, 0.09)
	for id in L.WINGS:
		var wd: Array = L.WINGS[id]
		var c: Color = BookManager.wing(id).colour
		var door := Vector2(wd[2], L.storey_y(wd[0]))
		_glow(door + Vector2(0, -150), Vector2(170, 210), c, 0.16)
		_glow(door, Vector2(230, 22), c, 0.3)
		for st in WingSection.STATIONS:
			_glow(door + Vector2(wd[1] * st[0], st[1] - 70.0), Vector2(120, 120), c, 0.28)
		# light falling from the round window over the last book
		_glow(door + Vector2(wd[1] * WingSection.STATIONS[2][0], -200), Vector2(300, 330), c, 0.16)
