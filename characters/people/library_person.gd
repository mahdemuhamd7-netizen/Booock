class_name LibraryPerson
extends Node2D
## One of the library's people, drawn in the same ink-and-lamplight style as the Wanderer and the Keeper:
## dark cloth, a pale outline, one lit edge, small warm eyes in a dark face. Each has an outline of their
## own, a habit they keep to, a greeting for whoever comes near, and small things they do now and then.
## Drawn facing right; they turn to the Wanderer.
## No lines are given to them until their scenes are written.

const INK := Color(0.075, 0.066, 0.058)
const INK_BACK := Color(0.14, 0.12, 0.1)
const EDGE := Color(0.93, 0.88, 0.78)
const PAPER := Color(0.9, 0.86, 0.76)
const HAND := Color(0.84, 0.78, 0.68)
const EYE := Color(1.0, 0.88, 0.62)
const VOID := Color(0.015, 0.013, 0.012)
const NOTICE := 220.0
const SIZE := 1.12
const PACE := 34.0          # walking, px a second

@export_enum("scribe", "merchant", "bearer", "knight") var kind := "scribe"
@export var title := ""
@export var colour := Color(0.6, 0.6, 0.6)
@export var reserved := false   # a place kept, with no role yet (the Last Knight): still as a statue
## what each of them does now and then besides the habit: name -> seconds it takes
const ACTS := {
	"scribe": {"dip": 1.8, "read": 3.4, "release": 3.0},
	"merchant": {"juggle": 3.6, "heave": 1.8, "count": 2.8},
	"bearer": {"raise": 3.6, "flare": 2.6, "tap": 2.2},
	"knight": {"breathe": 3.2, "look": 4.0, "plant": 2.6},
}
const GREET := {"scribe": 2.2, "merchant": 2.0, "bearer": 2.6, "knight": 3.4}
const PAUSE := Vector2(2.5, 6.0)   # seconds of the plain habit between two acts

@export var roam := Vector2.ZERO   # how far from their spot they walk, left and right
var act := ""            # what they are doing now; "" is the habit, "walk" is going somewhere
var _home := 0.0
var _goal := 0.0
var _walk := 0.0         # 0 standing, 1 in full step
var _step := 0.0
var _cues: Array = []     # moments of this act still to be heard, 0 to 1
var _scratch := 0.0
var _name := 0.0         # how clearly the name shows
var facing := -1
var _act_t := 0.0
var _wait := 2.0
var _last := ""
var _near := false
var _turn := 1.0
var _t := 0.0
var _font: Font

func _ready() -> void:
	_font = load("res://resources/fonts/text.tres")
	_home = position.x

func _process(delta: float) -> void:
	_t += delta
	_turn = move_toward(_turn, 1.0, delta * 5.0)
	var who := get_tree().get_first_node_in_group("wanderer") as Node2D
	var known := false
	if who:
		var d := who.global_position - global_position
		known = absf(d.y) < 160.0 and absf(d.x) < NOTICE * 2.0
		var near := absf(d.y) < 90.0 and absf(d.x) < NOTICE
		if near and not reserved and absf(d.x) > 6.0 and int(signf(d.x)) != facing:
			facing = int(signf(d.x))
			_turn = 0.0
		if near and not _near:
			play("greet")
		_near = near
	_name = move_toward(_name, 1.0 if known else 0.0, delta * 2.0)
	_act_t += delta
	if act != "" and act != "walk" and not _cues.is_empty() and _act_t / length(act) >= _cues[0]:
		_cues.pop_front()
		_heard()
	_scratch -= delta
	if kind == "scribe" and act == "" and _scratch <= 0.0:   # the pen, whenever she is only writing
		_scratch = randf_range(1.2, 2.2)
		Sound.play(&"quill", global_position, 0.08, 0.0, HEARD_FROM)
	_walk = move_toward(_walk, 1.0 if act == "walk" else 0.0, delta * 4.0)
	_step += delta * 7.0 * _walk
	if act == "walk":
		position.x = move_toward(position.x, _goal, PACE * _walk * delta)
		if is_equal_approx(position.x, _goal) or _near:
			act = ""
			_wait = randf_range(PAUSE.x, PAUSE.y)
	elif act != "":
		if _act_t >= length(act):
			act = ""
			_wait = randf_range(PAUSE.x, PAUSE.y)
	else:
		_wait -= delta
		if _wait <= 0.0:
			if roam != Vector2.ZERO and not _near and _last != "walk":
				_stroll()
				return
			var next: Array = ACTS[kind].keys().filter(func(a): return a != _last)
			play(next.pick_random())
	if OnScreen.near(self):
		queue_redraw()

## Off to another spot in their stretch of floor, far enough to be worth the walk.
func _stroll() -> void:
	var lo := _home + roam.x
	var hi := _home + roam.y
	_goal = randf_range(lo, hi)
	if absf(_goal - position.x) < 40.0:
		_goal = lo if position.x - lo > hi - position.x else hi
	act = "walk"
	_last = "walk"
	var dir := 1 if _goal > position.x else -1
	if dir != facing:
		facing = dir
		_turn = 0.0

## what each act sounds like, and how far into it
const HEARD := {
	"scribe": {"": &"quill", "read": &"page", "release": &"flutter", "greet": &"page"},
	"merchant": {"juggle": &"shuffle", "count": &"shuffle", "heave": &"pack", "greet": &"page"},
	"bearer": {"raise": &"lantern", "flare": &"flame", "tap": &"tap", "greet": &"lantern"},
	"knight": {"breathe": &"armour", "look": &"armour", "greet": &"armour", "plant": &"sword"},
}
const HEARD_FROM := 460.0   # less than a storey, so nobody is heard through a floor
const HEARD_AT := {"heave": 0.3, "flare": 0.5, "release": 0.25, "tap": 0.33, "plant": 0.58}

func play(what: String) -> void:
	act = what
	_act_t = 0.0
	_cues = [HEARD_AT.get(what, 0.0)] if what != "tap" else [0.35, 0.7]
	if what != "greet":
		_last = what

func length(what: String) -> float:
	return GREET[kind] if what == "greet" else ACTS[kind][what]

func _heard() -> void:
	var id: StringName = HEARD[kind].get(act, &"")
	if id != &"":
		Sound.play(id, global_position + Vector2(0, -40), 0.05, 0.0, HEARD_FROM)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx == null or not OnScreen.near(self, 0.0):
		return
	match act:
		"release": fx.letters(global_position + Vector2(20 * facing, -62), 5, colour)
		"flare": fx.sparks(global_position + Vector2(32 * facing, -72), Vector2.UP, 9, colour, 130.0)
		"raise": fx.motes(global_position + Vector2(36 * facing, -88), 7, colour)
		"plant": fx.shake(2.0)

## How far through an act they are, 0 to 1; -1 when they are not doing it.
func _at(what: String) -> float:
	return clampf(_act_t / length(what), 0.0, 1.0) if act == what else -1.0

## How fully they are in an act: eases in, holds, eases out again to the habit.
func _in(what: String, ease_part := 0.22) -> float:
	var t := _at(what)
	return smoothstep(0.0, ease_part, t) * (1.0 - smoothstep(1.0 - ease_part, 1.0, t)) if t >= 0.0 else 0.0

func _page(at: Vector2, ang: float, size: float, a := 1.0) -> void:
	var x := Vector2(cos(ang), sin(ang)) * size
	var y := Vector2(-x.y, x.x) * 0.72
	draw_colored_polygon(PackedVector2Array([at - x - y, at + x - y, at + x + y, at - x + y]), Color(PAPER, a))
	for k in [-0.35, 0.05, 0.45]:
		draw_line(at - x * 0.6 + y * k, at + x * 0.5 + y * k, Color(0.3, 0.28, 0.4, 0.6 * a), 0.8)

## The figure's own space: facing, turning, size, and the lift and lean of a step.
func _figure(at := Vector2.ZERO, tilt := 0.0) -> void:
	var s := Vector2(facing * lerpf(0.6, 1.0, _turn), 1.0) * SIZE
	var up := (3.0 + absf(sin(_step)) * 1.6) * _walk
	draw_set_transform(Vector2(at.x * facing, at.y - up) * SIZE, (tilt + 0.035 * _walk) * facing, s)

func _draw() -> void:
	# a breath of their own light behind them, so the dark cloth stands clear of the dark room
	SoftGlow.paint(self, Vector2(0, -46), 92.0, Color(colour, 0.1 if reserved else 0.17))
	Textures.foot_shadow(self, Vector2.ZERO, 18.0)
	_figure()
	if _walk > 0.01:
		for k in 2:
			var ph := _step + k * PI
			var foot := Vector2(sin(ph) * 7.0 + 2.0, 1.5 - maxf(0.0, cos(ph)) * 3.0)
			draw_line(Vector2(foot.x * 0.4, -8), foot, INK_BACK, 3.4, true)
			draw_line(foot, foot + Vector2(4, 0), INK_BACK, 3.0, true)
	match kind:
		"scribe": _draw_scribe()
		"merchant": _draw_merchant()
		"bearer": _draw_bearer()
		"knight": _draw_knight()
	draw_set_transform(Vector2.ZERO)
	var w := _font.get_string_size(tr(title), HORIZONTAL_ALIGNMENT_CENTER, -1, 18).x
	draw_string(_font, Vector2(-w * 0.5, -122), tr(title), HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(colour, (0.55 if reserved else 0.95) * _name))

## Cloth: filled dark, outlined pale all round, and lit along the first `lit` points (the front).
## The hem stirs, and trails behind in a step; the side toward the light is a tone warmer.
func _cloth(pts: PackedVector2Array, lit: int, fill := INK) -> void:
	for i in pts.size():
		var low := clampf((pts[i].y + 34.0) / 34.0, 0.0, 1.0)
		pts[i].x += (sin(_t * 1.4 + pts[i].x * 0.18) * 0.8 - 4.0 * _walk) * low * low * (0.35 if reserved else 1.0)
	draw_colored_polygon(pts, fill)
	if lit > 1:
		for i in lit - 1:
			var a := pts[i]
			var b := pts[i + 1]
			if absf(a.y - b.y) > 0.5:
				draw_colored_polygon(PackedVector2Array([a, b, b - Vector2(5.5, 0), a - Vector2(5.5, 0)]), fill.lerp(colour, 0.17))
	# folds falling from the shoulders to the hem, and loose threads at the hem that trail the step
	var box := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		box = box.expand(q)
	if box.size.y > 24.0:
		for k in 2:
			var fx := box.position.x + box.size.x * (0.38 + k * 0.26)
			var sway := sin(_t * 1.2 + k * 1.7) * 1.2 - 3.0 * _walk
			draw_line(Vector2(fx, box.position.y + box.size.y * 0.35), Vector2(fx + sway, box.end.y - 3.0), Color(fill.lightened(0.12), 0.55), 1.2, true)
	var n := 0
	for i in pts.size():
		var q := pts[i]
		if q.y > box.end.y - 3.0 and n < 4:
			n += 1
			var tr := Vector2(sin(_t * 2.3 + i) * 1.5 - 4.0 * _walk - 1.0, 5.0 + sin(_t * 1.7 + i) * 1.0)
			draw_line(q, q + tr, Color(fill.lightened(0.15), 0.8), 1.0, true)
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, Color(EDGE, 0.38), 1.1, true)
	if lit > 1:
		draw_polyline(pts.slice(0, lit), colour, 1.7, true)

func _face(at: Vector2, r: float) -> void:
	draw_circle(at, r, VOID)
	if fmod(_t + title.length(), 4.3) < 0.13:   # a blink
		draw_line(at + Vector2(-1.6, -0.3), at + Vector2(3.0, -0.3), EYE.darkened(0.3), 0.8, true)
		return
	# a faint warmth round the eyes, as the Wanderer's have
	SoftGlow.paint(self, at + Vector2(0.8, -0.5), r * 1.6, Color(EYE, 0.16 + 0.05 * sin(_t * 1.7)))
	draw_circle(at + Vector2(2.1, -0.4), 1.0, EYE)
	draw_circle(at + Vector2(-0.7, -0.6), 0.85, EYE)

## The Memory Scribe: slender, a tall pointed hood, forever writing on a ribbon of paper that runs
## from her hand to the floor and curls there.
func _draw_scribe() -> void:
	var b := sin(_t * 1.5) * 0.7
	var stroke := fmod(_t * 0.55, 1.0)
	var pen := Vector2(13.0 + 9.0 * stroke, -37.0 + b + sin(_t * 17.0) * 0.8)
	if stroke > 0.9:   # back to the start of the line
		pen = Vector2(lerpf(21.1, 13.0, (stroke - 0.9) * 10.0), -41.0 + b)
	var read := _in("read")
	var bow := _in("greet")
	var lift := maxf(read, _in("release", 0.3) * 0.7)   # the ribbon comes up in her left hand
	var dip := _in("dip", 0.35)
	pen = pen.lerp(Vector2(-4, -31 + b + sin(_t * 14.0) * 1.2 * dip), dip)   # the inkwell at her hip
	pen = pen.lerp(Vector2(20, -24 + b), read).lerp(Vector2(24, -66 + b + sin(_t * 9.0) * 1.5), bow)
	var h := Vector2(3.5 * bow + 1.5 * read, 5.0 * bow + 1.5 * read)   # how far the head leans
	_cloth(PackedVector2Array([
		Vector2(-3, -88 + b) + h * 1.5, Vector2(5, -74 + b) + h, Vector2(9, -63 + b) + h, Vector2(7, -52 + b), Vector2(9, -30), Vector2(14, 0),
		Vector2(8, -3), Vector2(3, 0), Vector2(-2, -3), Vector2(-7, 0), Vector2(-16, -1),
		Vector2(-11, -26), Vector2(-7, -50 + b), Vector2(-9, -62 + b) + h * 0.6, Vector2(-7, -76 + b) + h]), 6)
	for k in 3:   # her sleeves of narrow pages, stitched at the hem
		draw_line(Vector2(-9 + k * 6, -8), Vector2(-6 + k * 5, -26), Color(PAPER, 0.16), 2.4, true)
	_face(Vector2(3.4, -62 + b) + h, 4.6)
	draw_rect(Rect2(-7, -30 + b, 6, 6), Color(0.13, 0.15, 0.3))   # the inkwell
	draw_line(Vector2(-7.5, -30 + b), Vector2(-0.5, -30 + b), colour.darkened(0.3), 1.4)
	# the ribbon, over her left hand and down to the floor
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in 13:
		var t := k / 12.0
		var x := 17.0 + sin(t * 5.0 + _t * 0.9) * 2.2 * t + 10.0 * t * t
		var y := lerpf(-36.0 + b - 22.0 * lift, -1.5, sin(t * PI * 0.5))
		left.append(Vector2(x - 6.0, y))
		right.append(Vector2(x + 6.0, y))
	for k in 12:
		draw_colored_polygon(PackedVector2Array([left[k], right[k], right[k + 1], left[k + 1]]), PAPER.darkened(0.12 + 0.3 * k / 12.0))
	for k in range(1, 11):   # written lines sliding down it
		var t := fmod(k + _t * 0.55, 10.0) / 12.0 + 0.04
		var i := int(t * 12.0)
		var p := left[i].lerp(left[i + 1], t * 12.0 - i)
		draw_line(p + Vector2(2, 0), p + Vector2(6.0 + fmod(k * 2.3, 4.0), 0), Color(0.2, 0.22, 0.42, 0.8), 1.0)
	var free := _at("release")   # a finished page let go: it rises, turning, and fades
	if free > 0.3:
		var u := (free - 0.3) / 0.7
		_page(Vector2(18 + u * 16.0 + sin(u * 9.0) * 6.0, -58 - u * 52.0), sin(u * 7.0) * 0.7, 6.5, 1.0 - u * u)
	if lift > 0.05:   # her left hand on the ribbon's edge
		draw_polyline(PackedVector2Array([Vector2(4, -46 + b), Vector2(9, -40 + b - 8.0 * lift), left[0]]), INK, 4.0, true)
		draw_circle(left[0] + Vector2(0.5, 1), 1.7, HAND)
	draw_arc(Vector2(31, -4), 3.6, 0.6, TAU, 14, PAPER.darkened(0.35), 1.8, true)
	draw_polyline(PackedVector2Array([Vector2(1, -48 + b), Vector2(7, -38 + b), pen + Vector2(-1, 0)]), INK, 4.2, true)
	draw_polyline(PackedVector2Array([Vector2(3, -49 + b), Vector2(9, -41 + b), pen + Vector2(-1, -2)]), Color(colour, 0.7), 1.0, true)
	draw_circle(pen, 1.7, HAND)
	# a long quill
	var q := pen + Vector2(-8, -21)
	draw_line(pen + Vector2(0.5, 2), q, PAPER, 1.0, true)
	draw_colored_polygon(PackedVector2Array([pen + Vector2(-2.6, -7), q + Vector2(-1.5, 2), q + Vector2(1, -4), pen + Vector2(-1.2, -9)]), colour.lightened(0.3))

## The Page Merchant: broad and low under a wide hat, a tower of bundles on his back that sways a beat
## behind him, fanning loose pages at whoever passes.
func _draw_merchant() -> void:
	var b := sin(_t * 1.9) * 1.1
	var lag := sin(_t * 1.9 - 0.8) * 1.4
	var heave := _at("heave")
	if heave >= 0.0:   # sinks, then throws the pack up his back
		b += 5.0 * sin(clampf(heave / 0.45, 0.0, 1.0) * PI) - 4.0 * sin(clampf((heave - 0.4) / 0.35, 0.0, 1.0) * PI)
		lag -= 9.0 * sin(clampf((heave - 0.45) / 0.4, 0.0, 1.0) * PI)
	var tip_hat := _in("greet", 0.3)
	var juggle := _in("juggle", 0.15)
	var count := _in("count")
	b += 3.0 * tip_hat
	# the pack: frame, bundles tied with cord, rolled scrolls on top
	draw_line(Vector2(-12, -6), Vector2(-20 - lag * 0.4, -84 + lag), Color(0.3, 0.21, 0.13), 2.6, true)
	var y := -20.0
	for k in 4:
		var h: float = [15.0, 13.0, 14.0, 10.0][k]
		var hw: float = [13.0, 15.0, 11.0, 13.0][k]
		var cx := -22.0 - lag * k * 0.35 + (1.5 if k % 2 else -1.0)
		var r := Rect2(cx - hw, y - h + lag * 0.4, hw * 2.0, h - 1.5)
		draw_rect(r, [Color(0.42, 0.33, 0.22), Color(0.27, 0.15, 0.12), Color(0.5, 0.43, 0.32), Color(0.2, 0.22, 0.24)][k])
		for i in range(1, 4):
			draw_line(r.position + Vector2(1, h * i * 0.25), r.position + Vector2(hw * 2.0 - 1, h * i * 0.25), Color(0, 0, 0, 0.28), 1.0)
		draw_line(Vector2(cx, r.position.y), Vector2(cx, r.end.y), colour.darkened(0.25), 1.6)
		y -= h
	for k in 3:
		var p := Vector2(-31.0 + k * 8.0 - lag * 1.4, y + 1 + lag * 0.4)
		draw_line(p, p + Vector2(-2 + k * 2, -13 - k % 2 * 4), PAPER.darkened(0.2 + 0.1 * k), 4.0, true)
	_cloth(PackedVector2Array([
		Vector2(8, -52 + b), Vector2(16, -40 + b), Vector2(20, -22), Vector2(20, 0),
		Vector2(13, -3), Vector2(6, 0), Vector2(-1, -3), Vector2(-8, 0), Vector2(-17, -1), Vector2(-17, -24), Vector2(-11, -44 + b), Vector2(-4, -53 + b)]), 4)
	draw_line(Vector2(-12, -20), Vector2(18.5, -22), Color(0.36, 0.24, 0.13), 3.0)   # belt, with its purse
	draw_circle(Vector2(5, -17), 4.0, Color(0.36, 0.24, 0.13))
	draw_circle(Vector2(5, -19), 1.0, colour)
	_face(Vector2(6, -53 + b), 5.6)
	# the hat, a page tucked in its band; it comes off to a guest
	_figure(Vector2(13.0, -31.0) * tip_hat, tip_hat * 0.35)
	draw_colored_polygon(PackedVector2Array([Vector2(-17, -57 + b), Vector2(-5, -61 + b), Vector2(0, -73 + b), Vector2(9, -72 + b), Vector2(12, -61 + b), Vector2(25, -58 + b), Vector2(10, -55.5 + b)]), Color(0.17, 0.12, 0.08))
	draw_polyline(PackedVector2Array([Vector2(0, -73 + b), Vector2(9, -72 + b), Vector2(12, -61 + b), Vector2(25, -58 + b)]), colour, 1.6, true)
	draw_line(Vector2(-3.5, -62.5 + b), Vector2(11.5, -62.5 + b), Color(0.45, 0.2, 0.13), 2.4)
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -63 + b), Vector2(-7, -78 + b), Vector2(-2, -79 + b), Vector2(1, -64 + b)]), PAPER)
	_figure()
	if tip_hat > 0.02:   # a bald crown, and the arm that holds the hat
		draw_arc(Vector2(6, -53 + b), 6.2, PI * 1.05, PI * 1.95, 12, colour.darkened(0.2), 1.4, true)
	# the hand and its fan of pages, opening and closing
	var hand := Vector2(25, -34 + b * 1.6)
	var open := 0.5 + 0.5 * sin(_t * 1.1)
	hand = hand.lerp(Vector2(24, -80 + b), tip_hat).lerp(Vector2(22, -38 + sin(_t * 9.0) * 3.0), juggle).lerp(Vector2(17, -42 + b), count)
	open = lerpf(open, 0.0, maxf(tip_hat, juggle))
	if juggle > 0.02:   # three pages going round between his hands
		for k in 3:
			var u := fmod(_t * 0.85 + k / 3.0, 1.0)
			_page(Vector2(24, -42) + Vector2(-26.0 * u, -sin(u * PI) * 50.0) * juggle, u * TAU, 4.6, juggle)
		draw_line(Vector2(-6, -40 + b), Vector2(-3, -36 + sin(_t * 9.0 + 2.0) * 3.0), INK_BACK.lightened(0.08), 4.6, true)
		draw_circle(Vector2(-2, -37 + sin(_t * 9.0 + 2.0) * 3.0), 2.2, HAND)
	if count > 0.02:   # licks a thumb through the pile, page by page
		var flick := fmod(_t * 4.0, 1.0)
		_page(hand + Vector2(6.0 + 7.0 * flick, -10.0 - 7.0 * sin(flick * PI)), flick * 1.4, 4.4, count * (1.0 - flick * 0.7))
		draw_circle(hand + Vector2(4.0 - 3.0 * flick, -9), 2.0, HAND)
	for k in 5 if tip_hat < 0.3 and juggle < 0.3 else 0:
		var a := -PI * 0.5 + (k - 2) * lerpf(0.06, 0.3, open)
		var tip := hand + Vector2(cos(a), sin(a)) * 17.0
		var side := Vector2(-sin(a), cos(a)) * 4.2
		draw_colored_polygon(PackedVector2Array([hand - side * 0.4, tip - side, tip + side, hand + side * 0.4]), PAPER.darkened(0.3 - 0.06 * k))
		draw_line(hand.lerp(tip, 0.55) - side * 0.5, hand.lerp(tip, 0.55) + side * 0.5, Color(0.3, 0.2, 0.15, 0.6), 0.9)
	draw_line(Vector2(9, -41 + b), hand, INK, 5.0, true)
	draw_line(Vector2(11, -43 + b), hand + Vector2(-1, -2), Color(colour, 0.7), 1.0, true)
	draw_circle(hand, 2.2, HAND)

## The Lantern Bearer: very tall and stooped, head sunk under a hump of cloak, holding a crooked pole
## out ahead with a swinging lantern; the only light he trusts.
func _draw_bearer() -> void:
	var b := sin(_t * 1.1) * 0.9
	var swing := sin(_t * 1.3) * 0.16
	var fl := 1.0 + 0.07 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0)
	var up := _in("raise")
	var bend := _in("greet")
	var tap := _at("tap")
	var knock := 0.0      # the pole lifted off the floor
	if tap >= 0.0:
		knock = 9.0 * absf(sin(clampf(tap / 0.7, 0.0, 1.0) * TAU))
	var flare := _at("flare")
	if flare >= 0.0:      # he cups the flame: it sinks nearly out, then leaps
		fl *= lerpf(1.0, 0.3, smoothstep(0.0, 0.4, flare)) if flare < 0.55 else 1.0 + 0.9 * (1.0 - smoothstep(0.55, 1.0, flare))
	fl *= 1.0 + 0.5 * up
	swing += 0.3 * up * sin(_t * 2.4)
	var pl := Vector2(4.0 * up + 5.0 * bend, -17.0 * up - knock)   # how far the pole is moved
	var hd := Vector2(2.5 * bend + 2.0 * up, 7.0 * bend - 3.0 * up)     # and his head
	var hook := Vector2(29, -88 + b * 0.5) + pl + Vector2(3, 24) * bend
	var lamp := hook + Vector2(sin(swing), cos(swing)) * 22.0
	SoftGlow.paint(self, lamp, 150.0 * fl, Color(1.0, 0.72, 0.38, 0.34))
	SoftGlow.paint(self, lamp, 46.0 * fl, Color(1.0, 0.8, 0.5, 0.5))
	_cloth(PackedVector2Array([
		Vector2(9, -73 + b) + hd, Vector2(14, -62 + b) + hd, Vector2(9, -52 + b), Vector2(11, -28), Vector2(15, 0),
		Vector2(9, -5), Vector2(5, 0), Vector2(0, -6), Vector2(-5, 0), Vector2(-10, -5), Vector2(-17, 0),
		Vector2(-17, -30), Vector2(-16, -58 + b), Vector2(-11, -76 + b) + hd * 0.5, Vector2(-2, -81 + b) + hd * 0.9]), 5)
	for k in 3:   # heavy folds
		draw_line(Vector2(-11 + k * 6, -52 + b), Vector2(-13 + k * 8, -8), Color(INK_BACK, 0.9), 1.6, true)
	for k in 4:   # wrappings round the neck, against the cold down here
		draw_line(Vector2(-6, -57 + b + k * 2.6), Vector2(11 - k * 0.6, -55 + b + k * 2.4), INK_BACK.lightened(0.09 * (k % 2)), 2.2, true)
	_face(Vector2(7.4, -65 + b) + hd, 4.8)
	# the crooked pole
	var pole := PackedVector2Array([Vector2(17, 0) + pl * Vector2(0, 1), Vector2(18.5, -34) + pl * 0.8, Vector2(16.5, -66) + pl + Vector2(1, 12) * bend, Vector2(19, -88 + b * 0.5) + pl + Vector2(3, 22) * bend, Vector2(24, -93 + b * 0.5) + pl + Vector2(4, 24) * bend, hook])
	draw_polyline(pole, Color(0.27, 0.19, 0.12), 3.0, true)
	draw_polyline(pole.slice(1), Color(colour, 0.5), 0.9, true)
	for hy in [-46.0, -33.0]:
		var grip := Vector2(17.8, hy + b * 0.5) + pl
		if hy == -46.0 and flare >= 0.0:   # one hand leaves the pole to shelter the flame
			grip = grip.lerp(lamp + Vector2(-8, 6), _in("flare", 0.25))
		draw_line(Vector2(2, hy - 5 + b), grip, INK, 4.6, true)
		draw_line(Vector2(3, hy - 7 + b), grip - Vector2(0, 2), Color(colour, 0.35), 0.9, true)
		draw_circle(grip, 2.0, HAND)
	if tap >= 0.0:   # each knock on the stone sends out a ring
		for at: float in [0.35, 0.7]:
			var u := (tap - at) / 0.3
			if u > 0.0 and u < 1.0:
				draw_set_transform(Vector2(17 * facing, 0) * SIZE, 0.0, Vector2(facing, 0.22) * SIZE)
				draw_arc(Vector2.ZERO, 6.0 + 38.0 * u, PI, TAU, 24, Color(colour, 0.7 * (1.0 - u)), 3.0, true)
				_figure()
	# the lantern
	draw_line(hook, lamp - Vector2(0, 9), Color(0.2, 0.15, 0.1), 1.4, true)
	draw_colored_polygon(PackedVector2Array([lamp + Vector2(-5, -5), lamp + Vector2(5, -5), lamp + Vector2(6.5, 8), lamp + Vector2(-6.5, 8)]), Color(1.0, 0.72, 0.36, 0.55))
	draw_circle(lamp + Vector2(0, 3), 3.0 * fl, Color(1.0, 0.95, 0.78))
	draw_colored_polygon(PackedVector2Array([lamp + Vector2(-7, -5), lamp + Vector2(0, -11), lamp + Vector2(7, -5)]), Color(0.2, 0.15, 0.1))
	draw_rect(Rect2(lamp + Vector2(-7.5, 8), Vector2(15, 2.6)), Color(0.2, 0.15, 0.1))
	for x in [-5.6, 0.0, 5.6]:
		draw_line(lamp + Vector2(x * 0.85, -5), lamp + Vector2(x, 8), Color(0.2, 0.15, 0.1), 1.0)

## A limb that tapers from one round joint to the next.
func _limb(a: Vector2, b: Vector2, ra: float, rb: float, col: Color) -> void:
	var n := (b - a).normalized().orthogonal()
	draw_colored_polygon(PackedVector2Array([a + n * ra, b + n * rb, b - n * rb, a - n * ra]), col)
	draw_circle(a, ra, col)
	draw_circle(b, rb, col)

## The Last Knight: kneeling over his planted sword, plates gone dull, his crest a bunch of torn pages.
## A statue at first sight: the crest stirs, and now and then he breathes, lifts his head, or sets
## the sword firmer. Two embers show behind the visor when he looks.
func _draw_knight() -> void:
	var steel := Color(0.17, 0.165, 0.165)
	var dark := Color(0.09, 0.087, 0.088)
	var look := maxf(_in("look"), _in("greet"))
	var br := Vector2(0, -2.2) * _in("breathe", 0.45)
	var pt := _at("plant")
	var sw := Vector2.ZERO    # the sword drawn up, then driven down
	if pt >= 0.0:
		sw.y = -9.0 * (smoothstep(0.0, 0.5, pt) - smoothstep(0.55, 0.62, pt))
	var hm := Vector2(-2.5, -6.0) * look + br * 1.4 + sw * 0.3   # the helm
	# torn cape down his back
	_cloth(PackedVector2Array([Vector2(-5, -53), Vector2(-14, -46), Vector2(-21, -22), Vector2(-29, 0), Vector2(-22, -4), Vector2(-17, 0), Vector2(-11, -5), Vector2(-4, 0), Vector2(2, -30)]), 0, dark)
	# back leg along the floor, front knee raised
	_limb(Vector2(-4, -22), Vector2(-2, -5), 5.0, 4.2, dark.lightened(0.06))
	_limb(Vector2(-2, -4.4), Vector2(-20, -3), 4.2, 2.6, dark.lightened(0.06))
	_limb(Vector2(-3, -21), Vector2(14, -23), 5.6, 4.4, steel)
	_limb(Vector2(14, -22), Vector2(13, -3), 4.6, 3.2, steel.lightened(0.03))
	draw_line(Vector2(18, -19), Vector2(16, -4), Color(colour, 0.7), 1.2, true)   # the greave's lit edge
	draw_line(Vector2(0, -26.2), Vector2(12, -27.4), Color(colour, 0.45), 1.0, true)
	draw_circle(Vector2(14, -23), 5.4, steel.lightened(0.08))
	draw_line(Vector2(10, -1.8), Vector2(21, -1.8), steel, 4.0, true)
	draw_arc(Vector2(14, -23), 5.4, -PI * 0.7, PI * 0.35, 12, Color(colour, 0.8), 1.2, true)
	# breastplate and shoulder
	_cloth(PackedVector2Array([Vector2(8, -52) + br, Vector2(12, -42) + br, Vector2(8, -30), Vector2(6, -20), Vector2(-9, -20), Vector2(-10, -38) + br, Vector2(-6, -52) + br]), 4, steel)
	for k in 3:
		draw_line(Vector2(-8, -34 + k * 5), Vector2(8 - k, -33 + k * 5), dark, 1.2, true)
	# helm bowed over the hilt
	for k in 6:
		var a := PI * (0.98 + k * 0.07) + sin(_t * 0.9 + k * 0.8) * (0.05 + 0.1 * look)
		var root := Vector2(1, -68) + hm
		var tip := root + Vector2(cos(a), sin(a)) * (20.0 - absf(k - 2.5) * 2.0)
		draw_line(root, tip, PAPER.darkened(0.3 + 0.07 * (k % 3)), 2.6, true)
	_cloth(PackedVector2Array([Vector2(4, -70) + hm, Vector2(12, -64) + hm, Vector2(15, -55) + hm, Vector2(10, -49) + hm, Vector2(0, -51) + hm, Vector2(-4, -60) + hm, Vector2(-2, -68) + hm]), 4, steel.lightened(0.04))
	draw_line(Vector2(5, -59.5) + hm, Vector2(14, -57) + hm, VOID, 2.6, true)
	draw_line(Vector2(9.5, -56) + hm, Vector2(10.5, -51) + hm, VOID, 1.2, true)
	if look > 0.3:
		for e in [Vector2(8.6, -58.5), Vector2(12.2, -57.5)]:
			draw_circle(e + hm, 2.6, Color(1.0, 0.6, 0.25, 0.25 * look))
			draw_circle(e + hm, 0.95, Color(1.0, 0.78, 0.45, look))
	# the sword, point in the floor, both hands on it
	draw_line(Vector2(24, -44) + sw, Vector2(24, 0) + sw, Color(0.36, 0.36, 0.38), 4.4)
	draw_line(Vector2(25.4, -44) + sw, Vector2(25.4, 0) + sw, Color(colour, 0.9), 1.1, true)
	draw_line(Vector2(23, -34) + sw, Vector2(23, -12) + sw, dark, 0.9)
	draw_line(Vector2(15, -44) + sw, Vector2(33, -44) + sw, Color(0.34, 0.27, 0.18), 3.4, true)
	draw_line(Vector2(24, -45) + sw, Vector2(24, -56) + sw, Color(0.24, 0.17, 0.11), 3.2)
	draw_circle(Vector2(24, -57.5) + sw, 2.8, Color(0.42, 0.33, 0.2))
	draw_polyline(PackedVector2Array([Vector2(4, -46) + br, Vector2(12, -38), Vector2(23, -50) + sw]), steel, 5.6, true)
	draw_polyline(PackedVector2Array([Vector2(6, -47) + br, Vector2(13, -41), Vector2(22, -52) + sw]), Color(colour, 0.55), 1.0, true)
	draw_circle(Vector2(23.5, -50) + sw, 3.4, steel.lightened(0.12))
	draw_circle(Vector2(1, -47) + br, 6.4, steel.lightened(0.05))
	draw_arc(Vector2(1, -47) + br, 6.4, -PI * 0.85, PI * 0.1, 14, Color(colour, 0.75), 1.3, true)
	if pt > 0.6:   # sparks where the point bites the stone
		var u := (pt - 0.6) / 0.4
		for i in 7:
			var a := -PI * (0.12 + 0.126 * i)
			var d := Vector2(cos(a), sin(a)) * (6.0 + 20.0 * u)
			draw_line(Vector2(24, 0) + d + Vector2(0, 14.0 * u * u), Vector2(24, 0) + d * 0.75 + Vector2(0, 11.0 * u * u), Color(1.0, 0.75, 0.42, 1.0 - u), 1.3, true)
