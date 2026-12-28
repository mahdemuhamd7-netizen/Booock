class_name CrackRoom
extends Node2D
## The room of cracks. Its floor is laid in tiles over the dark, and every crack it will have is already
## drawn on it: a tile with a pale crack bears him once and falls behind him. A crack tinted with sand is not
## this floor's at all but a memory leaked in from elsewhere, and that tile holds. Two tiles fell before he came.
## The key hangs at the far end, and its lock is by the door he came in at: the floor he breaks on the way out
## is the floor he needs on the way back. A touch sends one fallen tile back to yesterday, and only one: send
## another and the first falls again. A low beam keeps his jumps to a single tile.
## Of the ninety ways to come to the key, four leave a way back (tests/crack_solver.py). Fall, and the room
## goes back to how it stood. The key turned, every tile stands for good, and at the far end the floor's own
## crack gives way to the passage below.

signal solved

const KEY := "cracks"
const PLACE := 5
const START := 200.0          # where the tiles begin; the room's door floor is solid before that
const TILE := 64.0
## per tile: "" whole, "t" a trace crack (it bears him once), "s" a crack of leaked sand (it holds),
## "m" fallen before he came. Changing this needs the solver again.
const TILES := ["t", "s", "t", "t", "m", "t", "m", "t", "t", ""]
## for the last step of help: the tiles to set foot on, and to send back, on the way out and the way back
const OUT := [1, 2, 4, 5, 6, 8]
const BACK := [9, 7, 5, 3, 1]
const FLOOR := Rect2(840, 0, 120, 140)
const BEAM := Rect2(190, -154, 660, 30)
const BACK_AT := 40.0
const LOCK_X := 140.0
const KEY_AT := Vector2(900, -56)
const FACE := 36.0             # how deep a tile's face is drawn, so its crack can be read
const AIM := 80.0             # how far ahead of him the touch falls: from a tile's edge it reaches the second
const AIM_MAX := 140.0
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const SAND := Color(0.92, 0.72, 0.4)
const BRASS := Color(0.86, 0.66, 0.32)

var fallen: Array[bool] = []
var held := -1                # the one tile standing as it did yesterday
var has_key := false
var _on := -1                 # the tile bearing him
var _shapes: Array[CollisionShape2D] = []
var _floor: CollisionShape2D
var _give := -1.0             # time standing on the floor's own crack
var _gone := false            # the floor's own crack has given way
var _send := Interactable.new()
var _lock := Interactable.new()
var _aimed := -1
var _t := 0.0
@onready var world: Yesterday = get_parent()

func _ready() -> void:
	var body := StaticBody2D.new()
	add_child(body)
	for i in TILES.size():
		_shapes.append(_box(body, tile_rect(i)))
		fallen.append(false)
	_floor = _box(body, FLOOR)
	_box(body, BEAM)
	_send.prompt = "رجّعها لأمس"
	_send.reach = AIM_MAX + 20.0
	_send.enabled = false
	add_child(_send)
	_send.used.connect(func(_by): send_back(_aimed))
	_lock.prompt = "افتح القفل"
	_lock.reach = 36.0
	_lock.position = Vector2(LOCK_X, 0)
	add_child(_lock)
	_lock.used.connect(func(_by): _turn())
	_lay()
	if is_solved():
		_gone = true
		_floor.disabled = true

func _box(body: StaticBody2D, r: Rect2) -> CollisionShape2D:
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	body.add_child(c)
	return c

func _say(lines: Array) -> void:
	world.say(lines)

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func tile_rect(i: int) -> Rect2:
	return Rect2(START + i * TILE + 1.0, 0, TILE - 2.0, 14)

## the tile bearing him, or -1: the one under his middle, or the one his heel is still on
func under(w: Wanderer) -> int:
	var l := w.global_position - global_position
	if not w.is_on_floor() or absf(l.y) > 4.0 or l.x < START or l.x > FLOOR.position.x:
		return -1
	for off in [0.0, -10.0, 10.0]:
		var i := int(floor((l.x + off - START) / TILE))
		if i >= 0 and i < TILES.size() and not fallen[i]:
			return i
	return -1

## the room as he finds it: every tile standing but the two already gone; once the key is turned, all of them
func _lay() -> void:
	held = -1
	_on = -1
	has_key = false
	for i in TILES.size():
		fallen[i] = TILES[i] == "m" and not is_solved()
		_shapes[i].set_deferred("disabled", fallen[i])

func _physics_process(delta: float) -> void:
	_t += delta
	var w := world.wanderer
	var l := w.global_position - global_position
	var inside := l.x > 0.0 and l.x < FLOOR.end.x and l.y > -110.0
	if not is_solved() and inside:
		var i := under(w)
		# a cracked tile falls as he leaves it, unless it stands as it did yesterday
		if _on >= 0 and i != _on and (i >= 0 or absf(l.x - tile_rect(_on).get_center().x) > TILE * 0.5 + 10.0):
			if TILES[_on] == "t" and _on != held and not fallen[_on]:
				_fall(_on)
			_on = -1
		if i >= 0:
			_on = i
		if not has_key and l.distance_to(KEY_AT + Vector2(0, 30)) < 44.0:
			has_key = true
			Sound.play(&"pickup", w.global_position)
			var fx := get_tree().get_first_node_in_group("fx") as Fx
			if fx:
				fx.ring(global_position + KEY_AT, 60.0)
		# down into the dark: the room goes back to how it stood, and he to its door
		if l.x > START - 20.0 and l.x < FLOOR.position.x + 20.0 and l.y > 60.0:
			_mend()
			w.global_position = global_position + Vector2(BACK_AT, 0)
			w.velocity = Vector2.ZERO
			w.reset_physics_interpolation()
	_aimed = _aim(l, w.facing) if inside and not is_solved() and w.is_on_floor() else -1
	_send.enabled = _aimed >= 0
	if _aimed >= 0:
		# kept at his feet, so the nearest thing to use is always the tile he looks to
		_send.global_position = w.global_position + Vector2(w.facing * 12.0, 0)
	_lock.enabled = has_key and not is_solved()
	# the floor's own crack gives way once the key is turned
	if is_solved() and not _gone:
		if l.x > FLOOR.position.x and l.x < FLOOR.end.x and absf(l.y) < 4.0 and w.is_on_floor():
			_give = maxf(_give, 0.0) + delta
			if _give > 0.5:
				_open()
		else:
			_give = -1.0
	if OnScreen.near(self, 900.0, Vector2(500, 0)):
		queue_redraw()

## the fallen tile he looks to, or -1
func _aim(l: Vector2, facing: float) -> int:
	var best := -1
	var best_d := INF
	for i in TILES.size():
		var ahead := (tile_rect(i).get_center().x - l.x) * facing
		if fallen[i] and ahead > 0.0 and ahead < AIM_MAX and absf(ahead - AIM) < best_d:
			best = i
			best_d = absf(ahead - AIM)
	return best

## this tile stands as it did yesterday, and the one that did falls again
func send_back(i: int) -> void:
	if i < 0 or not fallen[i]:
		return
	if held >= 0:
		_fall(held)
	held = i
	fallen[i] = false
	_shapes[i].set_deferred("disabled", false)
	var at := global_position + tile_rect(i).get_center()
	Sound.play(&"reveal", at, 0.06, -2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(at, 14, DUSK, 30.0)
		fx.ring(at, 50.0, DUSK)

func _turn() -> void:
	ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
	Sound.play(&"lever", global_position + Vector2(LOCK_X, -50))
	_mend()
	solved.emit()

func _fall(i: int) -> void:
	fallen[i] = true
	if held == i:
		held = -1
	_shapes[i].set_deferred("disabled", true)
	Sound.play(&"seal_crack", global_position + tile_rect(i).get_center(), 0.08, -2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shards(Rect2(global_position + tile_rect(i).position, Vector2(TILE, 14)), 10, Color(0.3, 0.22, 0.16), Vector2(0, 80))

func _mend() -> void:
	Sound.play(&"reveal", global_position + Vector2(START + 300, -60), 0.05, -4.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		for i in TILES.size():
			if fallen[i]:
				fx.motes(global_position + tile_rect(i).get_center(), 8, DUSK, 20.0)
	_lay()

func _open() -> void:
	_gone = true
	_floor.set_deferred("disabled", true)
	Sound.play(&"floor_break", global_position + FLOOR.get_center(), 0.02, 2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shake(6.0)
		fx.shards(Rect2(global_position + FLOOR.position, Vector2(FLOOR.size.x, 20)), 22, Color(0.3, 0.22, 0.16), Vector2(0, 60))

## the thing to look at: the key, then its lock
func hint_spot() -> Vector2:
	return global_position + (Vector2(LOCK_X, -50) if has_key else KEY_AT)

func _draw() -> void:
	# the room: a plaster wall gone dim, and the dark under the tiles
	Textures.rect(self, Rect2(0, -340, 1000, 340), Color(0.17, 0.13, 0.11), 0.3)
	draw_rect(Rect2(0, -340, 1000, 12), Color(0.12, 0.09, 0.08))
	draw_rect(Rect2(START, 0, FLOOR.end.x - START, 300), Color(0.04, 0.035, 0.035))
	SoftGlow.paint(self, Vector2(START + 300, 120), 260.0, Color(DUSK, 0.05))
	# the sunset comes in low through a gap high in the wall, lying across the tiles
	draw_colored_polygon(PackedVector2Array([Vector2(60, -300), Vector2(110, -300), Vector2(FLOOR.position.x, 0), Vector2(START + 120, 0)]), Color(1.0, 0.62, 0.36, 0.07))
	SoftGlow.paint(self, Vector2(START + 320, -10), 300.0, Color(1.0, 0.62, 0.36, 0.08))
	# the wall keeps the cracks too, running down towards the floor
	for k in 5:
		var x := START + 40 + k * 130.0
		draw_polyline(PackedVector2Array([Vector2(x, -300), Vector2(x + 8, -240), Vector2(x - 4, -180), Vector2(x + 6, -120)]), Color(TRACE, 0.18), 1.2)
		# plaster dust sifting down out of the crack
		for g in 3:
			var u := fposmod(_t * 0.35 + g / 3.0 + k * 0.21, 1.0)
			draw_circle(Vector2(x + 6 + sin(u * 7.0 + k) * 3.0, -120 + u * 118.0), 1.2, Color(0.75, 0.66, 0.56, 0.5 * (1.0 - u)))
	var hint := world.hinting(PLACE)
	for i in TILES.size():
		var r := Rect2(tile_rect(i).position, Vector2(TILE - 2.0, FACE))
		var c := r.get_center()
		if hint and i in (BACK if has_key else OUT):
			SoftGlow.paint(self, c, 40.0, Color(DUSK, 0.24 + 0.08 * sin(_t * 3.0)))
		if fallen[i]:
			# the dust remembers it
			draw_rect(r.grow(-1.0), Color(TRACE, 0.1))
			draw_rect(r.grow(-1.0), Color(TRACE, 0.9 if i == _aimed else 0.4), false, 2.5 if i == _aimed else 1.2)
			if i == _aimed:
				SoftGlow.paint(self, c, 44.0, Color(TRACE, 0.22 + 0.06 * sin(_t * 4.0)))
			continue
		Textures.rect(self, r, Color(0.42, 0.32, 0.25), 0.35)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color(0.6, 0.48, 0.36))
		draw_rect(Rect2(r.position + Vector2(0, FACE - 3), Vector2(r.size.x, 3)), Color(0.14, 0.1, 0.08))
		if i == held:
			SoftGlow.paint(self, c, 50.0, Color(DUSK, 0.3 + 0.06 * sin(_t * 3.0)))
			draw_rect(r, DUSK, false, 2.0)
		elif is_solved():
			continue
		elif TILES[i] == "t":
			_crack(c, Color(TRACE, 0.8 + 0.15 * sin(_t * 2.5 + i)), i)
		elif TILES[i] == "s":
			_crack(c, Color(SAND, 0.9), i)
			# grains still running out of it
			for g in 3:
				var y := fmod(_t * 30.0 + g * 9.0 + i * 5.0, 26.0)
				draw_circle(c + Vector2(-6 + g * 6, 18 + y), 2.0, Color(SAND, 0.8 * (1.0 - y / 26.0)))
	# the low beam, hung from the ceiling
	for x in [BEAM.position.x + 40.0, BEAM.get_center().x, BEAM.end.x - 40.0]:
		draw_line(Vector2(x, -328), Vector2(x, BEAM.position.y), Color(0.1, 0.08, 0.07), 5.0)
	Textures.rect(self, BEAM, Color(0.3, 0.2, 0.14), 0.4)
	draw_rect(Rect2(BEAM.position, Vector2(BEAM.size.x, 2)), Color(0.5, 0.36, 0.25))
	# the lock by the door, and the key on its hook or in his hand
	var plate := Rect2(LOCK_X - 17, -78, 34, 46)
	if _lock.highlighted:
		SoftGlow.paint(self, plate.get_center(), 60.0, Color(DUSK, 0.35))
	draw_rect(plate, BRASS.darkened(0.35))
	draw_rect(plate, BRASS, false, 2.0)
	draw_circle(plate.get_center() + Vector2(0, -6), 5.0, Color(0.05, 0.04, 0.04))
	draw_rect(Rect2(plate.get_center() + Vector2(-2, -4), Vector2(4, 14)), Color(0.05, 0.04, 0.04))
	if is_solved():
		_key(plate.get_center() + Vector2(0, -6))
	elif has_key:
		_key(world.wanderer.global_position - global_position + Vector2(-16.0 * world.wanderer.facing, -58 + sin(_t * 3.0) * 3.0))
	else:
		draw_line(KEY_AT + Vector2(0, -272), KEY_AT + Vector2(0, -12), Color(0.1, 0.08, 0.07), 2.0)
		SoftGlow.paint(self, KEY_AT, 60.0, Color(BRASS, 0.3 + 0.08 * sin(_t * 2.4)))
		_key(KEY_AT)
	# the floor's own crack, waiting for it to break
	if not _gone:
		var f := FLOOR
		Textures.rect(self, Rect2(f.position, Vector2(f.size.x, 24)), Color(0.2, 0.15, 0.12), 0.4)
		var pts := PackedVector2Array([Vector2(f.position.x + 6, 2), Vector2(f.position.x + 30, 6), Vector2(f.position.x + 52, 3), Vector2(f.position.x + 70, 8), Vector2(f.position.x + 96, 4), Vector2(f.end.x - 6, 2)])
		var a := 0.45 + 0.1 * sin(_t * 2.0) + maxf(_give, 0.0)
		draw_polyline(pts, Color(TRACE, minf(a, 1.0)), 1.5 + maxf(_give, 0.0) * 3.0)
		for k in 4:
			var o := Vector2(f.position.x + 20 + k * 26, 4)
			draw_line(o, o + Vector2(6, 10), Color(TRACE, 0.3), 1.0)

func _key(at: Vector2) -> void:
	draw_circle(at + Vector2(0, -8), 7.0, BRASS, false, 3.0)
	draw_line(at + Vector2(0, -1), at + Vector2(0, 18), BRASS, 3.5)
	draw_line(at + Vector2(0, 11), at + Vector2(7, 11), BRASS, 3.0)
	draw_line(at + Vector2(0, 17), at + Vector2(9, 17), BRASS, 3.0)

## a crack across a tile's face, a little different on each so no two read the same
func _crack(c: Vector2, col: Color, seed_i: int) -> void:
	var s := 1.0 if seed_i % 2 == 0 else -1.0
	draw_polyline(PackedVector2Array([c + Vector2(-28, -9 * s), c + Vector2(-13, 2 * s), c + Vector2(-3, -7 * s), c + Vector2(9, 8 * s), c + Vector2(28, -4 * s)]), col, 2.6)
	draw_line(c + Vector2(-3, -7 * s), c + Vector2(3, -16 * s), col, 1.8)
	draw_line(c + Vector2(9, 8 * s), c + Vector2(5, 16 * s), col, 1.8)
