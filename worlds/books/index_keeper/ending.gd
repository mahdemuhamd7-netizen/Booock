class_name Ending
extends Node2D
## What comes of the seed, drawn as the story tells it: the eighteen worlds bound anew and free to change, or set back in
## their places behind bars, or let go into the white; and after each, one small page that is no longer empty.

signal ended

const VIEW := Vector2(1280, 720)
const PAPER := Color(0.93, 0.92, 0.89)
const LAND := "res://worlds/books/%s/art/"
const WORLDS := [["stopped_clocks", "house_tall"], ["yesterday", "house_dome"], ["tomorrow", "house_glass"], ["living_shadow", "house_spire"], ["last_light", "lantern"], ["black_mirrors", "mirror"],
	["lost_names", "tablet"], ["sleeping_city", "house0"], ["last_letter", "house0"], ["glass_kingdom", "palace"], ["mechanical_city", "workshop"], ["turned_sea", "lighthouse"],
	["last_garden", "house0"], ["sleepless_child", "house0"], ["seven_doors", "house0"], ["unknown_writer", "house0"], ["white_page", "page"], ["ink_seed", "tree0"]]
const LINES := [DialogueLines.END_AUTHOR, DialogueLines.END_LIBRARY, DialogueLines.END_PAGE]
const HEART := KeeperHall.HEART

var which := 1
var after := false             ## the ending is told, and the last page moves on its shelf
var told := 0.0                ## how much of it, 0 to 1
var _t := 0.0
var _over := false
@onready var box: DialogueBox = $UI/DialogueBox

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.04, 0.04, 0.07))
	which = clampi(int(ProgressManager.book(&"wing6_book3").events.get("ending", 1)), 1, 3)
	$UI/Fade.modulate.a = 0.0
	$UI/TouchControls.visible = false
	$UI/HUD.show_title(ThreePlaces.NAMES[which - 1])
	Sound.ambience("deep" if which == 3 else "hall")
	Sound.music(["end_author", "end_library", "end_page"][which - 1])
	box.finished.connect(_next)
	box.open(LINES[which - 1])

func _next() -> void:
	if not after:
		after = true
		told = 0.0
		await get_tree().create_timer(0.4).timeout
		Sound.music("epilogue")
		box.open(DialogueLines.epilogue(which))
		return
	_over = true
	ended.emit()
	Sound.music("", 4.0)
	await get_tree().create_timer(1.2).timeout
	if WorldManager.can_return():
		WorldManager.return_to_library()

func _process(delta: float) -> void:
	_t += delta
	var n: int = DialogueLines.EPILOGUE.size() if after else LINES[which - 1].size()
	var to := 1.0 if _over or not box.is_open() else (box.line_index() + 1.0) / n
	told = move_toward(told, to, delta * 0.16)
	queue_redraw()

func _draw() -> void:
	if after:
		_page()
	elif which == 1:
		_author()
	elif which == 2:
		_library()
	else:
		_white()

func _world(k: int, p: Vector2, tall: float, tint: Color) -> void:
	var w: Array = WORLDS[k]
	var a := tint.a
	Painted.cut(self, PackedVector2Array([p + Vector2(-46, 0), p + Vector2(46, 0), p + Vector2(20, 26), p + Vector2(-4, 34), p + Vector2(-28, 20)]), Color(Color(0.2, 0.17, 0.26) * tint.v, a))
	Painted.stand(self, Painted.of(LAND % w[0] + "%s.png", w[1]), p + Vector2(0, 3), tall, tint)

## where a world hangs when none holds it in place
func _free(k: int) -> Vector2:
	var a := k * 2.39996
	var r := sqrt((k + 1.6) / 19.0)
	return Vector2(640, 290) + Vector2(cos(a) * 560.0, sin(a) * 185.0) * r

func _shelves(tint: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.09, 0.065, 0.07))
	for r in 7:
		for k in 4:
			var v := 0.44 + 0.1 * ((r * 5 + k * 3) % 3)
			Painted.mid(self, Painted.of(HEART, "spines"), Vector2(-20 + k * 440.0 + (r % 2) * 90.0, 50 + r * 116.0), 78.0, Color(v * 1.1, v * 0.86, v * 0.72) * tint)
		Painted.slab(self, Rect2(-20, 90 + r * 116.0, 1320, 12), Color(0.24, 0.16, 0.12) * tint)

## threads of ink go out from the seed and join the worlds, and each goes on moving in its own way
func _author() -> void:
	Painted.sky(self, Painted.of(InkSeed.ART, "sky"), Color(0.045, 0.06, 0.15), -60.0)
	var seed_ := Vector2(640, 300)
	var where: Array[Vector2] = []
	var on: Array[float] = []
	for k in 18:
		on.append(smoothstep(k / 22.0, k / 22.0 + 0.16, told))
		var own := Vector2(sin(_t * (0.5 + 0.07 * (k % 5)) + k), cos(_t * (0.4 + 0.09 * (k % 4)) + k * 2.0)) * 11.0
		where.append(_free(k) + own * on[k])
	for k in 18:
		_thread(seed_, where[k], on[k], k)
		if k > 4:
			_thread(where[k - 5], where[k], smoothstep(0.7, 1.0, told) * on[k], k + 3)
	for k in 18:
		if on[k] > 0.0:
			SoftGlow.paint(self, where[k] + Vector2(0, -30), 90.0, Color.from_hsv(fmod(k * 0.13, 1.0), 0.45, 1.0, 0.35 * on[k]))
		var v := lerpf(0.32, 1.0, on[k])
		_world(k, where[k], 84.0, Color(v, v, lerpf(0.42, 1.0, on[k])))
	SoftGlow.paint(self, seed_, 170.0 + 20.0 * sin(_t * 1.7), Color(1.0, 0.8, 0.4, 0.8))
	Painted.mid(self, Painted.of(InkSeed.ART, "seed_ink"), seed_, 74.0)

func _thread(a: Vector2, b: Vector2, much: float, k: int) -> void:
	if much <= 0.0:
		return
	var line := PackedVector2Array()
	var side := (b - a).orthogonal().normalized()
	for i in 25:
		var u := i / 24.0 * much
		line.append(a.lerp(b, u) + side * sin(u * PI) * (24.0 * sin(k * 1.7) + 5.0 * sin(_t * 1.2 + k)))
	draw_polyline(line, Color(0.96, 0.75, 0.34, 0.85), 3.0, true)

## the cracks close, the white draws back, every world is in its known place, and the bars come down
func _library() -> void:
	_shelves(Color.WHITE)
	for k in 18:
		var p := Vector2(130 + (k % 6) * 204.0, 150 + (k / 6) * 150.0)
		var from := p + Vector2(sin(k * 4.1) * 70.0, cos(k * 2.7) * 46.0)
		var set_ := smoothstep(k / 30.0, k / 30.0 + 0.3, told)
		p = from.lerp(p, set_)
		draw_set_transform(p, (1.0 - set_) * 0.4 * sin(k * 3.0))
		draw_rect(Rect2(-52, -112, 104, 116), Color(0.05, 0.05, 0.09))
		Painted.stand(self, Painted.of(LAND % WORLDS[k][0] + "%s.png", WORLDS[k][1]), Vector2(0, 2), 92.0)
		draw_rect(Rect2(-54, -114, 108, 120), Color(0.62, 0.45, 0.22), false, 6.0)
		var bars := smoothstep(0.55 + k / 60.0, 0.68 + k / 60.0, told) * 114.0
		if bars > 0.0:
			for i in 5:
				draw_line(Vector2(-40 + i * 20, -112), Vector2(-40 + i * 20, -112 + bars), Color(0.86, 0.66, 0.34), 4.0)
		draw_set_transform(Vector2.ZERO)
	var open_ := 1.0 - smoothstep(0.0, 0.55, told)
	for k in 5 if open_ > 0.0 else 0:
		var crack := PackedVector2Array()
		for i in 12:
			crack.append(Vector2(120 + k * 262.0 + sin(i * 2.3 + k * 5.0) * 26.0, 20.0 + i * 48.0))
		draw_polyline(crack, PAPER, 11.0 * open_, true)
	_whiteness(open_ * 0.5)

## the white takes the shelves; the borders fall, and not every world comes through
func _white() -> void:
	_shelves(Color.WHITE)
	_whiteness(told)
	for k in 18:
		var go := smoothstep(k / 30.0, k / 30.0 + 0.4, told)
		var home := Vector2(130 + (k % 6) * 204.0, 150 + (k / 6) * 150.0)
		var p := home.lerp(_free((k * 7) % 18), go) + Vector2(sin(_t * 0.6 + k), cos(_t * 0.5 + k)) * 9.0 * go
		var lost := 1.0 - smoothstep(0.55, 0.95, told) if k % 4 == 1 else 1.0
		_world(k, p, 88.0, Color(1, 1, 1, lost))
		if go < 1.0:                       # its border drops away
			draw_set_transform(home + Vector2(0, 700.0 * go * go), go * (0.6 if k % 2 else -0.6))
			draw_rect(Rect2(-54, -114, 108, 120), Color(0.62, 0.45, 0.22), false, 6.0)
			draw_set_transform(Vector2.ZERO)

## bare paper coming in from every side, torn at its edge
func _whiteness(much: float) -> void:
	if much <= 0.0:
		return
	var hole := PackedVector2Array()
	var n := 120
	for i in n:
		var a := i * TAU / n
		var r := (1.0 - much) * 860.0 * (1.0 + 0.06 * sin(a * 5.0 + 1.0) + 0.04 * sin(a * 11.0 + _t * 0.4) + 0.018 * sin(a * 29.0)) + 1.0
		hole.append(Vector2(640, 320) + Vector2(cos(a) * r, sin(a) * r * 0.62))
	for i in n:
		var b := (i + 1) % n
		var o := Vector2(640, 320)
		draw_colored_polygon(PackedVector2Array([hole[i], hole[b], o + (hole[b] - o).normalized() * 1500.0, o + (hole[i] - o).normalized() * 1500.0]), PAPER)
		draw_line(hole[i], hole[b], Color(0.62, 0.58, 0.54), 4.0, true)

## between the shelves a small page moves with the air; at the end there is one trace of ink on it
func _page() -> void:
	var tint: Color = [Color(1.0, 0.95, 0.85), Color(0.86, 0.86, 0.95), Color(1.9, 1.95, 2.1)][which - 1]
	_shelves(tint)
	draw_rect(Rect2(400, -20, 480, 485), Color(0.05, 0.045, 0.06) if which < 3 else Color(0.6, 0.6, 0.62))
	Painted.slab(self, Rect2(380, 460, 520, 22), Color(0.36, 0.25, 0.17))
	SoftGlow.paint(self, Vector2(640, 330), 380.0, Color(1.0, 0.9, 0.7, 0.4))
	var air := sin(_t * 0.9) * 0.05 + sin(_t * 2.3) * 0.02
	draw_set_transform(Vector2(640, 456 + 4.0 * sin(_t * 1.3)), air, Vector2(1.0 + 0.03 * sin(_t * 1.7), 1.0))
	var leaf := PackedVector2Array()
	for i in 9:
		leaf.append(Vector2(-110 + i * 27.5, -290 + 5.0 * sin(i * 0.9 + _t * 1.8)))
	for i in 9:
		leaf.append(Vector2(110 - i * 27.5, -4 + 4.0 * sin(i * 0.8 - _t * 1.5)))
	draw_colored_polygon(leaf, PAPER)
	leaf.append(leaf[0])
	draw_polyline(leaf, Color(0.4, 0.33, 0.28), 3.0, true)
	var ink := smoothstep(0.45, 0.95, told)
	if ink > 0.0:
		var line := PackedVector2Array([Vector2(78, -236), Vector2(77, -235)])
		for i in int(34 * ink):
			line.append(Vector2(76 - i * 2.4, -234 + 7.0 * sin(i * 0.55) * (1.0 - i / 60.0)))
		draw_polyline(line, Color(0.06, 0.07, 0.16), 5.0, true)
		draw_circle(line[0], 5.0, Color(0.06, 0.07, 0.16))
	draw_set_transform(Vector2.ZERO)
