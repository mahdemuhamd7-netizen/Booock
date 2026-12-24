extends SceneTree
## Draws the proposed plan of the library (side view, storeys) to docs/plan/library_plan.png.
## xvfb-run godot --path . --resolution 1600x1000 -s tools/draw_library_plan.gd

const OUT := "res://docs/plan/library_plan.png"

class Plan extends Node2D:
	var font: Font
	var bold: Font
	const GOLD := Color(0.95, 0.72, 0.42)
	const INK := Color(0.9, 0.87, 0.8)
	const DIM := Color(0.6, 0.56, 0.5)

	func _ready() -> void:
		font = load("res://resources/fonts/Amiri-Regular.ttf")
		bold = load("res://resources/fonts/Amiri-Bold.ttf")

	func label(p: Vector2, s: String, size := 22, c := INK, f: Font = null) -> void:
		var ff := f if f else font
		var w := ff.get_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, -1, size).x
		draw_string(ff, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_CENTER, -1, size, c)

	func box(r: Rect2, col: Color, title: String, sub := "") -> void:
		draw_rect(r, col.darkened(0.7))
		draw_rect(r, col, false, 3.0)
		label(r.get_center() + Vector2(0, -2 if sub != "" else 8), title, 24, col.lightened(0.3), bold)
		if sub != "":
			label(r.get_center() + Vector2(0, 28), sub, 18, DIM)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1600, 1000), Color(0.05, 0.045, 0.04))
		label(Vector2(800, 52), "مخطط المكتبة المقترح (منظر جانبي، الطوابق)", 34, GOLD, bold)
		# storey lines
		var ys := {"العلوي": 250.0, "الأرضي": 500.0, "السفلي": 700.0, "الأرشيف العميق": 900.0}
		for k in ys:
			draw_line(Vector2(60, ys[k]), Vector2(1540, ys[k]), Color(0.3, 0.27, 0.24), 2.0)
			label(Vector2(1460, ys[k] + 26), "الطابق " + k if k != "الأرشيف العميق" else k, 18, DIM)
		# grand archive
		var hall := Rect2(560, 110, 480, 590)
		draw_rect(hall, Color(0.16, 0.13, 0.1))
		draw_rect(hall, GOLD, false, 3.0)
		label(Vector2(800, 150), "القاعة المركزية", 28, GOLD, bold)
		# astral index over the stone index
		draw_arc(Vector2(800, 330), 70, 0, TAU, 48, GOLD, 3.0)
		draw_arc(Vector2(800, 330), 48, 0.4, TAU - 0.4, 48, GOLD.darkened(0.2), 2.0)
		draw_rect(Rect2(786, 314, 28, 34), INK)
		label(Vector2(800, 428), "الفهرس الفلكي فوق الفهرس الحجري", 18, INK)
		draw_rect(Rect2(770, 440, 60, 58), Color(0.35, 0.3, 0.26))
		label(Vector2(700, 490), "حارس الفهرس", 17, DIM)
		# start point
		draw_circle(Vector2(640, 492), 9, Color(0.6, 0.9, 0.6))
		label(Vector2(640, 470), "البداية", 17, Color(0.6, 0.9, 0.6))
		# stairs and bridge
		for x in [600.0, 1000.0]:
			for k in 6:
				draw_line(Vector2(x - 18, 480 - k * 40), Vector2(x + 18, 480 - k * 40), DIM, 3.0)
		label(Vector2(800, 236), "جسر علوي", 18, DIM)
		draw_line(Vector2(580, 250), Vector2(1020, 250), DIM, 4.0)
		label(Vector2(1065, 560), "مصعد", 18, DIM)
		draw_line(Vector2(1045, 500), Vector2(1045, 900), Color(0.5, 0.45, 0.4), 3.0)
		# wings
		box(Rect2(110, 150, 420, 90), Color(0.85, 0.62, 0.32), "١. جناح الزمن", "أعلى اليسار، مفتوح من البداية")
		box(Rect2(110, 400, 420, 90), Color(0.55, 0.42, 0.78), "٢. جناح الظلال", "اليسار")
		box(Rect2(110, 605, 420, 90), Color(0.7, 0.8, 0.92), "٣. جناح الذاكرة", "أسفل اليسار، ويا الأرشيف")
		box(Rect2(1070, 150, 420, 90), Color(0.78, 0.5, 0.3), "٤. جناح المادة", "أعلى اليمين")
		box(Rect2(1070, 400, 420, 90), Color(0.75, 0.68, 0.95), "٥. جناح الأحلام", "اليمين")
		box(Rect2(1100, 805, 390, 90), Color(0.88, 0.87, 0.84), "٦. الجناح المحذوف", "بعيد ومعزول، تحت الأرشيف العميق")
		# people and side places
		label(Vector2(320, 735), "ناسخة الذكريات (بالأرشيف)", 17, DIM)
		box(Rect2(600, 610, 200, 80), Color(0.8, 0.7, 0.45), "ركن بائع الصفحات")
		box(Rect2(820, 815, 240, 80), Color(0.6, 0.6, 0.55), "ممر حامل المصباح", "قبل المصعد للعميق")
		label(Vector2(320, 960), "غرف مخفية وممرات سرية: ورا رفوف تنفتح بقدرات لاحقة", 18, DIM)

func _initialize() -> void:
	var p := Plan.new()
	p.scale = Vector2.ONE * 0.8   # the project stretches its 1280x720 base to the window
	root.add_child(p)
	_shot.call_deferred()

func _shot() -> void:
	for i in 8:
		await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/plan"))
	root.get_texture().get_image().save_png(OUT)
	quit()
