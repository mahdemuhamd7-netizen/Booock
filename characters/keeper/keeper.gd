class_name Keeper
extends Interactable
## The Index Keeper (حارس الفهرس): stones of the index itself, standing up. A painted body with the carved band
## down its front (tools/draw_art.py beings), a closed book held before it and a few index marks drifting round.
## Signals when the Wanderer is close enough to talk.

const TALK_RANGE := 120.0
const GOLD := Color(0.95, 0.72, 0.42)
const BOOK := Color(0.42, 0.16, 0.12)

signal player_near_changed(near: bool)

@export var target_path: NodePath
var player_near := false   # same as highlighted; kept for the stage 1 code that reads it
var talking := false
var news := false          # has something to say that has not been heard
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
	figure(self, f, _t, b, nod)
	draw_set_transform(Vector2.ZERO)

	if news and _prompt < 0.99 and not talking:
		news_mark(self, Vector2(0, -112), _t)
	if _prompt > 0.01:
		var a := _prompt
		var y := -104.0 - 6.0 * (1.0 - a) + sin(_t * 3.0) * 1.5
		draw_circle(Vector2(0, y), 13.0, Color(0, 0, 0, 0.7 * a))
		draw_arc(Vector2(0, y), 13.0, 0, TAU, 24, Color(1, 1, 1, 0.85 * a), 1.5, true)
		for i in 3:
			draw_circle(Vector2(-5 + i * 5, y), 1.6, Color(1, 1, 1, a))

## a small gold sign over one of the library's people who has something new to say
static func news_mark(c: CanvasItem, at: Vector2, t: float) -> void:
	SoftGlow.paint(c, at, 44.0, Color(GOLD, 0.6 + 0.12 * sin(t * 2.4)))
	Ink.diamond(c, at + Vector2(0, sin(t * 2.0) * 2.0), 10.0, Painted.LINE)
	Ink.diamond(c, at + Vector2(0, sin(t * 2.0) * 2.0), 7.5, GOLD.lightened(0.35))

## him, standing at the canvas's own middle, so that a larger hall can show him larger
static func figure(c: CanvasItem, f: float, t: float, b: float, nod: float) -> void:
	SoftGlow.paint(c, Vector2(0, -46), 92.0, Color(GOLD, 0.15))

	# index marks drifting around him
	for i in 4:
		var a := t * 0.35 + i * TAU / 4.0
		var p := Vector2(cos(a) * 30.0, -58.0 + sin(a) * 9.0 + sin(t + i) * 3.0)
		var al := 0.35 + 0.35 * sin(t * 1.3 + i * 2.0)
		c.draw_line(p - Vector2(3, 0), p + Vector2(3, 0), GOLD * Color(1, 1, 1, al), 1.6, true)
		c.draw_line(p + Vector2(-1, 3), p + Vector2(2, 3), GOLD * Color(1, 1, 1, al * 0.7), 1.2, true)

	Painted.body(c, Painted.of("res://characters/people/art/%s.png", "keeper"), Vector2(0, 3), 105.0, f, func(u: float) -> Vector2:
		return Vector2(0, (b + nod) * clampf((0.6 - u) / 0.3, 0.0, 1.0)))

	# deep hood and the eyes inside it
	var face := Vector2(8 * f, -69 + b + nod)
	c.draw_circle(face, 5.6, Color(0.015, 0.013, 0.012))
	c.draw_circle(face + Vector2(0.8 * f, -0.5), 3.4, Color(1.0, 0.86, 0.6, 0.1 + 0.04 * sin(t * 2.0)))
	c.draw_circle(face + Vector2(2.2 * f, -0.4), 1.0, Color(1.0, 0.86, 0.6, 0.9))
	c.draw_circle(face + Vector2(-0.6 * f, -0.6), 0.8, Color(1.0, 0.86, 0.6, 0.6))

	# closed book held to the chest
	var bk := Vector2(13 * f, -44 + b * 0.6)
	Painted.book(c, Rect2(bk - Vector2(5, 8), Vector2(10, 16)), BOOK)
	for q: Vector2 in [Vector2(-6 * f, 4), Vector2(6 * f, -2)]:
		Ink.diamond(c, bk + q, 3.4, Painted.LINE)
		Ink.diamond(c, bk + q, 2.2, GOLD.lightened(0.4))
