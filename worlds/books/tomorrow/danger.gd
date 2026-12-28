extends MorrowPlace
## 4. The corridor of danger. The way out is a door the keeper opens at dawn, so it is passed tomorrow; but
## the dawn windows show what tomorrow brings on the way: a cracked beam come down across the corridor,
## and the far end flooded from a leaking pipe. Each is stopped by a small act today: the loose post
## knocked upright under the beam with a slash, and the pipe's valve turned shut.

const BEAM_X := 360.0
const POST := Vector2(BEAM_X, -50)
const FLOOD := Vector2(700, 1000)
const VALVE_X := 580.0
const DOOR_X := 1140.0
var propped := false
var valve_shut := false
var _fallen: Array[CollisionShape2D] = []
var _door: Array[CollisionShape2D] = []
var _strike := StrikeSpot.new()
var _valve: Interactable

func _build() -> void:
	add_child(_strike)
	_fallen = solids([Rect2(BEAM_X - 36, -130, 72, 130)])
	_door = solids([Rect2(DOOR_X, -200, 40, 200)])
	_valve = choice(Vector2(VALVE_X, 0), "اقفل الصمام", func(): _turn_valve(), 44.0)
	arch(Vector2(190, 0))

func _turn_valve() -> void:
	valve_shut = not valve_shut
	_valve.prompt = "افتح الصمام" if valve_shut else "اقفل الصمام"
	Sound.play(&"lever", global_position + Vector2(VALVE_X, -40), 0.05, -2.0)

func beam_down() -> bool:
	return ahead() and not propped and not is_solved()

func flooded() -> bool:
	return ahead() and not valve_shut and not is_solved()

func _turned(_ahead: bool) -> void:
	stand(_fallen, beam_down())
	stand(_door, not ahead() and not is_solved())

func _tick(_delta: float) -> void:
	var l := at()
	if not ahead() and not propped and not is_solved():
		if _strike.struck(world.wanderer, [global_position + POST], 26.0) >= 0:
			propped = true
			Sound.play(&"seal_crack", global_position + POST, 0.05, -2.0)
			var fx := get_tree().get_first_node_in_group("fx") as Fx
			if fx:
				fx.shake(3.0)
				fx.motes(global_position + POST, 10, Color(0.7, 0.6, 0.5), 20.0)
	if flooded() and l.x > FLOOD.x and l.x < FLOOD.y:
		back_to(Vector2(FLOOD.x - 90.0, 0))
	if not is_solved() and l.x > DOOR_X + 46.0:
		solve()

func _solved() -> void:
	propped = true
	valve_shut = true
	_turned(ahead())

func hint_spot() -> Vector2:
	if not propped:
		return global_position + POST
	if not valve_shut:
		return global_position + Vector2(VALVE_X, -30)
	return global_position + Vector2(190, -60)

func _draw() -> void:
	# the corridor's back wall
	Textures.rect(self, Rect2(100, -200, 1080, 200), Color(0.16, 0.14, 0.18), 0.3)
	# the beam over the corridor: cracked, hanging today; across the floor tomorrow unless held up
	if beam_down():
		draw_colored_polygon(PackedVector2Array([Vector2(BEAM_X - 40, 0), Vector2(BEAM_X + 40, 0), Vector2(BEAM_X + 30, -130), Vector2(BEAM_X - 30, -126)]), WOOD.darkened(0.1))
		for k in 6:
			draw_circle(Vector2(BEAM_X - 50 + k * 20, -4), 4.0, Color(0.4, 0.34, 0.3))
	else:
		draw_rect(Rect2(BEAM_X - 60, -200, 120, 26), WOOD.darkened(0.1))
		draw_line(Vector2(BEAM_X - 8, -200), Vector2(BEAM_X + 6, -176), Color(0.08, 0.06, 0.06), 2.0)
		draw_line(Vector2(BEAM_X + 6, -176), Vector2(BEAM_X - 2, -174), Color(0.08, 0.06, 0.06), 2.0)
		# the post under it: leaning loose today, until knocked upright
		if propped or is_solved():
			draw_rect(Rect2(BEAM_X - 6, -174, 12, 174), WOOD)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(BEAM_X + 30, 0), Vector2(BEAM_X + 42, 0), Vector2(BEAM_X - 4, -168), Vector2(BEAM_X - 16, -168)]), WOOD)
			if world.hinting(place):
				draw_arc(POST, 22.0, 0.0, TAU, 16, Color(DAWN, 0.7), 2.0, true)
	# the pipe along the top, the valve on the wall, the drip
	draw_rect(Rect2(500, -196, 600, 10), Color(0.32, 0.34, 0.36))
	draw_circle(Vector2(VALVE_X, -60), 12.0, Color(0.5, 0.2, 0.18))
	draw_arc(Vector2(VALVE_X, -60), 12.0, _t * (0.0 if valve_shut else 0.0), TAU, 12, Color(0.3, 0.12, 0.1), 3.0)
	draw_line(Vector2(VALVE_X, -186), Vector2(VALVE_X, -72), Color(0.32, 0.34, 0.36), 4.0)
	if not valve_shut and not is_solved() and not ahead():
		var y := -186.0 + fposmod(_t * 160.0, 186.0)
		draw_circle(Vector2(860, y), 2.5, Color(0.5, 0.7, 1.0, 0.8))
	if flooded():
		var h := 120.0 + sin(_t * 1.5) * 4.0
		draw_rect(Rect2(FLOOD.x, -h, FLOOD.y - FLOOD.x, h), Color(0.18, 0.34, 0.5, 0.75))
		for k in 6:
			draw_line(Vector2(FLOOD.x + k * 50, -h + sin(_t * 2.0 + k) * 2.0), Vector2(FLOOD.x + k * 50 + 30, -h + sin(_t * 2.0 + k + 1) * 2.0), Color(0.6, 0.78, 0.95, 0.6), 1.5)
	# the door at the end: shut today; the keeper opens it at dawn
	if not ahead() and not is_solved():
		draw_rect(Rect2(DOOR_X, -200, 40, 200), WOOD.darkened(0.1))
		draw_circle(Vector2(DOOR_X + 10, -96), 4.0, Color(0.7, 0.6, 0.3))
	else:
		draw_rect(Rect2(DOOR_X, -200, 6, 200), WOOD.darkened(0.2))
		SoftGlow.paint(self, Vector2(DOOR_X + 30, -100), 90.0, Color(DAWN, 0.25))
	# dawn windows in the wall: tomorrow at the beam, tomorrow at the far end
	var w1 := window(Rect2(230, -186, 64, 52))
	if propped:
		draw_rect(Rect2(w1.position.x + 6, w1.position.y + 6, w1.size.x - 12, 6), WOOD)
		draw_rect(Rect2(w1.get_center().x - 2, w1.position.y + 12, 4, w1.size.y - 16), WOOD)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(w1.position.x + 10, w1.end.y - 2), Vector2(w1.end.x - 10, w1.end.y - 2), Vector2(w1.end.x - 16, w1.position.y + 14), Vector2(w1.position.x + 16, w1.position.y + 16)]), WOOD)
	var w2 := window(Rect2(760, -186, 64, 52))
	if not valve_shut:
		draw_rect(Rect2(w2.position.x, w2.end.y - 26, w2.size.x, 26), Color(0.18, 0.34, 0.5, 0.85))
	if world.hinting(place) and propped and not valve_shut:
		draw_arc(Vector2(VALVE_X, -60), 24.0, 0.0, TAU, 16, Color(DAWN, 0.7), 2.0, true)
