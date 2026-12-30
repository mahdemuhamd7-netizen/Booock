class_name TeamLogo
extends Control
## The makers' sign: a drop of ink falls, rings out on the page, and leaves a pen's nib and their name.
## `t` runs 0 to 1 over the whole of it, fading at the end.

const NAME := "Team Grefy"
const RIGHTS := "© 2026 Team Grefy. All rights reserved."
var t := 0.0

func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5 + Vector2(0, -46)
	var out := 1.0 - smoothstep(0.86, 1.0, t)
	var drop := clampf(t / 0.16, 0.0, 1.0)
	if t < 0.16:
		var y := lerpf(-size.y * 0.55, 0.0, drop * drop)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, y - 26), c + Vector2(7, y - 6), c + Vector2(5, y + 3), c + Vector2(0, y + 6), c + Vector2(-5, y + 3), c + Vector2(-7, y - 6)]), Ink.GOLD)
		return
	var u := (t - 0.16) / 0.84
	for k in 3:
		var v := clampf(u * 2.6 - k * 0.22, 0.0, 1.0)
		if v > 0.0 and v < 1.0:
			draw_arc(c, 20.0 + 190.0 * v, 0, TAU, 64, Color(Ink.GOLD, (1.0 - v) * 0.8), 3.0 * (1.0 - v) + 0.5, true)
	var form := ease(clampf(u / 0.28, 0.0, 1.0), 0.3)
	SoftGlow.paint(self, c, 210.0 * form, Color(Ink.INK.lightened(0.25), 0.75 * out))
	draw_arc(c, 74.0 * form, 0, TAU, 72, Color(Ink.GOLD, out), 3.0, true)
	draw_arc(c, 66.0 * form, 0, TAU, 72, Color(Ink.GOLD, 0.35 * out), 1.2, true)
	# the nib, point down, with its slit and eye
	var s := 48.0 * form
	var nib := PackedVector2Array()
	for p in [Vector2(-0.34, -0.95), Vector2(0.34, -0.95), Vector2(0.52, -0.2), Vector2(0.3, 0.42), Vector2(0, 1.02), Vector2(-0.3, 0.42), Vector2(-0.52, -0.2)]:
		nib.append(c + p * s)
	if form > 0.05:
		draw_colored_polygon(nib, Color(Ink.PAPER, out))
		draw_line(c + Vector2(0, -0.12) * s, c + Vector2(0, 0.98) * s, Color(Ink.INK, out), 2.4, true)
		draw_circle(c + Vector2(0, -0.2) * s, 0.12 * s, Color(Ink.INK, out))
		draw_line(c + Vector2(-0.4, -0.7) * s, c + Vector2(0.4, -0.7) * s, Color(Ink.GOLD, out), 3.0, true)
	# the name, letter by letter
	var font := Ink.bold()
	var wide := font.get_string_size(NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
	var x := c.x - wide * 0.5
	for i in NAME.length():
		var a := smoothstep(0.0, 1.0, clampf((u - 0.2 - i * 0.022) / 0.14, 0.0, 1.0))
		var w := font.get_string_size(NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
		draw_string(font, Vector2(x, c.y + 158.0 + 16.0 * (1.0 - a)), NAME[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Color(Ink.PAPER, a * out))
		x += w
	var tail := smoothstep(0.5, 0.62, u) * out
	var says := tr("يقدّم")
	var sw := Ink.regular().get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	draw_string(Ink.regular(), Vector2(c.x - sw * 0.5, c.y + 206.0), says, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(Ink.GOLD, tail))
