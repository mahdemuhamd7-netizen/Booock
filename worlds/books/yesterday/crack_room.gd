class_name CrackRoom
extends Node2D
## The room of cracks. Its floor is laid in tiles over the dark, and every crack it will have is already
## drawn on it: the trace comes before the breaking, so a tile with a pale crack gives way the moment he
## stands on it. But some cracks are not this floor's at all. They are memories leaked in from elsewhere,
## tinted with sand, with grains still running out of them, and those tiles hold. Cross on the whole tiles
## and the sand-cracked ones. Fall, and the room goes back to yesterday, every tile whole again, and he is
## standing at its door. Every time it goes back, the whole pattern has slid one tile along, so the crossing
## that worked is no longer the one; the new pattern is always drawn, and every pattern can be crossed.
## At the far end the floor's own crack waits: it gives way to the passage below.

signal solved

const KEY := "cracks"
const PLACE := 5
const START := 200.0          # where the tiles begin; the room's door floor is solid before that
const TILE := 64.0
## per tile: "" whole, "t" a trace crack (it will break), "s" a crack of leaked sand (it holds)
const TILES := ["", "t", "s", "t", "s", "s", "t", "", "t", "s"]
const FLOOR := Rect2(840, 0, 120, 140)
const BACK_AT := 40.0
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const SAND := Color(0.92, 0.72, 0.4)

var fallen: Array[bool] = []
var turns := 0                # how many times the room has gone back; the pattern is shifted by this
var _shapes: Array[CollisionShape2D] = []
var _floor: CollisionShape2D
var _give := -1.0             # time standing on the floor's own crack
var _t := 0.0
@onready var world: Yesterday = get_parent()

func _ready() -> void:
	turns = int(ProgressManager.book(WorldManager.current_id()).events.get("crack_turns", 0))
	var body := StaticBody2D.new()
	add_child(body)
	for i in TILES.size():
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(TILE - 2.0, 14)
		c.shape = s
		c.position = tile_rect(i).get_center()
		body.add_child(c)
		_shapes.append(c)
		fallen.append(false)
	_floor = CollisionShape2D.new()
	var f := RectangleShape2D.new()
	f.size = FLOOR.size
	_floor.shape = f
	_floor.position = FLOOR.get_center()
	body.add_child(_floor)
	if is_solved():
		_floor.disabled = true

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

## the kind of tile i is now: "", "t" or "s"
func kind(i: int) -> String:
	return TILES[(i + turns) % TILES.size()]

func tile_rect(i: int) -> Rect2:
	return Rect2(START + i * TILE + 1.0, 0, TILE - 2.0, 14)

## the tile he is standing on, or -1
func under(w: Wanderer) -> int:
	if not w.is_on_floor():
		return -1
	var l := w.global_position - global_position
	if absf(l.y) > 4.0:
		return -1
	var i := int(floor((l.x - START) / TILE))
	return i if i >= 0 and i < TILES.size() else -1

func _physics_process(delta: float) -> void:
	_t += delta
	var w := world.wanderer
	var l := w.global_position - global_position
	if not is_solved():
		var i := under(w)
		if i >= 0 and kind(i) == "t" and not fallen[i]:
			_fall(i)
		# down into the dark: the room goes back to how it stood yesterday, and he to its door
		if l.x > START and l.x < FLOOR.position.x and l.y > 60.0:
			_mend()
			w.global_position = global_position + Vector2(BACK_AT, 0)
			w.velocity = Vector2.ZERO
		# the floor's own crack: stand on it and it gives way
		if l.x > FLOOR.position.x and l.x < FLOOR.end.x and absf(l.y) < 4.0 and w.is_on_floor():
			_give = maxf(_give, 0.0) + delta
			if _give > 0.5:
				_open()
		else:
			_give = -1.0
	if OnScreen.near(self, 900.0, Vector2(500, 0)):
		queue_redraw()

func _fall(i: int) -> void:
	fallen[i] = true
	_shapes[i].set_deferred("disabled", true)
	Sound.play(&"seal_crack", global_position + tile_rect(i).get_center(), 0.08, -2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shards(Rect2(global_position + tile_rect(i).position, Vector2(TILE, 14)), 10, Color(0.3, 0.22, 0.16), Vector2(0, 80))

func _mend() -> void:
	turns += 1
	ProgressManager.set_event(WorldManager.current_id(), "crack_turns", turns)
	Sound.play(&"reveal", global_position + Vector2(START + 300, -60), 0.05, -4.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	for i in TILES.size():
		if fallen[i]:
			fallen[i] = false
			_shapes[i].set_deferred("disabled", false)
			if fx:
				fx.motes(global_position + tile_rect(i).get_center(), 8, DUSK, 20.0)

func _open() -> void:
	ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
	_floor.set_deferred("disabled", true)
	Sound.play(&"floor_break", global_position + FLOOR.get_center(), 0.02, 2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shake(6.0)
		fx.shards(Rect2(global_position + FLOOR.position, Vector2(FLOOR.size.x, 20)), 22, Color(0.3, 0.22, 0.16), Vector2(0, 60))
	solved.emit()

func _draw() -> void:
	# the room: a plaster wall gone dim, and the dark under the tiles
	Textures.rect(self, Rect2(0, -340, 1000, 340), Color(0.17, 0.13, 0.11), 0.3)
	draw_rect(Rect2(0, -340, 1000, 12), Color(0.12, 0.09, 0.08))
	draw_rect(Rect2(START, 14, FLOOR.position.x - START, 286), Color(0.04, 0.035, 0.035))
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
		if fallen[i]:
			continue
		var r := tile_rect(i)
		Textures.rect(self, r, Color(0.42, 0.32, 0.25), 0.35)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color(0.6, 0.48, 0.36))
		draw_rect(Rect2(r.position + Vector2(0, 12), Vector2(r.size.x, 2)), Color(0.14, 0.1, 0.08))
		var c := r.get_center() + Vector2(0, -2)
		match kind(i):
			"t":
				_crack(c, Color(TRACE, 0.75 + 0.15 * sin(_t * 2.5 + i)), i)
			"s":
				_crack(c, Color(SAND, 0.8), i)
				# grains still running out of it
				for g in 3:
					var y := fmod(_t * 30.0 + g * 9.0 + i * 5.0, 26.0)
					draw_circle(c + Vector2(-4 + g * 4, 8 + y), 1.2, Color(SAND, 0.7 * (1.0 - y / 26.0)))
				if hint:
					SoftGlow.paint(self, c, 34.0, Color(SAND, 0.18 + 0.06 * sin(_t * 3.0)))
	# the floor's own crack, waiting for it to break
	if not is_solved():
		var f := FLOOR
		Textures.rect(self, Rect2(f.position, Vector2(f.size.x, 24)), Color(0.2, 0.15, 0.12), 0.4)
		var pts := PackedVector2Array([Vector2(f.position.x + 6, 2), Vector2(f.position.x + 30, 6), Vector2(f.position.x + 52, 3), Vector2(f.position.x + 70, 8), Vector2(f.position.x + 96, 4), Vector2(f.end.x - 6, 2)])
		var a := 0.45 + 0.1 * sin(_t * 2.0) + maxf(_give, 0.0)
		draw_polyline(pts, Color(TRACE, minf(a, 1.0)), 1.5 + maxf(_give, 0.0) * 3.0)
		for k in 4:
			var o := Vector2(f.position.x + 20 + k * 26, 4)
			draw_line(o, o + Vector2(6, 10), Color(TRACE, 0.3), 1.0)

## a crack across a tile, drawn a little differently on each so no two read the same
func _crack(c: Vector2, col: Color, seed_i: int) -> void:
	var s := 1.0 if seed_i % 2 == 0 else -1.0
	draw_polyline(PackedVector2Array([c + Vector2(-24, -3 * s), c + Vector2(-10, 1), c + Vector2(-2, -2 * s), c + Vector2(9, 3), c + Vector2(24, -1 * s)]), col, 1.5)
	draw_line(c + Vector2(-2, -2 * s), c + Vector2(2, 5), col, 1.0)
