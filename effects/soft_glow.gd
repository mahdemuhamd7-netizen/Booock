class_name SoftGlow
## One soft round light, shared by every lamp, candle and lantern drawn in code: a small picture that
## fades to nothing at its rim, instead of stacked circles whose edges show as rings.

static var _tex: GradientTexture2D

static func texture() -> Texture2D:
	if _tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.width = 128
		_tex.height = 128
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1, 0.5)
	return _tex

static func paint(on: CanvasItem, at: Vector2, radius: float, col: Color) -> void:
	on.draw_texture_rect(texture(), Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, col)
