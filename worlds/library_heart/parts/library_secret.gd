class_name LibrarySecret
extends Node2D
## A hidden place in the library. A false face (bookcase or wall) covers it until the Wanderer walks
## into it; then it fades, is remembered, and the corner title says a hidden place was found.

signal discovered(key: String)

@export var key := "behind_index"
@export var size := Vector2(180, 240)
@export var colour := Color(0.13, 0.095, 0.07)
var _a := 1.0

func _ready() -> void:
	if LibraryManager.found(key):
		_a = 0.15

func _physics_process(delta: float) -> void:
	var w := get_tree().get_first_node_in_group("wanderer") as Node2D
	if w and not LibraryManager.found(key) and Rect2(global_position - Vector2(0, size.y), size).has_point(w.global_position - Vector2(0, 10)):
		LibraryManager.find(key)
		discovered.emit(key)
		Sound.play(&"secret", null, 0.0)
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if fx:
			var mid := global_position + Vector2(size.x * 0.5, -70)
			fx.flash(mid, 170.0, Fx.GOLD, 0.9)
			fx.motes(mid, 22, Fx.GOLD, 70.0)
			fx.letters(mid, 10, Fx.GOLD, 60.0)
	if LibraryManager.found(key):
		_a = move_toward(_a, 0.15, delta * 1.5)
	if OnScreen.near(self, 600.0):
		queue_redraw()

func _draw() -> void:
	# behind the face: a reading table and a lamp
	draw_rect(Rect2(Vector2(30, -50), Vector2(size.x - 60, 8)), Color(0.2, 0.15, 0.1))
	draw_rect(Rect2(Vector2(40, -42), Vector2(8, 42)), Color(0.15, 0.11, 0.08))
	draw_rect(Rect2(Vector2(size.x - 48, -42), Vector2(8, 42)), Color(0.15, 0.11, 0.08))
	draw_circle(Vector2(size.x * 0.5, -70), 7.0, Color(1.0, 0.8, 0.5, 0.9))
	draw_circle(Vector2(size.x * 0.5, -70), 30.0, Color(1.0, 0.8, 0.5, 0.12))
	# the false face, a bookcase like the others
	draw_rect(Rect2(Vector2(0, -size.y), size), colour * Color(1, 1, 1, _a))
	for k in int(size.y / 48.0):
		var y := -size.y + 44.0 + k * 48.0
		draw_line(Vector2(6, y), Vector2(size.x - 6, y), colour.lightened(0.15) * Color(1, 1, 1, _a), 3.0)
		var x := 10.0
		while x < size.x - 14.0:
			var bw := 7.0 + fmod(x * 0.37 + k, 6.0)
			draw_rect(Rect2(Vector2(x, y - 34.0), Vector2(bw, 32.0)), Color(0.3, 0.17, 0.1) * Color(1, 1, 1, _a))
			x += bw + 1.5
