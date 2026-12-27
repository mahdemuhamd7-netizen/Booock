class_name HintGuide
extends Node2D
## The optional help for a puzzle that holds him up, in three steps, and only if hints are on:
## first a faint stir of light round the thing that matters (a nudge to look there); later a trail of
## ink motes along the floor from him towards it (the way to go); last the puzzle's own drawing shows
## the answer (each puzzle draws that itself when its world says hint_level 3).
## The world gives hint_place(), hint_level(i) and hint_target(i).

const INK := Color(1.0, 0.82, 0.5)
var world: Node
var _t := 0.0

func _ready() -> void:
	z_index = 2

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var i: int = world.hint_place()
	var level: int = world.hint_level(i)
	if level < 1:
		return
	var at: Vector2 = world.hint_target(i) - global_position
	# 1: a faint stir of light round the thing
	var c := at + Vector2(0, -40)
	SoftGlow.paint(self, c, 70.0, Color(INK, 0.1 + 0.05 * sin(_t * 1.6)))
	for k in 8:
		var a := _t * 0.6 + k * TAU / 8.0
		var r := 36.0 + 8.0 * sin(_t * 1.3 + k)
		draw_circle(c + Vector2(cos(a), sin(a) * 0.7) * r, 2.6, Color(INK, 0.45 + 0.3 * sin(_t * 2.0 + k)))
	if level < 2:
		return
	# 2: a trail of motes on the floor from him towards it, moving the way to go
	var from: Vector2 = world.wanderer.global_position - global_position
	var d := at - from
	if d.length() < 40.0:
		return
	var dir := d.normalized()
	var n := clampi(int(d.length() / 30.0), 2, 14)
	var step := d / float(n + 1)
	for k in n:
		var u := fposmod(_t * 0.9 - k * 0.14, 1.0)
		var p := from + step * (k + 1) + Vector2(0, -8)
		var a := 0.75 * (0.35 + 0.65 * u)
		# a small chevron pointing the way, in the Wanderer's gold
		draw_polyline(PackedVector2Array([p - dir * 5.0 + dir.orthogonal() * 5.0, p + dir * 3.0, p - dir * 5.0 - dir.orthogonal() * 5.0]), Color(INK, a), 2.2, true)
