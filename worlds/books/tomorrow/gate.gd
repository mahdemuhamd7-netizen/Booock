extends MorrowPlace
## 1. The gate of tomorrow. A dry seedling stands at the foot of a cliff too high to climb. Watered today,
## by tomorrow it is a tree whose branches go up to the top. This place teaches the dawn arch.

const SEED_X := 640.0
const BRANCHES := [Rect2(596, -100, 104, 12), Rect2(606, -190, 94, 12), Rect2(586, -282, 114, 12), Rect2(536, -362, 70, 12)]
var watered := false
var _branches: Array[CollisionShape2D] = []
var _grow := 0.0      # how grown the tree stands in the drawing

func _build() -> void:
	_branches = solids(BRANCHES, true)
	choice(Vector2(SEED_X, 0), "اسقِ النبتة", func(): _water(), 46.0)
	arch(Vector2(430, 0))
	guide("arch", Vector2(300, 0))

func _water() -> void:
	watered = true
	Sound.play(&"drop", global_position + Vector2(SEED_X, -10), 0.05, -2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(global_position + Vector2(SEED_X, -14), 10, Color(0.6, 0.8, 1.0), 14.0)

func tree_up() -> bool:
	return is_solved() or (ahead() and watered)

func _turned(_ahead: bool) -> void:
	stand(_branches, tree_up())

func _tick(delta: float) -> void:
	_grow = move_toward(_grow, 1.0 if tree_up() else 0.0, delta * 3.0)
	if not is_solved() and at().x > 712.0 and at().y < -290.0:
		solve()

func _solved() -> void:
	stand(_branches, true)
	world.say(DialogueLines.TOMORROW_ROAD)

func hint_spot() -> Vector2:
	if not watered:
		return global_position + Vector2(SEED_X, -30)
	if not ahead():
		return global_position + Vector2(430, -60)
	return global_position + Vector2(SEED_X, -200)

func _draw() -> void:
	# the wall of the town with its gateway, and the cliff the gate stands under
	Textures.rect(self, Rect2(-40, -420, 260, 420), STONE.darkened(0.2), 0.4)
	draw_rect(Rect2(40, -170, 80, 170), Color(0.05, 0.05, 0.07))
	draw_arc(Vector2(80, -170), 40.0, PI, TAU, 14, STONE.lightened(0.1), 8.0)
	# a dawn window over the seedling: tomorrow's tree, or tomorrow's dry stick
	var win := window(Rect2(470, -260, 76, 96))
	var foot := Vector2(win.get_center().x, win.end.y - 4)
	if watered:
		draw_line(foot, foot + Vector2(0, -60), WOOD.darkened(0.2), 4.0)
		for k in 3:
			var y := -18.0 - k * 18.0
			draw_line(foot + Vector2(0, y), foot + Vector2(-14 + (k % 2) * 28, y - 8), WOOD.darkened(0.2), 2.0)
			draw_circle(foot + Vector2(-14 + (k % 2) * 28, y - 10), 8.0, Color(0.32, 0.5, 0.28))
		draw_circle(foot + Vector2(0, -66), 12.0, Color(0.34, 0.54, 0.3))
	else:
		draw_line(foot, foot + Vector2(3, -24), WOOD.darkened(0.3), 2.0)
	# the seedling, or the tree it grew into
	var base := Vector2(SEED_X, 0)
	draw_rect(Rect2(base + Vector2(-16, -10), Vector2(32, 10)), Color(0.26, 0.18, 0.12) if not watered else Color(0.18, 0.12, 0.09))
	if _grow < 0.05:
		draw_line(base + Vector2(0, -8), base + Vector2(2, -30), WOOD.darkened(0.2), 2.0)
		if watered:
			draw_circle(base + Vector2(3, -32), 4.0, Color(0.4, 0.62, 0.32))
			draw_circle(base + Vector2(-3, -12), 2.0, Color(0.6, 0.8, 1.0, 0.7))
		else:
			draw_line(base + Vector2(2, -26), base + Vector2(8, -30), WOOD.darkened(0.2), 1.5)
	else:
		var g := _grow
		draw_colored_polygon(PackedVector2Array([base + Vector2(-14, 0), base + Vector2(14, 0), base + Vector2(8, -380 * g), base + Vector2(-8, -380 * g)]), WOOD)
		for r in BRANCHES:
			var y: float = r.position.y * g
			draw_rect(Rect2(r.position.x, y, r.size.x, 8), WOOD.lightened(0.05))
			for k in 4:
				draw_circle(Vector2(r.position.x + 10 + k * r.size.x / 4.0, y - 6), 11.0 * g, Color(0.28, 0.46, 0.26).lerp(Color(0.5, 0.62, 0.3), 0.3 * sin(_t + k)))
		draw_circle(base + Vector2(-20, -400 * g), 34.0 * g, Color(0.3, 0.48, 0.27))
		draw_circle(base + Vector2(26, -420 * g), 28.0 * g, Color(0.34, 0.52, 0.3))
	if world.hinting(place):
		draw_arc(base + Vector2(0, -20), 30.0, 0.0, TAU, 20, Color(DAWN, 0.7), 2.0, true)
