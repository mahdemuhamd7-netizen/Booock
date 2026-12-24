extends SceneTree
## Draws the library's plan to scale from LibraryLayout, to docs/plan/library_layout.png.
## xvfb-run godot --path . --resolution 1600x1000 -s tools/draw_library_layout.gd

const OUT := "res://docs/plan/library_layout.png"

class Plan extends Node2D:
	const L := preload("res://resources/library/library_layout.gd")
	const GOLD := Color(0.95, 0.72, 0.42)
	const INK := Color(0.9, 0.87, 0.8)
	const DIM := Color(0.6, 0.56, 0.5)
	const WING_COL := {1: Color(0.85, 0.62, 0.32), 2: Color(0.6, 0.45, 0.85), 3: Color(0.72, 0.82, 0.95),
		4: Color(0.8, 0.52, 0.3), 5: Color(0.85, 0.7, 0.95), 6: Color(0.9, 0.9, 0.88)}
	const WING_NAME := {1: "١. الزمن", 2: "٢. الظلال", 3: "٣. الذاكرة", 4: "٤. المادة", 5: "٥. الأحلام", 6: "٦. المحذوف"}
	var font: Font
	var bold: Font
	var s := 1400.0 / 8400.0
	var o := Vector2(40, 150)

	func _ready() -> void:
		font = load("res://resources/fonts/Amiri-Regular.ttf")
		bold = load("res://resources/fonts/Amiri-Bold.ttf")

	func p(w: Vector2) -> Vector2:
		return o + Vector2(w.x, w.y - L.TOP) * s

	func r(w: Rect2) -> Rect2:
		return Rect2(p(w.position), w.size * s)

	func label(at: Vector2, t: String, size := 18, c := INK, f: Font = null) -> void:
		var ff := f if f else font
		var w := ff.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x
		draw_string(ff, at - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_CENTER, -1, size, c)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1600, 1000), Color(0.05, 0.045, 0.04))
		label(Vector2(800, 50), "مخطط المكتبة بالقياس (منظر جانبي)", 32, GOLD, bold)
		label(Vector2(800, 88), "كل الأرقام من resources/library/library_layout.gd", 16, DIM)
		# the whole building
		draw_rect(r(Rect2(0, L.TOP, L.WIDTH, L.BOTTOM - L.TOP)), Color(0.09, 0.08, 0.07))
		# storeys
		for id in L.STOREYS:
			var y: float = L.STOREYS[id][1]
			draw_line(p(Vector2(0, y)), p(Vector2(L.WIDTH, y)), Color(0.32, 0.28, 0.24), 1.5)
			draw_string(font, p(Vector2(L.WIDTH, y)) + Vector2(8, 5), L.STOREYS[id][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
		# hall and archive hall
		draw_rect(r(L.HALL), Color(0.2, 0.16, 0.12))
		draw_rect(r(L.HALL), GOLD, false, 2.0)
		draw_rect(r(L.ARCHIVE_HALL), Color(0.15, 0.14, 0.15))
		draw_rect(r(L.ARCHIVE_HALL), DIM, false, 1.5)
		label(p(Vector2(L.HALL_CENTRE_X, -1060)), "القاعة المركزية", 20, GOLD, bold)
		label(p(Vector2(L.HALL_CENTRE_X, 1000)), "قاعة الأرشيف", 17, INK)
		# wings
		for id in L.WINGS:
			var wd: Array = L.WINGS[id]
			var fy: float = L.STOREYS[wd[0]][1]
			var x0 := minf(wd[2], wd[3])
			var wr := Rect2(x0, fy - 520.0, absf(wd[3] - wd[2]), 520.0)
			var col: Color = WING_COL[id]
			draw_rect(r(wr), col.darkened(0.75))
			draw_rect(r(wr), col, false, 2.0)
			label(r(wr).get_center() + Vector2(0, -4), WING_NAME[id], 20, col.lightened(0.2), bold)
			# its three book stands
			for st in L.STANDS:
				var bx: float = wd[2] + wd[1] * st[0]
				draw_circle(p(Vector2(bx, fy + st[1])), 4.0, col.lightened(0.3))
			# door
			draw_rect(r(Rect2(wd[2] - 8.0, fy - 320.0, 16.0, 320.0)), col)
		# stairs, bridges, lift
		for k in L.STAIRS:
			var st: Rect2 = L.STAIRS[k][0]
			var rr := r(st)
			var n := int(st.size.y / 70.0)
			for i in n:
				var y := rr.end.y - (i + 1) * rr.size.y / n
				var x := rr.position.x + (0.2 if i % 2 == 0 else 0.55) * rr.size.x
				draw_line(Vector2(x, y), Vector2(x + rr.size.x * 0.25, y), DIM, 2.0)
		for k in L.BRIDGES:
			var br: Rect2 = L.BRIDGES[k]
			draw_rect(r(Rect2(br.position, Vector2(br.size.x, 30))), Color(0.55, 0.5, 0.42))
		var lx: float = L.LIFT.x
		draw_line(p(Vector2(lx, 620)), p(Vector2(lx, 1740)), Color(0.75, 0.68, 0.55), 3.0)
		draw_string(font, p(Vector2(lx, 1480)) + Vector2(8, 0), "مصعد", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
		# astral index and start
		var ai := p(L.ASTRAL_INDEX)
		draw_arc(ai, 22, 0, TAU, 32, GOLD, 2.0)
		draw_arc(ai, 14, 0.5, TAU - 0.5, 32, GOLD.darkened(0.2), 1.5)
		draw_rect(Rect2(ai - Vector2(3, 5), Vector2(6, 10)), INK)
		label(ai + Vector2(0, -30), "الفهرس الفلكي", 15, GOLD)
		var stp := p(L.START)
		draw_circle(stp, 6, Color(0.55, 0.9, 0.55))
		label(stp + Vector2(0, -14), "البداية", 15, Color(0.55, 0.9, 0.55))
		# people
		var names := {"index_keeper": "حارس الفهرس", "memory_scribe": "ناسخة الذكريات", "page_merchant": "بائع الصفحات",
			"lantern_bearer": "حامل المصباح", "last_knight": "مكان الفارس الأخير"}
		for k in L.PEOPLE:
			var pp: Array = L.PEOPLE[k]
			var at := p(Vector2(pp[1], L.STOREYS[pp[0]][1]))
			draw_rect(Rect2(at - Vector2(3, 10), Vector2(6, 10)), Color(0.95, 0.85, 0.6))
			label(at + Vector2(0, 20), names[k], 14, INK)
		# hidden places
		for k in L.HIDDEN:
			var hr: Rect2 = L.HIDDEN[k][0]
			var rr := r(hr)
			for i in int(rr.size.x / 6.0):
				draw_line(rr.position + Vector2(i * 6.0, 0), rr.position + Vector2(i * 6.0 + 3.0, 0), Color(0.85, 0.85, 0.85), 1.5)
				draw_line(rr.position + Vector2(i * 6.0, rr.size.y), rr.position + Vector2(i * 6.0 + 3.0, rr.size.y), Color(0.85, 0.85, 0.85), 1.5)
		# legend
		var ly := 760.0
		draw_circle(Vector2(1460, ly), 4, INK)
		draw_string(font, Vector2(1200, ly + 6), "منصة كتاب", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
		draw_line(Vector2(1440, ly + 28), Vector2(1480, ly + 28), Color(0.85, 0.85, 0.85), 1.5)
		draw_string(font, Vector2(1200, ly + 34), "مكان مخفي", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
		draw_rect(Rect2(1452, ly + 46, 16, 16), Color(0.55, 0.5, 0.42))
		draw_string(font, Vector2(1200, ly + 62), "جسر أو شرفة", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)

func _initialize() -> void:
	var p := Plan.new()
	p.scale = Vector2.ONE * 0.8   # the project stretches its 1280x720 base to the window
	root.add_child(p)
	_shot.call_deferred()

func _shot() -> void:
	for i in 8:
		await process_frame
	root.get_texture().get_image().save_png(OUT)
	quit()
