class_name Keeper
extends Interactable
## The Index Keeper (حارس الفهرس). Drawn in the same ink-and-lamplight style as the Wanderer:
## a tall bent figure in a deep hood, a band of carved marks down his robe like the stone index,
## a closed book held to his chest and a few index marks drifting around him.
## Signals when the Wanderer is close enough to talk.

const TALK_RANGE := 120.0
const INK := Color(0.08, 0.07, 0.062)
const ROBE := Color(0.16, 0.135, 0.11)
const EDGE := Color(0.93, 0.88, 0.78)
const RIM := Color(0.97, 0.74, 0.44)
const GOLD := Color(0.95, 0.72, 0.42)
const BOOK := Color(0.32, 0.14, 0.1)
const HAND := Color(0.82, 0.76, 0.66)

signal player_near_changed(near: bool)

@export var target_path: NodePath
var player_near := false   # same as highlighted; kept for the stage 1 code that reads it
var talking := false
var facing := 1
var _t := 0.0
var _prompt := 0.0
var _turn := 1.0

func _ready() -> void:
	prompt = "تكلّم"
	reach = TALK_RANGE
	reach_up = 60.0

func face(x: float) -> void:
	var f := 1 if x > global_position.x else -1
	if f != facing:
		facing = f
		_turn = 0.0

func _process(delta: float) -> void:
	_t += delta
	_turn = move_toward(_turn, 1.0, delta * 5.0)
	if highlighted != player_near:
		player_near = highlighted
		player_near_changed.emit(player_near)
	var target := get_node_or_null(target_path) as Node2D
	if target and player_near:
		face(target.global_position.x)
	_prompt = move_toward(_prompt, 1.0 if player_near and not talking else 0.0, delta * 4.0)
	if OnScreen.near(self):
		queue_redraw()

func _draw() -> void:
	var f := float(facing)
	Textures.foot_shadow(self, Vector2.ZERO, 20.0)
	var b := sin(_t * 1.6) * 0.8
	var nod := sin(_t * 0.7) * 0.6 + (1.0 if talking else 0.0) * sin(_t * 5.0) * 0.5
	# turning narrows him for a moment instead of snapping
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(lerpf(0.6, 1.0, _turn), 1.0))

	# index marks drifting around him
	for i in 4:
		var a := _t * 0.35 + i * TAU / 4.0
		var p := Vector2(cos(a) * 30.0, -58.0 + sin(a) * 9.0 + sin(_t + i) * 3.0)
		var al := 0.35 + 0.35 * sin(_t * 1.3 + i * 2.0)
		draw_line(p - Vector2(3, 0), p + Vector2(3, 0), GOLD * Color(1, 1, 1, al), 1.6, true)
		draw_line(p + Vector2(-1, 3), p + Vector2(2, 3), GOLD * Color(1, 1, 1, al * 0.7), 1.2, true)

	var sw := sin(_t * 1.1) * 1.2 + (1.0 - _turn) * 4.0 * -f   # the hem sways, and swings out when he turns
	# robe: tall, shoulders bent toward the one he speaks to
	var robe := PackedVector2Array([
		Vector2(3 * f, -82 + b + nod), Vector2(10 * f, -78 + b + nod), Vector2(15 * f, -68 + b + nod),
		Vector2(14 * f, -58 + b), Vector2(17 * f, -40 + b * 0.6), Vector2(20 * f + sw, -14), Vector2(22 * f + sw * 1.4, 0),
		Vector2(14 * f + sw, -3), Vector2(7 * f + sw * 1.2, 0), Vector2(0 + sw, -3), Vector2(-7 * f + sw * 1.2, 0), Vector2(-14 * f + sw, -3), Vector2(-21 * f + sw * 1.4, 0),
		Vector2(-19 * f, -18), Vector2(-16 * f, -46 + b * 0.6), Vector2(-15 * f, -64 + b), Vector2(-10 * f, -76 + b + nod),
	])
	draw_colored_polygon(robe, INK)
	# deep folds falling from the shoulders, the near one catching the lamplight
	for fold in [[Vector2(-6 * f, -60 + b), Vector2(-9 * f + sw, -4)], [Vector2(-1 * f, -56 + b), Vector2(-2 * f + sw, -5)], [Vector2(11 * f, -50 + b), Vector2(15 * f + sw, -6)]]:
		draw_line(fold[0], fold[1], ROBE.darkened(0.25), 1.6, true)
	draw_line(Vector2(12.5 * f, -50 + b), Vector2(17 * f + sw, -6), Color(RIM, 0.25), 1.0, true)
	# inscription band down the front, like the stone index
	var band_x := 6.0 * f
	draw_line(Vector2(band_x, -52 + b), Vector2(band_x + 2 * f, -4), ROBE, 6.0)
	for k in 9:
		var y := -48.0 + k * 5.0 + b * (1.0 - k / 9.0)
		var w := 2.0 + fmod(k * 1.7, 2.5)
		draw_line(Vector2(band_x - w * 0.5 + k * 0.2 * f, y), Vector2(band_x + w * 0.5 + k * 0.2 * f, y), GOLD * Color(1, 1, 1, 0.55 if k % 3 else 0.2), 1.2)
	draw_polyline(robe.slice(0, 7), RIM.darkened(0.15), 1.6, true)
	var ring := robe.duplicate()
	ring.append(robe[0])
	draw_polyline(ring, EDGE * Color(1, 1, 1, 0.35), 1.1, true)

	# deep hood and the eyes inside it
	var face := Vector2(8 * f, -69 + b + nod)
	draw_circle(face, 5.6, Color(0.015, 0.013, 0.012))
	draw_circle(face + Vector2(0.8 * f, -0.5), 3.4, Color(1.0, 0.86, 0.6, 0.1 + 0.04 * sin(_t * 2.0)))
	draw_circle(face + Vector2(2.2 * f, -0.4), 1.0, Color(1.0, 0.86, 0.6, 0.9))
	draw_circle(face + Vector2(-0.6 * f, -0.6), 0.8, Color(1.0, 0.86, 0.6, 0.6))

	# closed book held to the chest
	var bk := Vector2(13 * f, -44 + b * 0.6)
	draw_colored_polygon(PackedVector2Array([bk + Vector2(-5, -7), bk + Vector2(5, -7), bk + Vector2(5, 7), bk + Vector2(-5, 7)]), BOOK)
	draw_line(bk + Vector2(-5 * f, -7), bk + Vector2(-5 * f, 7), GOLD.darkened(0.2), 1.4)
	draw_circle(bk + Vector2(-4 * f, 3), 1.6, HAND)
	draw_circle(bk + Vector2(4 * f, -2), 1.6, HAND)
	draw_set_transform(Vector2.ZERO)

	if _prompt > 0.01:
		var a := _prompt
		var y := -104.0 - 6.0 * (1.0 - a) + sin(_t * 3.0) * 1.5
		draw_circle(Vector2(0, y), 13.0, Color(0, 0, 0, 0.7 * a))
		draw_arc(Vector2(0, y), 13.0, 0, TAU, 24, Color(1, 1, 1, 0.85 * a), 1.5, true)
		for i in 3:
			draw_circle(Vector2(-5 + i * 5, y), 1.6, Color(1, 1, 1, a))
