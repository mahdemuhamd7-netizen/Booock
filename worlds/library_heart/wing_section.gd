class_name WingSection
extends Node2D
## One wing of the library: an archway carrying the wing's name, a stair of shelf-steps,
## and an upper landing where its three books stand. Placed by the library's room script.

## wide steps that a thumb can land on: 70 px rises, 120 px apart
const STEPS := [Vector2(220, 550), Vector2(340, 480), Vector2(460, 410)]
const LANDING := Rect2(580, 340, 300, 14)
const FLOOR_Y := 620.0
const WIDTH := 900.0
const WOOD := Color(0.13, 0.095, 0.07)

var wing: WingData
var _t := 0.0
var _font: Font

func setup(w: WingData) -> void:
	wing = w
	_font = load("res://resources/fonts/Amiri-Bold.ttf")
	for s in STEPS:
		_platform(Rect2(s, Vector2(100, 12)))
	_platform(LANDING)
	for i in wing.books.size():
		var book := LibraryBook.new()
		book.data = wing.books[i]
		book.position = Vector2(LANDING.position.x + 60 + i * 100, LANDING.position.y)
		add_child(book)
	var light := PointLight2D.new()
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	light.texture = tex
	light.color = wing.colour
	light.energy = 0.9
	light.texture_scale = 1.6
	light.position = Vector2(720, 300)
	add_child(light)

func _platform(r: Rect2) -> void:
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	c.one_way_collision = true
	b.add_child(c)
	add_child(b)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	if wing == null:
		return
	var col := wing.colour
	# archway into the wing, with the wing's name above it
	var cx := 110.0
	var arch := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		arch.append(Vector2(cx + cos(a) * 80.0, 300.0 + sin(a) * 80.0))
	arch.append(Vector2(cx + 80, FLOOR_Y))
	arch.insert(0, Vector2(cx - 80, FLOOR_Y))
	draw_polyline(arch, col.darkened(0.35), 8.0)
	draw_polyline(arch, col * Color(1, 1, 1, 0.5), 2.0)
	var name := "جناح " + wing.title
	var w := _font.get_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, -1, 30).x
	draw_string(_font, Vector2(cx - w * 0.5, 186), name, HORIZONTAL_ALIGNMENT_CENTER, -1, 30, col)
	# steps are the tops of short bookcases, each standing on the floor
	for s in STEPS:
		draw_rect(Rect2(s + Vector2(4, 12), Vector2(92, FLOOR_Y - s.y - 12)), WOOD.darkened(0.4))
		draw_rect(Rect2(s - Vector2(2, 0), Vector2(104, 12)), WOOD)
		draw_line(s, s + Vector2(100, 0), col.darkened(0.5), 2.0)
	# the tall case under the landing, its shelves glowing faintly in the wing's colour
	var l := LANDING
	draw_rect(Rect2(l.position + Vector2(0, 14), Vector2(l.size.x, FLOOR_Y - l.position.y - 14)), WOOD.darkened(0.35))
	draw_rect(Rect2(l.position - Vector2(6, 0), Vector2(l.size.x + 12, 14)), WOOD)
	draw_line(l.position, l.position + Vector2(l.size.x, 0), col.darkened(0.3), 2.0)
	for row in 4:
		var y := l.position.y + 60.0 + row * 56.0
		draw_line(Vector2(l.position.x + 6, y), Vector2(l.end.x - 6, y), WOOD.lightened(0.05), 3.0)
		var x := l.position.x + 12.0
		var i := 0
		while x < l.end.x - 18.0:
			var bw := 7.0 + fmod(x * 0.37 + row, 6.0)
			var bh := 30.0 + fmod(x * 0.71, 12.0)
			draw_rect(Rect2(x, y - bh, bw, bh), col.darkened(0.55 + fmod(i * 0.13, 0.25)))
			x += bw + 1.5
			i += 1
	var glow := 0.06 + 0.03 * sin(_t * 0.8)
	draw_circle(Vector2(720, 300), 120.0, col * Color(1, 1, 1, glow))
