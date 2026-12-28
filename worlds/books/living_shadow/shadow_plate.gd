class_name ShadowPlate
extends Node2D
## A stone that gives under a foot, his or his shadow's, and holds something open only while it is stood on.

const HALF := 30.0
var heavy := false            ## gives only under a great shadow
var _down := 0.0
var _was := false

func _init(at := Vector2.ZERO) -> void:
	position = at

func world() -> LivingShadow:
	return get_tree().get_first_node_in_group("living_shadow") as LivingShadow

func under(b: CharacterBody2D) -> bool:
	var d := b.global_position - global_position
	return absf(d.x) <= HALF and (not heavy or (b is Shade and b.size > 1.5)) and absf(d.y) < 5.0

func pressed() -> bool:
	var w := world()
	return under(w.wanderer) or (w.shade.alive and under(w.shade))

func _physics_process(_delta: float) -> void:
	var on := pressed()
	if on != _was:
		_was = on
		Sound.play(&"lever" if on else &"tap", global_position, 0.05, -8.0)

func _process(delta: float) -> void:
	_down = move_toward(_down, 1.0 if _was else 0.0, delta * 8.0)
	if OnScreen.near(self, 200.0):
		queue_redraw()

func _draw() -> void:
	var y := -5.0 + 4.0 * _down
	if _down > 0.0:
		SoftGlow.paint(self, Vector2(0, -4), 60.0, Color(LivingShadow.SHADE, 0.4 * _down))
	draw_rect(Rect2(-HALF - 4, -2, HALF * 2 + 8, 5), Color(0.08, 0.07, 0.12))
	draw_rect(Rect2(-HALF, y, HALF * 2, 6), Color(0.36, 0.31, 0.46))
	draw_line(Vector2(-HALF, y), Vector2(HALF, y), LivingShadow.SHADE.lightened(0.2), 2.0)
	if heavy:
		for k in 3:
			draw_rect(Rect2(-20 + k * 15, y + 1, 10, 4), Color(0.1, 0.08, 0.15))
