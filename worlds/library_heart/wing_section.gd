class_name WingSection
extends Node2D
## One wing of the library: a long hall on its storey running out of the heart, sealed at its door
## until it opens, with its three books standing on lecterns along it: one by the door, one up on a
## gallery reached by a stair of bookcases, and one on a dais under the wing's round window.
## Placed by the room at the door, on its storey's floor line (see the library's layout data).
## `dir` is +1 when the wing runs right.

const LENGTH := 2600.0
const DOOR_H := 320.0
const WOOD := Color(0.24, 0.16, 0.115)
const STONE := Color(0.29, 0.225, 0.185)
const GOLD := Color(0.95, 0.72, 0.42)
## Platforms along the wing, in distance from the door and height above the floor (negative is up).
## Steps rise 70 px and leave 20 px gaps, like the hall's stairs.
const STEPS := [[880.0, 990.0, -70.0], [1010.0, 1120.0, -140.0], [1140.0, 1250.0, -210.0]]
const GALLERY := [1270.0, 1690.0, -280.0]
const LOW_CASE := [1900.0, 2020.0, -70.0]   # a squat solid bookcase to hop over
const DAIS := [2240.0, 2560.0, -24.0]
const LECTERN_H := 40.0
## where each of the three books stands: [distance, floor height under its lectern]
const STATIONS := [[480.0, 0.0], [1480.0, -280.0], [2400.0, -24.0]]
const SEAL_AT := 50.0
const CASE_H := 330.0   # the wall above the cases carries the wing's own motif

var wing: WingData
var dir := 1
var storey := "ground"
var height := 520.0
var seal: WingSeal
var books: Array[LibraryBook] = []
var _font: Font
var _cases: Array = []   # [lx0, lx1, spines: [[rect], colour]]

func setup(w: WingData, side: int, storey_id: String) -> void:
	wing = w
	dir = side
	storey = storey_id
	_font = load("res://resources/fonts/text_bold.tres")
	for s in STEPS:
		_platform(s[0], s[1], s[2], 12.0, true)
	_platform(GALLERY[0], GALLERY[1], GALLERY[2], 14.0, true)
	_platform(LOW_CASE[0], LOW_CASE[1], LOW_CASE[2], -LOW_CASE[2], false)
	# the far end of the wing is solid wall
	_platform(LENGTH, LENGTH + 400.0, -height, height, false)
	var arch_back := WingArchitecture.new()
	arch_back.ws = self
	arch_back.back = true
	arch_back.name = "ArchitectureBack"
	add_child(arch_back)
	var motif := WingMotif.new()
	motif.wing_section = self
	motif.name = "Motif"
	add_child(motif)
	var detail := WingDetail.new()
	detail.ws = self
	detail.name = "Detail"
	add_child(detail)
	var arch_front := WingArchitecture.new()
	arch_front.ws = self
	arch_front.name = "ArchitectureFront"
	add_child(arch_front)
	for i in wing.books.size():
		var book := LibraryBook.new()
		book.data = wing.books[i]
		var st: Array = STATIONS[i]
		book.position = Vector2(x_of(st[0]), st[1] - LECTERN_H)
		book.reach_up = 90.0 + BookCover.height_of(book.data) * 0.5
		book.name = "Book%d" % (i + 1)
		add_child(book)
		books.append(book)
	seal = WingSeal.new()
	seal.wing = wing
	seal.name = "Seal"
	seal.H = height
	seal.position = Vector2(x_of(SEAL_AT), 0)
	add_child(seal)
	add_child(_window_light())
	_make_cases()

## Local x of a point `lx` along the wing from its door.
func x_of(lx: float) -> float:
	return dir * lx

## A span along the wing as a local rect, whichever way the wing runs.
func span(lx0: float, lx1: float, y: float, h: float) -> Rect2:
	var a := x_of(lx0)
	var b := x_of(lx1)
	return Rect2(minf(a, b), y, absf(b - a), h)

func contains(p: Vector2) -> bool:
	var r := span(0.0, LENGTH, -height, height)
	r.position += global_position
	return r.has_point(p)

func _platform(lx0: float, lx1: float, y: float, h: float, one_way: bool) -> void:
	var r := span(lx0, lx1, y, h)
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	c.one_way_collision = one_way
	b.add_child(c)
	add_child(b)

func _window_light() -> PointLight2D:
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
	light.texture_scale = 2.2
	light.position = Vector2(x_of(STATIONS[2][0]), -height * 0.55)
	return light

func _make_cases() -> void:
	# tall bookcases against the back wall, between the stations and the window
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + wing.id
	var lx := 180.0
	var skip := WingArchitecture.skipped(wing.id)
	while lx < LENGTH - 420.0:
		if absf(lx + 100.0 - STATIONS[0][0]) > 160.0 and not (lx in skip):
			var spines := []
			var top := -minf(height - 50.0, CASE_H)
			var rows := int((-top - 20.0) / 56.0)
			for row in rows:
				var base := top + 18.0 + (row + 1) * 56.0
				var x := lx + 10.0
				while x < lx + 190.0:
					var bw := rng.randf_range(7, 14)
					var bh := rng.randf_range(30, 46)
					var c := wing.colour.darkened(rng.randf_range(0.55, 0.78))
					if wing.id == 6 and rng.randf() < 0.65:
						x += bw + rng.randf_range(0.5, 2.5)
						continue   # the Deleted wing's shelves stand mostly empty
					if rng.randf() < (0.3 if wing.id == 6 else 0.06):
						c = Color(0.78, 0.76, 0.72)   # emptied by the Blankness
					spines.append([Rect2(x, base - bh, bw, bh), c])
					x += bw + rng.randf_range(0.5, 2.5)
			_cases.append([lx, lx + 200.0, spines, top])
		lx += 290.0

func _draw() -> void:
	if wing == null:
		return
	var col := wing.colour
	# the wing's back wall is drawn by its architecture, behind this (WingArchitecture)
	# the storey's floor and the ceiling slab above (ground floor is drawn by the room)
	if storey != "ground":
		Textures.rect(self, span(0.0, LENGTH, 0.0, LibraryHeart.SLAB), STONE.darkened(0.4))
		LibraryHeart.walk_edge(self, span(0.0, LENGTH, 0.0, 0.0))
	Textures.rect(self, span(0.0, LENGTH, -height, 26.0), STONE.darkened(0.5))
	# far end wall
	Textures.rect(self, span(LENGTH, LENGTH + 400.0, -height, height + 40.0), STONE.darkened(0.3))
	Textures.rect(self, span(LENGTH, LENGTH + 10.0, -height, height), STONE.lightened(0.05))
	for c in _cases:
		var lx0: float = c[0]
		var top: float = c[3]
		var case_rect := span(lx0, lx0 + 200.0, top, -top)
		Textures.rect(self, case_rect, WOOD.darkened(0.45))
		for sp in c[2]:
			var r: Rect2 = sp[0]
			var a := x_of(r.position.x)
			var b := x_of(r.position.x + r.size.x)
			Painted.book(self, Rect2(minf(a, b), r.position.y, r.size.x, r.size.y), sp[1])
		var rows := int((-top - 20.0) / 56.0)
		for row in rows + 1:
			Textures.rect(self, span(lx0, lx0 + 200.0, top + 18.0 + row * 56.0, 5.0), WOOD)
		Painted.beam(self, span(lx0 - 6.0, lx0 + 206.0, top - 10.0, 16.0), LibraryHeart.LIT)
		# each wing tops its cases with its own sign
		draw_texture_rect_region(Painted.of(LibraryHeart.ART, "crowns"), span(lx0 - 6.0, lx0 + 206.0, top - 62.0, 54.0), Rect2(2, 2 + (wing.id - 1) * 168, 660, 168), col.lerp(Color(0.62, 0.5, 0.4), 0.5))
	_draw_window(col)
	_draw_door(col)
	# the stair of short bookcases and the gallery
	for s in STEPS:
		Textures.rect(self, span(s[0] + 4.0, s[1] - 4.0, s[2] + 12.0, -s[2] - 12.0), WOOD.darkened(0.4))
		Painted.beam(self, span(s[0] - 2.0, s[1] + 2.0, s[2], 16.0), LibraryHeart.LIT)
		_draw_shelf_books(s[0] + 10.0, s[1] - 10.0, s[2] + 12.0, 0.0, col)
		LibraryHeart.walk_edge(self, span(s[0] - 2.0, s[1] + 2.0, s[2], 0.0))
	var g := GALLERY
	Textures.rect(self, span(g[0], g[1], g[2] + 14.0, -g[2] - 14.0), WOOD.darkened(0.35))
	Painted.beam(self, span(g[0] - 6.0, g[1] + 6.0, g[2], 16.0), LibraryHeart.LIT)
	_draw_shelf_books(g[0] + 12.0, g[1] - 12.0, g[2] + 14.0, 0.0, col)
	for k in 4:   # its uprights
		Textures.rect(self, span(g[0] + k * 137.0, g[0] + k * 137.0 + 9.0, g[2] + 14.0, -g[2] - 14.0), WOOD)
	LibraryHeart.walk_edge(self, span(g[0] - 6.0, g[1] + 6.0, g[2], 0.0))
	var lc := LOW_CASE
	Textures.rect(self, span(lc[0], lc[1], lc[2], -lc[2]), WOOD.darkened(0.3))
	Painted.beam(self, span(lc[0] - 4.0, lc[1] + 4.0, lc[2], 14.0), LibraryHeart.LIT)
	LibraryHeart.walk_edge(self, span(lc[0] - 4.0, lc[1] + 4.0, lc[2], 0.0))
	for k in 8:
		Painted.book(self, span(lc[0] + 8.0 + k * 13.0, lc[0] + 20.0 + k * 13.0, lc[2] + 16.0, 40.0), col.darkened(0.6 + 0.04 * (k % 3)))
	var d := DAIS
	Textures.rect(self, span(d[0], d[1], d[2], -d[2]), STONE)
	LibraryHeart.walk_edge(self, span(d[0], d[1], d[2], 0.0))
	for st in STATIONS:
		_draw_lectern(st[0], st[1], col)
	_draw_details(col)

## Small things that make a wing feel used, in the same flat style: ceiling beams with old webs,
## floor seams, a rug in the wing's colour before each reading stand, candles, books left out.
func _draw_details(col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + wing.id
	var bx := 200.0
	while bx < LENGTH - 100.0:
		Textures.rect(self, span(bx, bx + 26.0, -height + 26.0, 18.0), WOOD.darkened(0.2))
		Textures.rect(self, span(bx - 6.0, bx + 32.0, -height + 40.0, 6.0), WOOD.darkened(0.35))
		if rng.randf() < 0.5:
			var c := Vector2(x_of(bx + 26.0), -height + 44.0)
			var d := 1.0 if x_of(1.0) > x_of(0.0) else -1.0
			for k in 4:
				var a := k / 3.0 * PI * 0.5
				draw_line(c, c + Vector2(cos(a) * d, sin(a)) * 44.0, Color(0.8, 0.78, 0.74, 0.14), 1.0)
		bx += 360.0
	for k in int(LENGTH / 120.0):
		var x := x_of(60.0 + k * 120.0 + (k % 2) * 30.0)
		draw_line(Vector2(x, 4), Vector2(x - 6, 22), Color(0, 0, 0, 0.3), 1.5)
	for st in STATIONS:
		var r := span(st[0] - 70.0, st[0] + 70.0, st[1] - 3.0, 4.0)
		Textures.rect(self, r, col.darkened(0.55))
		Textures.rect(self, Rect2(r.position.x, r.position.y, r.size.x, 1.5), col.darkened(0.3))
	for c in _cases:
		var lx0: float = c[0]
		var top: float = c[3]
		if rng.randf() < 0.6:
			var cx := x_of(lx0 + rng.randf_range(30.0, 170.0))
			var base := top - 10.0
			SoftGlow.paint(self, Vector2(cx, base - 22.0), 40.0, Color(1.0, 0.75, 0.4, 0.35))
			Textures.rect(self, Rect2(cx - 3, base - 16, 6, 16), Color(0.86, 0.8, 0.68))
			Flames.light(self, to_global(Vector2(cx, base - 16.0)))
		if rng.randf() < 0.5:
			var px := x_of(lx0 + 210.0 + rng.randf_range(0.0, 50.0))
			var y := 0.0
			for k in 2 + rng.randi() % 3:
				var w := rng.randf_range(30, 46)
				var h := rng.randf_range(7, 10)
				var bc := col.darkened(rng.randf_range(0.45, 0.7))
				Textures.rect(self, Rect2(px - w * 0.5 + rng.randf_range(-5, 5), y - h, w, h), bc)
				Textures.rect(self, Rect2(px - w * 0.5 + 2, y - h + 2, w - 4, 2), Color(0.82, 0.78, 0.68, 0.6))
				y -= h

## Rows of books filling a case between two heights, dimmer than the tall cases behind so the
## surfaces to stand on stay the clearest thing.
func _draw_shelf_books(lx0: float, lx1: float, top: float, bottom: float, col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(lx0) + wing.id
	var rows := maxi(1, int((bottom - top) / 54.0))
	var step := (bottom - top) / rows
	for row in rows:
		var base := top + (row + 1) * step - 4.0
		Textures.rect(self, span(lx0, lx1, base, 4.0), WOOD)
		var x := lx0
		while x < lx1 - 13.0:
			var w := rng.randf_range(7, 13)
			var h := rng.randf_range(0.55, 0.82) * step
			var c := col.darkened(rng.randf_range(0.66, 0.82))
			if rng.randf() < (0.3 if wing.id == 6 else 0.04):
				c = Color(0.5, 0.49, 0.46)
			Painted.book(self, span(x, x + w, base - h, h), c)
			x += w + rng.randf_range(0.5, 2.0)

## The wing's round window above its last book.
func _draw_window(col: Color) -> void:
	var c := Vector2(x_of(STATIONS[2][0]), -height * 0.6)
	SoftGlow.paint(self, c, 230.0, Color(col, 0.4))
	draw_texture_rect_region(Painted.of(LibraryHeart.ART, "roses"), Rect2(c - Vector2(142, 142), Vector2(284, 284)), Rect2(2 + (wing.id - 1) % 3 * 900, 2 + (wing.id - 1) / 3 * 900, 900, 900))

## The door frame on the hall side, with the wing's name over it.
func _draw_door(col: Color) -> void:
	var cx := x_of(-4.0)
	var top := -DOOR_H
	# through the arch, from the hall already, the place the wing is
	var way := PackedVector2Array([Vector2(cx - 62.0, 0), Vector2(cx - 62.0, top + 72.0)])
	for k in 17:
		way.append(Vector2(cx, top + 72.0) + Vector2.from_angle(PI + PI * k / 16.0) * 62.0)
	way.append(Vector2(cx + 62.0, 0))
	var place := Painted.of(LibraryHeart.ART, "wing%d" % wing.id)
	var uvs := PackedVector2Array()
	for p in way:
		uvs.append(Vector2((p.x - cx) * dir + 330.0, 520.0 + p.y) * LibraryHeart.FINE / place.get_size())
	draw_colored_polygon(way, Color(0.8, 0.8, 0.8) if LibraryManager.wing_open(wing.id) else Color(0.34, 0.33, 0.36), uvs, place)
	draw_texture_rect(Painted.of(LibraryHeart.ART, "door"), Rect2(cx - 90.0, top - 22.0, 180.0, 24.0 - top), false, col.lerp(Color(0.55, 0.42, 0.32), 0.45))
	var name := wing.display_name()
	# off the archive the name hangs close to the door, clear of the winding stair's ledges
	var tx := x_of(-110.0 if storey == "lower" else -200.0)
	var w := _font.get_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, -1, 30).x
	draw_string(_font, Vector2(tx - w * 0.5, top - 30.0), name, HORIZONTAL_ALIGNMENT_CENTER, -1, 30, col)
	draw_line(Vector2(tx - w * 0.5, top - 18.0), Vector2(tx + w * 0.5, top - 18.0), col * Color(1, 1, 1, 0.5), 1.5)

## A carved reading stand; the book stands on its top.
func _draw_lectern(lx: float, y: float, col: Color) -> void:
	var x := x_of(lx)
	var top := y - LECTERN_H
	var stand := PackedVector2Array([
		Vector2(x - 18, y), Vector2(x - 8, top + 10), Vector2(x - 26, top + 2), Vector2(x - 24, top - 4),
		Vector2(x + 24, top - 4), Vector2(x + 26, top + 2), Vector2(x + 8, top + 10), Vector2(x + 18, y),
	])
	draw_colored_polygon(stand, WOOD)
	draw_polyline(stand + PackedVector2Array([stand[0]]), WOOD.lightened(0.15), 1.5)
	draw_line(Vector2(x - 24, top - 4), Vector2(x + 24, top - 4), col.darkened(0.3), 2.0)
	SoftGlow.paint(self, Vector2(x, top - 26.0), 80.0, Color(col, 0.28))
