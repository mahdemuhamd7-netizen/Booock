extends SceneTree
## The library's people up close, every act in turn: needs a real display.
## godot --write-movie out.avi --fixed-fps 30 -s tests/shots_people.gd

const SLOT := 4.1
const PEOPLE := [
	["scribe", Color(0.72, 0.82, 0.95), ["", "greet", "dip", "read", "release"], ["تكتب", "تنحني للرحّال", "تغمّس الريشة", "تقرأ ما كتبت", "تطلق صفحة"]],
	["merchant", Color(0.9, 0.75, 0.45), ["", "greet", "juggle", "heave", "count"], ["يعرض صفحاته", "يرفع قبعته", "يلعب بالصفحات", "يعدّل حمله", "يعدّ الصفحات"]],
	["bearer", Color(1.0, 0.82, 0.5), ["", "greet", "raise", "flare", "tap"], ["يحرس الضوء", "ينزّل المصباح", "يرفع المصباح", "يحمي الشعلة", "يدق الأرض"]],
	["knight", Color(0.75, 0.75, 0.78), ["", "greet", "breathe", "look", "plant"], ["ساكن", "ينتبه للرحّال", "يتنفّس", "يرفع راسه", "يغرس سيفه"]],
]

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	RenderingServer.set_default_clear_color(Color(0.1, 0.09, 0.085))
	var stage := Node2D.new()
	stage.scale = Vector2.ONE * 4.0
	stage.position = Vector2(150, 560)
	root.add_child(stage)
	var who := []
	var names := []
	for i in PEOPLE.size():
		var p: Node2D = load("res://characters/people/library_person.gd").new()
		p.kind = PEOPLE[i][0]
		p.colour = PEOPLE[i][1]
		p.facing = 1
		p.position.x = i * 80.0
		stage.add_child(p)
		p._wait = INF
		who.append(p)
		var n := Label.new()
		n.add_theme_font_size_override("font_size", 34)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.size = Vector2(320, 50)
		n.position = Vector2(i * 320, 610)
		root.add_child(n)
		names.append(n)
	for slot in 5:
		for i in PEOPLE.size():
			names[i].text = PEOPLE[i][3][slot]
			if slot > 0:
				who[i].play(PEOPLE[i][2][slot])
				who[i]._wait = INF
		var t := 0.0
		while t < SLOT:
			await process_frame
			t += root.get_process_delta_time()
			for p in who:
				p._wait = INF
	quit()
