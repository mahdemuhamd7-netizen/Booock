class_name LibraryPerson
extends Node2D
## One of the library's people, drawn in the same ink-and-lamplight style as the Wanderer and the Keeper:
## dark cloth, a pale outline, one lit edge, small warm eyes in a dark face. Each has an outline of their
## own and one habit they never stop. Drawn facing right; they turn to whoever comes near.
## No lines are given to them until their scenes are written.

const INK := Color(0.075, 0.066, 0.058)
const INK_BACK := Color(0.14, 0.12, 0.1)
const EDGE := Color(0.93, 0.88, 0.78)
const PAPER := Color(0.9, 0.86, 0.76)
const HAND := Color(0.84, 0.78, 0.68)
const EYE := Color(1.0, 0.88, 0.62)
const VOID := Color(0.015, 0.013, 0.012)
const NOTICE := 220.0

@export_enum("scribe", "merchant", "bearer", "knight") var kind := "scribe"
@export var title := ""
@export var colour := Color(0.6, 0.6, 0.6)
@export var reserved := false   # a place kept, with no role yet (the Last Knight): still as a statue
var facing := -1
var _turn := 1.0
var _t := 0.0
var _font: Font

func _ready() -> void:
	_font = load("res://resources/fonts/Amiri-Regular.ttf")

func _process(delta: float) -> void:
	_t += delta
	_turn = move_toward(_turn, 1.0, delta * 5.0)
	var who := get_tree().get_first_node_in_group("wanderer") as Node2D
	if who and not reserved:
		var d := who.global_position - global_position
		if absf(d.y) < 90.0 and absf(d.x) < NOTICE and absf(d.x) > 6.0 and int(signf(d.x)) != facing:
			facing = int(signf(d.x))
			_turn = 0.0
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing * lerpf(0.6, 1.0, _turn), 1.0))
	match kind:
		"scribe": _draw_scribe()
		"merchant": _draw_merchant()
		"bearer": _draw_bearer()
		"knight": _draw_knight()
	draw_set_transform(Vector2.ZERO)
	var w := _font.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, 18).x
	draw_string(_font, Vector2(-w * 0.5, -104), title, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(colour, 0.45 if reserved else 0.9))

## Cloth: filled dark, outlined pale all round, and lit along the first `lit` points (the front).
func _cloth(pts: PackedVector2Array, lit: int, fill := INK) -> void:
	draw_colored_polygon(pts, fill)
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
	_cloth(PackedVector2Array([
		Vector2(-3, -88 + b), Vector2(5, -74 + b), Vector2(9, -63 + b), Vector2(7, -52 + b), Vector2(9, -30), Vector2(14, 0),
		Vector2(8, -3), Vector2(3, 0), Vector2(-2, -3), Vector2(-7, 0), Vector2(-16, -1),
		Vector2(-11, -26), Vector2(-7, -50 + b), Vector2(-9, -62 + b), Vector2(-7, -76 + b)]), 6)
	for k in 3:   # her sleeves of narrow pages, stitched at the hem
		draw_line(Vector2(-9 + k * 6, -8), Vector2(-6 + k * 5, -26), Color(PAPER, 0.16), 2.4, true)
	_face(Vector2(3.4, -62 + b), 4.6)
	# the ribbon, over her left hand and down to the floor
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in 13:
		var t := k / 12.0
		var x := 17.0 + sin(t * 5.0 + _t * 0.9) * 2.2 * t + 10.0 * t * t
		var y := lerpf(-36.0 + b, -1.5, sin(t * PI * 0.5))
		left.append(Vector2(x - 6.0, y))
		right.append(Vector2(x + 6.0, y))
	for k in 12:
		draw_colored_polygon(PackedVector2Array([left[k], right[k], right[k + 1], left[k + 1]]), PAPER.darkened(0.12 + 0.3 * k / 12.0))
	for k in range(1, 11):   # written lines sliding down it
		var t := fmod(k + _t * 0.55, 10.0) / 12.0 + 0.04
		var i := int(t * 12.0)
		var p := left[i].lerp(left[i + 1], t * 12.0 - i)
		draw_line(p + Vector2(2, 0), p + Vector2(6.0 + fmod(k * 2.3, 4.0), 0), Color(0.2, 0.22, 0.42, 0.8), 1.0)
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
	# the hat, a page tucked in its band
	draw_colored_polygon(PackedVector2Array([Vector2(-17, -57 + b), Vector2(-5, -61 + b), Vector2(0, -73 + b), Vector2(9, -72 + b), Vector2(12, -61 + b), Vector2(25, -58 + b), Vector2(10, -55.5 + b)]), Color(0.17, 0.12, 0.08))
	draw_polyline(PackedVector2Array([Vector2(0, -73 + b), Vector2(9, -72 + b), Vector2(12, -61 + b), Vector2(25, -58 + b)]), colour, 1.6, true)
	draw_line(Vector2(-3.5, -62.5 + b), Vector2(11.5, -62.5 + b), Color(0.45, 0.2, 0.13), 2.4)
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -63 + b), Vector2(-7, -78 + b), Vector2(-2, -79 + b), Vector2(1, -64 + b)]), PAPER)
	# the hand and its fan of pages, opening and closing
	var hand := Vector2(25, -34 + b * 1.6)
	var open := 0.5 + 0.5 * sin(_t * 1.1)
	for k in 5:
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
	var hook := Vector2(29, -88 + b * 0.5)
	var lamp := hook + Vector2(sin(swing), cos(swing)) * 22.0
	for k in 4:
		draw_circle(lamp, (12.0 + k * 11.0) * fl, Color(colour, 0.1 - k * 0.02))
	_cloth(PackedVector2Array([
		Vector2(9, -73 + b), Vector2(14, -62 + b), Vector2(9, -52 + b), Vector2(11, -28), Vector2(15, 0),
		Vector2(9, -5), Vector2(5, 0), Vector2(0, -6), Vector2(-5, 0), Vector2(-10, -5), Vector2(-17, 0),
		Vector2(-17, -30), Vector2(-16, -58 + b), Vector2(-11, -76 + b), Vector2(-2, -81 + b)]), 5)
	for k in 3:   # heavy folds
		draw_line(Vector2(-11 + k * 6, -52 + b), Vector2(-13 + k * 8, -8), Color(INK_BACK, 0.9), 1.6, true)
	for k in 4:   # wrappings round the neck, against the cold down here
		draw_line(Vector2(-6, -57 + b + k * 2.6), Vector2(11 - k * 0.6, -55 + b + k * 2.4), INK_BACK.lightened(0.09 * (k % 2)), 2.2, true)
	_face(Vector2(7.4, -65 + b), 4.8)
	# the crooked pole
	var pole := PackedVector2Array([Vector2(17, 0), Vector2(18.5, -34), Vector2(16.5, -66), Vector2(19, -88 + b * 0.5), Vector2(24, -93 + b * 0.5), hook])
	draw_polyline(pole, Color(0.27, 0.19, 0.12), 3.0, true)
	draw_polyline(pole.slice(1), Color(colour, 0.5), 0.9, true)
	for hy in [-46.0, -33.0]:
		draw_line(Vector2(2, hy - 5 + b), Vector2(17.6, hy + b * 0.5), INK, 4.6, true)
		draw_circle(Vector2(17.8, hy + b * 0.5), 2.0, HAND)
	# the lantern
	draw_line(hook, lamp - Vector2(0, 9), Color(0.2, 0.15, 0.1), 1.4, true)
	draw_colored_polygon(PackedVector2Array([lamp + Vector2(-5, -5), lamp + Vector2(5, -5), lamp + Vector2(6.5, 8), lamp + Vector2(-6.5, 8)]), Color(1.0, 0.72, 0.36, 0.55))
	draw_circle(lamp + Vector2(0, 3), 3.0 * fl, Color(1.0, 0.95, 0.78))
	draw_colored_polygon(PackedVector2Array([lamp + Vector2(-7, -5), lamp + Vector2(0, -11), lamp + Vector2(7, -5)]), Color(0.2, 0.15, 0.1))
	draw_rect(Rect2(lamp + Vector2(-7.5, 8), Vector2(15, 2.6)), Color(0.2, 0.15, 0.1))
	for x in [-5.6, 0.0, 5.6]:
		draw_line(lamp + Vector2(x * 0.85, -5), lamp + Vector2(x, 8), Color(0.2, 0.15, 0.1), 1.0)

## The Last Knight: kneeling over his planted sword, plates gone dull, his crest a bunch of torn pages.
## He does not move; only the crest stirs.
func _draw_knight() -> void:
	var steel := Color(0.17, 0.165, 0.165)
	var dark := Color(0.09, 0.087, 0.088)
	# torn cape down his back
	_cloth(PackedVector2Array([Vector2(-5, -53), Vector2(-14, -46), Vector2(-21, -22), Vector2(-29, 0), Vector2(-22, -4), Vector2(-17, 0), Vector2(-11, -5), Vector2(-4, 0), Vector2(2, -30)]), 0, dark)
	# back leg along the floor, front knee raised
	draw_polyline(PackedVector2Array([Vector2(-4, -22), Vector2(-3, -4), Vector2(-17, -3)]), dark.lightened(0.05), 8.0, true)
	draw_polyline(PackedVector2Array([Vector2(-2, -22), Vector2(14, -23), Vector2(13, -3)]), steel, 8.0, true)
	draw_circle(Vector2(14, -23), 5.4, steel.lightened(0.08))
	draw_line(Vector2(10, -1.8), Vector2(21, -1.8), steel, 4.0, true)
	draw_arc(Vector2(14, -23), 5.4, -PI * 0.7, PI * 0.35, 12, Color(colour, 0.8), 1.2, true)
	# breastplate and shoulder
	_cloth(PackedVector2Array([Vector2(8, -52), Vector2(12, -42), Vector2(8, -30), Vector2(6, -20), Vector2(-9, -20), Vector2(-10, -38), Vector2(-6, -52)]), 4, steel)
	for k in 3:
		draw_line(Vector2(-8, -34 + k * 5), Vector2(8 - k, -33 + k * 5), dark, 1.2, true)
	# helm bowed over the hilt
	for k in 6:
		var a := PI * (0.98 + k * 0.07) + sin(_t * 0.9 + k * 0.8) * 0.05
		var root := Vector2(1, -68)
		var tip := root + Vector2(cos(a), sin(a)) * (20.0 - absf(k - 2.5) * 2.0)
		draw_line(root, tip, PAPER.darkened(0.3 + 0.07 * (k % 3)), 2.6, true)
	_cloth(PackedVector2Array([Vector2(4, -70), Vector2(12, -64), Vector2(15, -55), Vector2(10, -49), Vector2(0, -51), Vector2(-4, -60), Vector2(-2, -68)]), 4, steel.lightened(0.04))
	draw_line(Vector2(5, -59.5), Vector2(14, -57), VOID, 2.6, true)
	draw_line(Vector2(9.5, -56), Vector2(10.5, -51), VOID, 1.2, true)
	# the sword, point in the floor, both hands on it
	draw_line(Vector2(24, -44), Vector2(24, 0), Color(0.36, 0.36, 0.38), 4.4)
	draw_line(Vector2(25.4, -44), Vector2(25.4, 0), Color(colour, 0.9), 1.1, true)
	draw_line(Vector2(23, -34), Vector2(23, -12), dark, 0.9)
	draw_line(Vector2(15, -44), Vector2(33, -44), Color(0.34, 0.27, 0.18), 3.4, true)
	draw_line(Vector2(24, -45), Vector2(24, -56), Color(0.24, 0.17, 0.11), 3.2)
	draw_circle(Vector2(24, -57.5), 2.8, Color(0.42, 0.33, 0.2))
	draw_polyline(PackedVector2Array([Vector2(4, -46), Vector2(12, -38), Vector2(23, -50)]), steel, 5.6, true)
	draw_polyline(PackedVector2Array([Vector2(6, -47), Vector2(13, -41), Vector2(22, -52)]), Color(colour, 0.55), 1.0, true)
	draw_circle(Vector2(23.5, -50), 3.4, steel.lightened(0.12))
	draw_circle(Vector2(1, -47), 6.4, steel.lightened(0.05))
	draw_arc(Vector2(1, -47), 6.4, -PI * 0.85, PI * 0.1, 14, Color(colour, 0.75), 1.3, true)
