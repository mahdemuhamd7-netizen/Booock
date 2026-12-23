class_name Keeper
extends Node2D
## The Index Keeper (حارس الفهرس). Placeholder figure; signals when the Wanderer is close enough to talk.

const TALK_RANGE := 120.0
const INK := Color(0.09, 0.08, 0.07)
const ROBE := Color(0.2, 0.17, 0.14)
const RIM := Color(0.95, 0.72, 0.42)

signal player_near_changed(near: bool)

@export var target_path: NodePath
var player_near := false
var talking := false
var facing := 1
var _t := 0.0
var _prompt := 0.0
var _font: Font

func _ready() -> void:
	_font = ThemeDB.fallback_font

func face(x: float) -> void:
	facing = 1 if x > global_position.x else -1

func _process(delta: float) -> void:
	_t += delta
	var target := get_node_or_null(target_path) as Node2D
	if target:
		var near := absf(target.global_position.x - global_position.x) < TALK_RANGE and absf(target.global_position.y - global_position.y) < 60.0
		if near != player_near:
			player_near = near
			player_near_changed.emit(near)
		if near:
			face(target.global_position.x)
	_prompt = move_toward(_prompt, 1.0 if player_near and not talking else 0.0, delta * 4.0)
	queue_redraw()

func _draw() -> void:
	var f := float(facing)
	var breathe := sin(_t * 1.6) * 0.8
	# robe, slightly bent forward
	var robe := PackedVector2Array([
		Vector2(2 * f, -70 + breathe), Vector2(13 + 4 * f, -58 + breathe), Vector2(17, 0),
		Vector2(-17, 0), Vector2(-12 + 3 * f, -56 + breathe),
	])
	draw_colored_polygon(robe, INK)
	draw_line(Vector2(-6, -40), Vector2(-9, -2), ROBE, 2.0)
	draw_line(Vector2(5, -42), Vector2(8, -2), ROBE, 2.0)
	var edge := PackedVector2Array([robe[0], robe[1], robe[2]]) if f > 0 else PackedVector2Array([robe[0], robe[4], robe[3]])
	draw_polyline(edge, RIM.darkened(0.35), 1.6, true)
	var face := Vector2(6 * f, -60 + breathe)
	draw_circle(face, 5.0, Color(0.02, 0.018, 0.016))
	draw_circle(face + Vector2(2 * f, 0), 1.0, Color(1.0, 0.86, 0.6, 0.8))
	# talk prompt
	if _prompt > 0.01:
		var a := _prompt
		var y := -96.0 - 6.0 * (1.0 - a) + sin(_t * 3.0) * 1.5
		draw_circle(Vector2(0, y), 13.0, Color(0, 0, 0, 0.7 * a))
		draw_arc(Vector2(0, y), 13.0, 0, TAU, 24, Color(1, 1, 1, 0.85 * a), 1.5, true)
		for i in 3:
			draw_circle(Vector2(-5 + i * 5, y), 1.6, Color(1, 1, 1, a))
