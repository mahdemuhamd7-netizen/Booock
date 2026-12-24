class_name BookCover
## How each of the eighteen books looks as an object: its size (its world's weight, from the layout),
## its shape, the binding of its wing and the mark on its cover, taken from its title.
## Drawn in code into any CanvasItem, standing on y = 0. See docs/BOOK_DESIGN_GUIDE.md.

enum State { LOCKED, AVAILABLE, IN_PROGRESS, COMPLETED }
const STATE_NAME := ["مقفول", "متاح", "بالطريق", "مكتمل"]
const STATE_COLOUR: Array[Color] = [Color(0.55, 0.54, 0.52), Color(0.62, 0.82, 0.95), Color(0.93, 0.45, 0.36), Color(0.97, 0.76, 0.44)]

const GOLD := Color(0.97, 0.74, 0.44)
const PAGE := Color(0.93, 0.89, 0.8)
const SILVER := Color(0.78, 0.8, 0.84)
const INK := Color(0.03, 0.025, 0.03)
const LAYOUT := preload("res://resources/library/library_layout.gd")

## width as a share of height, and the mark on the cover
const STYLE := {
	&"wing1_book1": [0.74, "clock"], &"wing1_book2": [0.62, "sunset"], &"wing1_book3": [0.66, "dawn"],
	&"wing2_book1": [0.6, "shadow"], &"wing2_book2": [0.58, "flame"], &"wing2_book3": [0.7, "mirror"],
	&"wing3_book1": [0.64, "names"], &"wing3_book2": [0.72, "city"], &"wing3_book3": [0.82, "letter"],
	&"wing4_book1": [0.68, "crown"], &"wing4_book2": [0.74, "gear"], &"wing4_book3": [0.66, "waves"],
	&"wing5_book1": [0.7, "flower"], &"wing5_book2": [0.6, "eye"], &"wing5_book3": [0.62, "doors"],
	&"wing6_book1": [0.64, "quill"], &"wing6_book2": [0.7, "blank"], &"wing6_book3": [0.72, "seed"],
}

static func state_of(data: BookData) -> State:
	if not BookManager.is_open(data):
		return State.LOCKED
	var st: Dictionary = ProgressManager.book(data.id)
	if st.completed:
		return State.COMPLETED
	if st.entered:
		return State.IN_PROGRESS
	return State.AVAILABLE

## Height on screen in pixels.
static func height_of(data: BookData) -> float:
	return float(LAYOUT.BOOK_HEIGHT.get(data.id, 60))

## Draws the book standing with its foot at `at`, `h` tall. `opening` 0..1 lifts its cover a little
## (the Wanderer is near); `t` is time, for the slow breath of its light.
static func draw(ci: CanvasItem, data: BookData, at: Vector2, h: float, state: State, opening: float, t: float) -> void:
	var st: Array = STYLE.get(data.id, [0.68, ""])
	var w := h * float(st[0])
	var wid := data.wing_id
	var c := data.cover_colour
	if state == State.LOCKED:
		c = c.darkened(0.5).lerp(Color(0.2, 0.2, 0.2), 0.3)
	var thick := maxf(5.0, h * 0.1)
	var x0 := at.x - w * 0.5
	var top := at.y - h
	# its light: none when sealed, a slow breath when it waits, steady and warm once its world is done
	var glow := 0.0
	match state:
		State.AVAILABLE: glow = 0.35 + 0.25 * sin(t * 1.6)
		State.IN_PROGRESS: glow = 0.4 + 0.15 * sin(t * 2.4)
		State.COMPLETED: glow = 0.7
	glow = maxf(glow, opening)
	if glow > 0.0:
		for k in 3:
			ci.draw_circle(Vector2(at.x, top + h * 0.5), h * (0.55 + k * 0.2), GOLD * Color(1, 1, 1, 0.045 * glow))
	# back cover and the block of pages seen at its side
	ci.draw_rect(Rect2(x0 + thick * 0.6, top - 2.0, w, h), c.darkened(0.55))
	ci.draw_rect(Rect2(x0 + w - 1.0, top + 2.0, thick * 0.6 + 1.0, h - 4.0), PAGE.darkened(0.2))
	for k in int(h / 6.0):
		ci.draw_line(Vector2(x0 + w, top + 4.0 + k * 6.0), Vector2(x0 + w + thick * 0.6, top + 4.0 + k * 6.0), PAGE.darkened(0.4), 1.0)
	# the front cover, swinging open a little about its spine when the Wanderer comes near
	var swing := cos(opening * 0.9)
	var fw := w * swing
	if opening > 0.01:
		# the first page, lit from within
		ci.draw_rect(Rect2(x0 + fw, top + 2.0, w - fw, h - 4.0), PAGE)
		for k in 5:
			var ly := top + h * 0.22 + k * h * 0.12
			ci.draw_line(Vector2(x0 + fw + 3.0, ly), Vector2(x0 + w - 3.0, ly), GOLD.darkened(0.3) * Color(1, 1, 1, 0.7 * opening), 1.2)
	var cover := Rect2(x0, top, fw, h)
	ci.draw_rect(cover.grow(1.0), c.darkened(0.45))
	ci.draw_rect(cover, c)
	ci.draw_rect(Rect2(x0, top, maxf(3.0, w * 0.1), h), c.darkened(0.25))   # spine edge
	_binding(ci, wid, data.id, cover, c, state)
	var s := minf(fw, h * 0.66) * 0.42
	_mark(ci, String(st[1]), cover.get_center() + Vector2(w * 0.04, -h * 0.04), s, c, state, t)
	# what its state looks like on the book itself
	match state:
		State.LOCKED:
			# held shut by a chain and a small lock
			var chain := Color(0.35, 0.34, 0.33)
			var y := top + h * 0.56
			ci.draw_line(Vector2(x0 - 3.0, y - 4.0), Vector2(x0 + w + thick * 0.6 + 3.0, y + 4.0), chain, 3.0)
			ci.draw_line(Vector2(x0 - 3.0, y + 4.0), Vector2(x0 + w + thick * 0.6 + 3.0, y - 4.0), chain, 3.0)
			ci.draw_rect(Rect2(at.x - 5.0, y - 3.0, 10.0, 9.0), chain.lightened(0.15))
			ci.draw_arc(Vector2(at.x, y - 3.0), 3.5, PI, TAU, 8, chain.lightened(0.15), 2.0)
		State.IN_PROGRESS:
			# a ribbon marks the page where the Wanderer left it
			var rx := x0 + fw * 0.7
			ci.draw_colored_polygon(PackedVector2Array([Vector2(rx, top + h), Vector2(rx + 6.0, top + h), Vector2(rx + 6.0, top + h + 14.0),
				Vector2(rx + 3.0, top + h + 10.0), Vector2(rx, top + h + 14.0)]), Color(0.75, 0.18, 0.14))
		State.COMPLETED:
			# a gold rim and a wax seal: this world is finished
			ci.draw_rect(cover.grow(1.0), GOLD, false, 1.5)
			var sc := Vector2(x0 + fw - 7.0, top + h - 9.0)
			ci.draw_circle(sc, 6.0, Color(0.62, 0.12, 0.1))
			ci.draw_circle(sc, 3.0, GOLD.darkened(0.2))

## The binding of each wing: bronze corners, black leather and silver clasp, pale cloth and a label,
## riveted copper, starry velvet, torn and ink stained (and the Ink Seed bound in gold on black).
static func _binding(ci: CanvasItem, wid: int, id: StringName, r: Rect2, c: Color, state: State) -> void:
	var dim := 0.4 if state == State.LOCKED else 1.0
	match wid:
		1:
			var b := Color(0.72, 0.5, 0.26) * Color(1, 1, 1, dim)
			var k := minf(r.size.x, r.size.y) * 0.22
			for p in [[r.position, Vector2(k, 0), Vector2(0, k)], [Vector2(r.end.x, r.position.y), Vector2(-k, 0), Vector2(0, k)],
					[Vector2(r.position.x, r.end.y), Vector2(k, 0), Vector2(0, -k)], [r.end, Vector2(-k, 0), Vector2(0, -k)]]:
				ci.draw_colored_polygon(PackedVector2Array([p[0], p[0] + p[1], p[0] + p[2]]), b)
		2:
			ci.draw_rect(Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4)), Color(0.6, 0.5, 0.8, 0.5 * dim), false, 1.0)
			ci.draw_rect(Rect2(Vector2(r.end.x - 4.0, r.get_center().y - 5.0), Vector2(6.0, 10.0)), SILVER * Color(1, 1, 1, dim))
		3:
			ci.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.12, r.size.x, 3.0), SILVER * Color(1, 1, 1, 0.8 * dim))
			ci.draw_rect(Rect2(r.position.x, r.end.y - r.size.y * 0.12 - 3.0, r.size.x, 3.0), SILVER * Color(1, 1, 1, 0.8 * dim))
			ci.draw_rect(Rect2(r.get_center() + Vector2(-r.size.x * 0.28, r.size.y * 0.24), Vector2(r.size.x * 0.56, r.size.y * 0.1)), PAGE * Color(1, 1, 1, 0.75 * dim))
		4:
			var cu := Color(0.72, 0.44, 0.24) * Color(1, 1, 1, dim)
			ci.draw_rect(r.grow(-2.0), cu, false, 2.0)
			for p in [r.position + Vector2(5, 5), Vector2(r.end.x - 5, r.position.y + 5), Vector2(r.position.x + 5, r.end.y - 5), r.end - Vector2(5, 5)]:
				ci.draw_circle(p, 1.8, cu.lightened(0.3))
		5:
			for k in 9:
				var p := r.position + Vector2(fmod(k * 37.0 + 5.0, r.size.x - 6.0) + 3.0, fmod(k * 53.0 + 7.0, r.size.y - 6.0) + 3.0)
				ci.draw_circle(p, 0.9 + (k % 2) * 0.6, Color(1.0, 0.92, 1.0, 0.6 * dim))
		6:
			if id == &"wing6_book3":
				ci.draw_rect(r.grow(-2.0), GOLD * Color(1, 1, 1, 0.8 * dim), false, 2.0)
				ci.draw_rect(r.grow(-6.0), GOLD.darkened(0.4) * Color(1, 1, 1, 0.6 * dim), false, 1.0)
			else:
				# a corner torn away, and a blot
				ci.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x, r.end.y - r.size.y * 0.3), r.end, Vector2(r.end.x - r.size.x * 0.35, r.end.y)]), Color(0.04, 0.035, 0.03))
				ci.draw_circle(r.position + r.size * Vector2(0.3, 0.25), r.size.x * 0.12, INK * Color(1, 1, 1, 0.8))

## The mark of each book, from its title.
static func _mark(ci: CanvasItem, mark: String, c: Vector2, s: float, cover: Color, state: State, t: float) -> void:
	var g := GOLD if state != State.LOCKED else GOLD.darkened(0.6)
	var w := maxf(1.2, s * 0.09)
	match mark:
		"clock":
			ci.draw_arc(c, s, 0.0, TAU, 24, g, w)
			for k in 4:
				var a := k * TAU / 4.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.75, c + Vector2(cos(a), sin(a)) * s * 0.95, g, w)
			ci.draw_line(c, c + Vector2(0, -s * 0.7), g, w)
			ci.draw_line(c, c + Vector2(s * 0.45, -s * 0.2), g, w)
		"sunset":
			ci.draw_arc(c + Vector2(0, s * 0.3), s * 0.7, PI, TAU, 16, g, w)
			ci.draw_line(c + Vector2(-s, s * 0.3), c + Vector2(s, s * 0.3), g, w)
			ci.draw_line(c + Vector2(s * 0.5, -s * 0.6), c + Vector2(-s * 0.5, -s * 0.6), g, w)
			ci.draw_line(c + Vector2(-s * 0.5, -s * 0.6), c + Vector2(-s * 0.25, -s * 0.8), g, w)
		"dawn":
			ci.draw_arc(c + Vector2(0, s * 0.3), s * 0.7, PI, TAU, 16, g, w)
			ci.draw_line(c + Vector2(-s, s * 0.3), c + Vector2(s, s * 0.3), g, w)
			for k in 5:
				var a := PI + PI * (k + 0.5) / 5.0
				ci.draw_line(c + Vector2(0, s * 0.3) + Vector2(cos(a), sin(a)) * s * 0.85, c + Vector2(0, s * 0.3) + Vector2(cos(a), sin(a)) * s * 1.05, g, w)
			ci.draw_line(c + Vector2(-s * 0.5, -s * 0.95), c + Vector2(s * 0.5, -s * 0.95), g, w)
			ci.draw_line(c + Vector2(s * 0.5, -s * 0.95), c + Vector2(s * 0.25, -s * 1.15), g, w)
		"shadow":
			ci.draw_circle(c + Vector2(0, -s * 0.55), s * 0.2, g)
			ci.draw_line(c + Vector2(0, -s * 0.35), c + Vector2(0, s * 0.3), g, w * 1.5)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, s * 0.3), c + Vector2(s * 0.15, s * 0.3), c + Vector2(s * 1.0, s * 0.8), c + Vector2(s * 0.7, s * 0.85)]), INK)
		"flame":
			var f := 1.0 + 0.08 * sin(t * 9.0)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.9 * f), c + Vector2(s * 0.35, -s * 0.1), c + Vector2(0, s * 0.25), c + Vector2(-s * 0.35, -s * 0.1)]), g)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.15, s * 0.3), Vector2(s * 0.3, s * 0.6)), PAGE * Color(1, 1, 1, 0.8))
		"mirror":
			var pts := PackedVector2Array()
			for k in 21:
				var a := k * TAU / 20.0
				pts.append(c + Vector2(cos(a) * s * 0.55, sin(a) * s * 0.9))
			ci.draw_colored_polygon(pts, INK)
			ci.draw_polyline(pts, g, w)
		"names":
			for k in 4:
				var y := c.y - s * 0.6 + k * s * 0.4
				ci.draw_line(Vector2(c.x - s * 0.7, y), Vector2(c.x - s * 0.1, y), g, w)
				if k % 2 == 0:
					ci.draw_line(Vector2(c.x + s * 0.05, y), Vector2(c.x + s * 0.7, y), g, w)
		"city":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.7), c + Vector2(-s, 0), c + Vector2(-s * 0.6, -s * 0.3), c + Vector2(-s * 0.2, 0),
				c + Vector2(-s * 0.2, -s * 0.4), c + Vector2(s * 0.3, -s * 0.4), c + Vector2(s * 0.3, s * 0.1), c + Vector2(s, s * 0.1), c + Vector2(s, s * 0.7)]), g)
			ci.draw_arc(c + Vector2(s * 0.6, -s * 0.8), s * 0.22, PI * 0.6, PI * 1.9, 10, g, w)
		"letter":
			var r := Rect2(c - Vector2(s, s * 0.6), Vector2(s * 2.0, s * 1.2))
			ci.draw_rect(r, g, false, w)
			ci.draw_line(r.position, r.get_center() + Vector2(0, s * 0.1), g, w)
			ci.draw_line(Vector2(r.end.x, r.position.y), r.get_center() + Vector2(0, s * 0.1), g, w)
		"crown":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s, s * 0.5), c + Vector2(-s, -s * 0.3), c + Vector2(-s * 0.5, s * 0.1), c + Vector2(0, -s * 0.7),
				c + Vector2(s * 0.5, s * 0.1), c + Vector2(s, -s * 0.3), c + Vector2(s, s * 0.5)]), Color(0.6, 0.85, 0.95, 0.8) if state != State.LOCKED else g)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s, s * 0.5), c + Vector2(s, s * 0.5)]), g, w)
		"gear":
			var pts := PackedVector2Array()
			for k in 16:
				var a := k * PI / 8.0 + t * 0.4
				pts.append(c + Vector2(cos(a), sin(a)) * (s if k % 2 == 0 else s * 0.78))
			ci.draw_colored_polygon(pts, g)
			ci.draw_circle(c, s * 0.3, cover)
		"waves":
			for k in 3:
				var pts := PackedVector2Array()
				for j in 9:
					var x := -s + j * s * 0.25
					pts.append(c + Vector2(x, -s * 0.5 + k * s * 0.45 - sin(j * 1.2) * s * 0.15))
				ci.draw_polyline(pts, g, w)
		"flower":
			for k in 5:
				var a := k * TAU / 5.0 - PI * 0.5
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.4 + Vector2(0, -s * 0.2), s * 0.28, g)
			ci.draw_circle(c + Vector2(0, -s * 0.2), s * 0.2, cover)
			ci.draw_line(c + Vector2(0, s * 0.2), c + Vector2(0, s * 0.95), g, w)
		"eye":
			var pts := PackedVector2Array()
			for k in 17:
				var a := k * TAU / 16.0
				pts.append(c + Vector2(cos(a) * s, sin(a) * s * 0.45))
			ci.draw_polyline(pts, g, w)
			ci.draw_circle(c, s * 0.25, g)
			for k in 3:
				var p := c + Vector2(-s * 0.7 + k * s * 0.7, -s * 0.85)
				ci.draw_line(p - Vector2(s * 0.12, 0), p + Vector2(s * 0.12, 0), g, w * 0.8)
				ci.draw_line(p - Vector2(0, s * 0.12), p + Vector2(0, s * 0.12), g, w * 0.8)
		"doors":
			for k in 7:
				var x := c.x - s + k * s * 0.33
				ci.draw_rect(Rect2(x - s * 0.1, c.y - s * 0.4, s * 0.2, s * 0.9), g, false, maxf(1.0, w * 0.7))
		"quill":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.7, -s * 0.9), c + Vector2(s * 0.2, -s * 0.2), c + Vector2(-s * 0.5, s * 0.6), c + Vector2(s * 0.05, -s * 0.35)]), g)
			ci.draw_line(c + Vector2(-s * 0.5, s * 0.6), c + Vector2(-s * 0.7, s * 0.9), g, w)
			ci.draw_arc(c + Vector2(-s * 0.35, -s * 0.55), s * 0.22, PI, TAU * 0.9, 8, g, w)
		"blank":
			ci.draw_rect(Rect2(c - Vector2(s * 0.6, s * 0.8), Vector2(s * 1.2, s * 1.6)), PAGE * Color(1, 1, 1, 0.9 if state != State.LOCKED else 0.4))
		"seed":
			var pts := PackedVector2Array([c + Vector2(0, -s * 0.9)])
			for k in 11:
				var a := k * PI / 10.0
				pts.append(c + Vector2(cos(a) * s * 0.5, s * 0.25 + sin(a) * s * 0.5))
			ci.draw_colored_polygon(pts, INK)
			ci.draw_polyline(pts + PackedVector2Array([pts[0]]), g, w)
			ci.draw_line(c + Vector2(0, s * 0.2), c + Vector2(0, -s * 0.15), Color(0.5, 0.8, 0.45, 0.9), w)
			ci.draw_circle(c + Vector2(s * 0.1, -s * 0.2), s * 0.1, Color(0.5, 0.8, 0.45, 0.9))
