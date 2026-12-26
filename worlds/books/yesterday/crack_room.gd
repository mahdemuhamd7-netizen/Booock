class_name CrackRoom
extends Node2D
## The room of cracks. Five things stand whole on their stands, yet the cracks they will have are already
## on them, and on the wall above, the dust has kept their shapes in the order they will fall: the traces
## came before the breaking. One shape on the wall belongs to no thing in this room; it is a memory from
## elsewhere, with sand still in it. Break the five in the wall's order and the floor, whose crack is
## already drawn too, gives way to the passage below. Break one out of turn and all of them go back to
## yesterday, whole.

signal solved

const KEY := "cracks"
const PLACE := 5
const STANDS := [200.0, 320.0, 440.0, 560.0, 680.0]
const ON_STANDS := ["jar_big", "vase", "lamp", "plate", "jar_small"]
const WALL := ["plate", "jar_small", "hourglass", "vase", "jar_big", "lamp"]
const ORDER := ["plate", "jar_small", "vase", "jar_big", "lamp"]
const TOP := -50.0
const FLOOR := Rect2(840, 0, 120, 140)
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK

var broken := [false, false, false, false, false]
var next := 0
var _mend := -1.0
var _strike := StrikeSpot.new()
var _floor: CollisionShape2D
var _t := 0.0
@onready var world: Yesterday = get_parent()

func _ready() -> void:
	var body := StaticBody2D.new()
	add_child(body)
	_floor = CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = FLOOR.size
	_floor.shape = s
	_floor.position = FLOOR.get_center()
	body.add_child(_floor)
	if is_solved():
		broken = [true, true, true, true, true]
		next = ORDER.size()
		_floor.disabled = true

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func at(i: int) -> Vector2:
	return Vector2(STANDS[i], TOP - 20.0)

func _physics_process(delta: float) -> void:
	_t += delta
	if not is_solved() and _mend < 0.0:
		var pts := []
		for i in STANDS.size():
			pts.append(global_position + at(i))
		var k := _strike.struck(world.wanderer, pts, 24.0)
		if k >= 0 and not broken[k]:
			_break(k)
	if _mend >= 0.0:
		_mend -= delta
		if _mend < 0.0:
			# out of turn: the room goes back to how it stood yesterday
			broken = [false, false, false, false, false]
			next = 0
			Sound.play(&"reveal", global_position + Vector2(440, -80), 0.05, -4.0)
			var fx := get_tree().get_first_node_in_group("fx") as Fx
			if fx:
				for i in STANDS.size():
					fx.motes(global_position + at(i), 8, DUSK, 20.0)
	if OnScreen.near(self, 900.0, Vector2(500, -150)):
		queue_redraw()

func _break(i: int) -> void:
	broken[i] = true
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shards(Rect2(global_position + at(i) - Vector2(14, 20), Vector2(28, 40)), 12, _colour(ON_STANDS[i]))
	Sound.play(&"seal_crack", global_position + at(i), 0.08, -2.0)
	if ON_STANDS[i] != ORDER[next]:
		_mend = 0.9
		Sound.play(&"skid", global_position + at(i), 0.05, -10.0)
		return
	next += 1
	if next == ORDER.size():
		ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
		_floor.set_deferred("disabled", true)
		Sound.play(&"floor_break", global_position + FLOOR.get_center(), 0.02, 2.0)
		if fx:
			fx.shake(6.0)
			fx.shards(Rect2(global_position + FLOOR.position, Vector2(FLOOR.size.x, 20)), 22, Color(0.3, 0.22, 0.16), Vector2(0, 60))
		solved.emit()

func _colour(k: String) -> Color:
	match k:
		"vase": return Color(0.34, 0.44, 0.56)
		"plate": return Color(0.86, 0.84, 0.78)
		"jar_small", "jar_big": return Color(0.6, 0.38, 0.24)
		"lamp": return Color(0.75, 0.85, 0.8)
	return Color(0.92, 0.72, 0.4)

func _draw() -> void:
	# the room: a plaster wall, its dust holding the shapes of what will fall
	Textures.rect(self, Rect2(0, -340, 1000, 340), Color(0.17, 0.13, 0.11), 0.3)
	draw_rect(Rect2(0, -340, 1000, 12), Color(0.12, 0.09, 0.08))
	for j in WALL.size():
		var c := Vector2(150 + j * 110, -230)
		draw_rect(Rect2(c - Vector2(40, 60), Vector2(80, 90)), Color(0.14, 0.11, 0.09))
		var leak: bool = WALL[j] == "hourglass"
		var col := Color(0.92, 0.72, 0.4, 0.4) if leak else Color(TRACE, 0.3 + 0.05 * sin(_t * 2.0 + j))
		_thing(WALL[j], c + Vector2(0, 20), col, true, false)
		if leak:
			for g in 7:
				draw_circle(c + Vector2(-8 + g * 2.6, 26 + fmod(g * 1.7, 3.0)), 1.2, Color(0.92, 0.72, 0.4, 0.6))
	# the stands, and the five things on them, cracks already drawn
	for i in STANDS.size():
		var x: float = STANDS[i]
		draw_rect(Rect2(x - 16, TOP, 32, -TOP), Color(0.24, 0.18, 0.14))
		draw_rect(Rect2(x - 20, TOP - 4, 40, 6), Color(0.3, 0.23, 0.18))
		var k: String = ON_STANDS[i]
		_thing(k, Vector2(x, TOP - 2), _colour(k), false, broken[i])
		if world.hinting(PLACE) and not broken[i] and next < ORDER.size() and k == ORDER[next]:
			SoftGlow.paint(self, at(i), 44.0, Color(DUSK, 0.22 + 0.08 * sin(_t * 3.0)))
	# the floor's own crack, waiting for it to break
	if not is_solved():
		var f := FLOOR
		var pts := PackedVector2Array([Vector2(f.position.x + 6, 2), Vector2(f.position.x + 30, 6), Vector2(f.position.x + 52, 3), Vector2(f.position.x + 70, 8), Vector2(f.position.x + 96, 4), Vector2(f.end.x - 6, 2)])
		draw_polyline(pts, Color(TRACE, 0.4 + 0.1 * sin(_t * 2.0)), 1.5)
		for k in 4:
			var a := Vector2(f.position.x + 20 + k * 26, 4)
			draw_line(a, a + Vector2(6, 10), Color(TRACE, 0.3), 1.0)
		Textures.rect(self, Rect2(f.position, Vector2(f.size.x, 24)), Color(0.2, 0.15, 0.12), 0.4)
		draw_polyline(pts, Color(TRACE, 0.45), 1.5)

## a thing standing at p: drawn whole, as an outline in the dust, or as its broken pieces
func _thing(k: String, p: Vector2, col: Color, outline: bool, is_broken: bool) -> void:
	var poly: PackedVector2Array
	match k:
		"vase": poly = PackedVector2Array([Vector2(-8, 0), Vector2(8, 0), Vector2(15, -20), Vector2(6, -40), Vector2(9, -48), Vector2(-9, -48), Vector2(-6, -40), Vector2(-15, -20)])
		"plate": poly = PackedVector2Array([Vector2(-4, 0), Vector2(4, 0), Vector2(4, -6), Vector2(18, -20), Vector2(0, -36), Vector2(-18, -20), Vector2(-4, -6)])
		"jar_small": poly = PackedVector2Array([Vector2(-9, 0), Vector2(9, 0), Vector2(11, -16), Vector2(6, -22), Vector2(-6, -22), Vector2(-11, -16)])
		"jar_big": poly = PackedVector2Array([Vector2(-14, 0), Vector2(14, 0), Vector2(18, -26), Vector2(9, -36), Vector2(-9, -36), Vector2(-18, -26)])
		"lamp": poly = PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(6, -10), Vector2(14, -22), Vector2(8, -44), Vector2(-8, -44), Vector2(-14, -22), Vector2(-6, -10)])
		"hourglass": poly = PackedVector2Array([Vector2(-12, 0), Vector2(12, 0), Vector2(12, -4), Vector2(2, -22), Vector2(12, -40), Vector2(12, -44), Vector2(-12, -44), Vector2(-12, -40), Vector2(-2, -22), Vector2(-12, -4)])
	for j in poly.size():
		poly[j] += p
	if outline:
		var c := poly.duplicate()
		c.append(poly[0])
		draw_polyline(c, col, 1.5)
		return
	if is_broken:
		# its pieces, lying on the stand and the floor below it
		for j in 4:
			var o := p + Vector2(-14 + j * 9, -2 - (j % 2) * 3)
			draw_colored_polygon(PackedVector2Array([o, o + Vector2(7, -1), o + Vector2(4, -6)]), col.darkened(0.1 * j))
		for j in 3:
			var o := p + Vector2(-20 + j * 18, -TOP + 2)
			draw_colored_polygon(PackedVector2Array([o, o + Vector2(6, 0), o + Vector2(2, -5)]), col.darkened(0.2))
		return
	draw_colored_polygon(poly, col)
	var edge := poly.duplicate()
	edge.append(poly[0])
	draw_polyline(edge, col.darkened(0.35), 1.5)
	# the crack it will have, already on it
	var top := p + Vector2(0, -30)
	draw_polyline(PackedVector2Array([top + Vector2(-4, -6), top + Vector2(1, 0), top + Vector2(-2, 8), top + Vector2(3, 14)]), Color(TRACE, 0.55 + 0.15 * sin(_t * 2.5)), 1.2)
