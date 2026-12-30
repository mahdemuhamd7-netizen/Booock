extends Node2D
## One layer of what is seen behind or before the round hall. depth 0 = the halls beyond, storey over storey,
## pale with distance; 1 = the near arcade, every other bay open on them, the rest corridors of books; 2 = what
## hangs close to the eye. The first two are a painted storey repeated (tools/draw_art.py), one draw each, and
## never redrawn: a phone moves them and no more.

@export_range(0, 2) var depth := 0

const NEAR := Color(0.025, 0.022, 0.02)
const GOLD := Color(0.95, 0.72, 0.42)
const TOP := -1620.0            # storeys are 560 high, and their floors meet the library's
const STOREY := 560.0

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if depth == 0:
		add_child(FarLife.new())

func _draw() -> void:
	if depth == 2:
		_draw_near()
		return
	var t := Painted.of(LibraryHeart.ART, ["nave", "bays"][depth])
	var r := Rect2(-400, TOP, 7000, STOREY * 4.0)
	draw_texture_rect_region(t, r, Rect2(Vector2(r.position.x * LibraryHeart.FINE, 0), r.size * LibraryHeart.FINE))

## Close to the eye, and only up under each ceiling: chains and dead lanterns. They frame the
## view as it passes and never cross the floor or the Wanderer.
func _draw_near() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for y: float in [-1090.0, -460.0, 100.0]:
		var x := 3700.0
		while x < 7400.0:
			match rng.randi() % 2:
				0:
					var n := rng.randi_range(2, 4)
					_chain(Vector2(x, y), n)
					_lantern(Vector2(x, y + n * 14.0 + 6.0))
				1:
					_chain(Vector2(x, y), rng.randi_range(4, 7))
					_chain(Vector2(x + 34.0, y), rng.randi_range(2, 4))
			x += rng.randf_range(520.0, 860.0)

func _chain(top: Vector2, n: int) -> void:
	for k in n:
		var c := top + Vector2(0, k * 14.0)
		if k % 2:
			draw_line(c - Vector2(0, 8), c + Vector2(0, 8), NEAR, 4.0)
		else:
			draw_arc(c, 6.0, 0, TAU, 12, NEAR, 3.0, true)

func _lantern(p: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(-16, 8), p + Vector2(0, -8), p + Vector2(16, 8)]), NEAR)
	draw_rect(Rect2(p + Vector2(-13, 34), Vector2(26, 5)), NEAR)
	for x in [-11.0, 0.0, 11.0]:
		draw_line(p + Vector2(x, 8), p + Vector2(x, 36), NEAR, 3.0)
	draw_line(p + Vector2(-16, 8), p + Vector2(16, 8), GOLD.darkened(0.7), 1.5)

## Far away among the halls beyond: windows that burn low and brighten, and one lamp that goes slowly from
## arch to arch along the galleries, though nobody is seen to carry it.
class FarLife extends Node2D:
	var _t := 0.0
	var _wait := 0.0

	func _process(delta: float) -> void:
		_t += delta
		_wait -= delta
		if _wait <= 0.0 and OnScreen.near(self, 1600.0, Vector2(1900, -200)):
			_wait = 0.066                   # so far off, fifteen times a second is smooth
			queue_redraw()

	func _draw() -> void:
		for storey in 3:
			for k in 9:
				var a := 0.5 + 0.5 * sin(_t * (0.3 + 0.07 * (k % 4)) + k * 2.1 + storey)
				SoftGlow.paint(self, Vector2(572.0 + k * 312.0, TOP + STOREY * (storey + 1.0) + 240.0), 74.0, Color(1.0, 0.7, 0.38, 0.05 + 0.2 * a * a))
			var x := 700.0 + pingpong(_t * 26.0 + storey * 900.0, 2500.0)
			SoftGlow.paint(self, Vector2(x, TOP + STOREY * (storey + 1.0) + 306.0 + 2.0 * sin(_t * 3.0)), 46.0, Color(1.0, 0.86, 0.6, 0.7))
