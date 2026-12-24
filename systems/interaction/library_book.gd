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
	_glow = move_toward(_glow, 1.0 if highlighted else 0.0, delta * 3.0)
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	if data == null:
		return
	# each book has its own size, shape, binding and mark, and shows its state (BookCover)
	var h := BookCover.height_of(data) if data.wing_id > 0 else 44.0
	var state := BookCover.state_of(data)
	var lift := sin(_t * 1.3 + position.x * 0.01) * 1.5 if state != BookCover.State.LOCKED else 0.0
	# the small rest it leans on
	draw_rect(Rect2(Vector2(-h * 0.42, -8), Vector2(h * 0.84, 8)), Color(0.13, 0.095, 0.07))
	draw_line(Vector2(-h * 0.42, -8), Vector2(h * 0.42, -8), GOLD.darkened(0.45), 1.5)
	BookCover.draw(self, data, Vector2(0, -8 + lift), h, state, _glow, _t)
	# floating mark over the book when it can be used
	if _glow > 0.01:
		var y := -h - 30.0 - 4.0 * (1.0 - _glow) + sin(_t * 3.0) * 1.5
		var d := PackedVector2Array([Vector2(0, y - 6), Vector2(5, y), Vector2(0, y + 6), Vector2(-5, y)])
		draw_colored_polygon(d, GOLD * Color(1, 1, 1, 0.9 * _glow))
		draw_polyline(d + PackedVector2Array([d[0]]), PAGE * Color(1, 1, 1, _glow), 1.2, true)
		for k in 4:
			var a := _t * 1.2 + k * TAU / 4.0
			draw_circle(Vector2(cos(a) * h * 0.45, -h * 0.55 + sin(a) * 8.0), 1.3, GOLD * Color(1, 1, 1, 0.6 * _glow))
