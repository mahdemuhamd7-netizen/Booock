class_name LibraryBook
extends Interactable
## A book standing in the library. Shows a soft light and a mark when the Wanderer is close;
## using it opens the book panel (name, wing, description), never the world directly.

const GOLD := Color(0.97, 0.74, 0.44)
const PAGE := Color(0.93, 0.89, 0.8)

@export var data: BookData

var _t := 0.0
var _glow := 0.0

func _ready() -> void:
	prompt = "افتح الكتاب"
	reach = 46.0

func unlocked() -> bool:
	return BookManager.is_open(data)

func _process(delta: float) -> void:
	_t += delta
	if highlighted and unlocked() and randf() < delta * 5.0:   # an open book breathes letters while he stands at it
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if fx:
			fx.letters(global_position + Vector2(0, -44) * global_scale.y, 1, data.cover_colour.lightened(0.45), 12.0)
	_glow = move_toward(_glow, 1.0 if highlighted else 0.0, delta * 4.0)
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	if data == null:
		return
	var open := unlocked()
	var c := data.cover_colour if open else data.cover_colour.darkened(0.45)
	var hover := sin(_t * 2.0) * 1.5 * _glow
	# glow
	if _glow > 0.01:
		SoftGlow.paint(self, Vector2(0, -26 + hover), 58.0, Color(GOLD, 0.4 * _glow))
	# the book stands on its tail, cover facing us
	var r := Rect2(Vector2(-11, -44 + hover), Vector2(22, 32))
	draw_rect(r.grow(1.5), c.darkened(0.5))
	draw_rect(r, c)
	draw_rect(Rect2(r.position + Vector2(r.size.x - 3, 1), Vector2(2, r.size.y - 2)), PAGE.darkened(0.25))
	draw_line(r.position + Vector2(4, 8), r.position + Vector2(r.size.x - 7, 8), GOLD * Color(1, 1, 1, 0.8 if open else 0.3), 1.5)
	draw_line(r.position + Vector2(4, 12), r.position + Vector2(r.size.x - 10, 12), GOLD * Color(1, 1, 1, 0.5 if open else 0.2), 1.0)
	if not open:
		# sealed: a pale band across the cover
		draw_rect(Rect2(r.position + Vector2(-1, 14), Vector2(r.size.x + 2, 5)), PAGE.darkened(0.35))
	# stand
	draw_rect(Rect2(Vector2(-14, -12), Vector2(28, 12)), Color(0.13, 0.095, 0.07))
	draw_line(Vector2(-14, -12), Vector2(14, -12), GOLD.darkened(0.45), 1.5)
	# floating mark over the book when it can be used
	if _glow > 0.01:
		var y := -62.0 - 4.0 * (1.0 - _glow) + sin(_t * 3.0) * 1.5
		var d := PackedVector2Array([Vector2(0, y - 6), Vector2(5, y), Vector2(0, y + 6), Vector2(-5, y)])
		draw_colored_polygon(d, GOLD * Color(1, 1, 1, 0.9 * _glow))
		draw_polyline(d + PackedVector2Array([d[0]]), PAGE * Color(1, 1, 1, _glow), 1.2, true)
		for k in 4:
			var a := _t * 1.2 + k * TAU / 4.0
			draw_circle(Vector2(cos(a) * 18.0, -28 + sin(a) * 8.0 + hover), 1.3, GOLD * Color(1, 1, 1, 0.6 * _glow))
