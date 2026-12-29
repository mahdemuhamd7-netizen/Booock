extends ShadowPlace
## 7. Shadows taller than the houses. A great light swings over the town, and the houses' shadows rise and sink
## with it though no house moves. They bear his shadow and not him. A leap he makes now is made there seconds
## later, so he must leap by where the light will be, not by where it is.

const PERIOD := 6.0
const W := 120.0
const SWING := 50.0
const FIRST := [350.0, 1400.0]            # where each row of shadows begins
const COUNT := [2, 4]
const LAMPS := [Vector2(110, 3), Vector2(1140, 4)]
var clock := 0.0
var stones: Array[ShadowPlate] = []
var gates: Array[Barrier] = []
var _rows: Array = []

static func shelf_h(row: int) -> float:
	return 80.0 + COUNT[row] * 90.0

static func gate_x(row: int) -> float:
	return FIRST[row] + COUNT[row] * W + 330.0

## how high the k-th shadow of a row stands at a time: each the other way from the one beside it
static func height(k: int, t: float) -> float:
	return 80.0 + k * 90.0 + SWING * sin(TAU * t / PERIOD) * (1.0 if k % 2 == 0 else -1.0)

func _build() -> void:
	guide("taller", 45.0)
	for row in 2:
		put(ShadowLamp.new(Vector2(LAMPS[row].x, 0), LAMPS[row].y, 1500.0))
		var line: Array = []
		for k in COUNT[row]:
			var b := AnimatableBody2D.new()
			b.sync_to_physics = false
			b.collision_layer = LivingShadow.SHADES
			b.collision_mask = 0
			var c := CollisionShape2D.new()
			var s := RectangleShape2D.new()
			s.size = Vector2(W, 500)
			c.shape = s
			c.position = Vector2(W * 0.5, 250)
			b.add_child(c)
			b.position = Vector2(FIRST[row] + k * W, -height(k, 0.0))
			line.append(put(b))
		_rows.append(line)
		var x: float = FIRST[row] + COUNT[row] * W
		var h := shelf_h(row)
		put(Barrier.new(Rect2(x, -h, 210, h), Barrier.Look.SHADOW, LivingShadow.SHADES))
		put(Barrier.new(Rect2(x + 210, -h - 170, 12, h + 170), Barrier.Look.SHADOW_DOOR, LivingShadow.SHADES))
		stones.append(put(ShadowPlate.new(Vector2(x + 170, -h))))
		var g := Barrier.new(Rect2(gate_x(row), -170, 24, 170))
		g.one_way = true
		gates.append(put(g))

func done_first() -> bool:
	return is_solved() or world.event("tall_first")

func _rules() -> void:
	clock += get_physics_process_delta_time()
	for row in 2:
		for k in COUNT[row]:
			_rows[row][k].position.y = -height(k, clock)
	gates[0].open = done_first() or stones[0].pressed()
	gates[1].open = is_solved() or stones[1].pressed()
	if at().x > gate_x(0) + 50.0 and at().x < gate_x(1) and not done_first():
		world.set_event("tall_first")
		Sound.play(&"reveal", world.wanderer.global_position)
	if at().x > gate_x(1) + 50.0 and at().x < gate_x(1) + 260.0:
		solve()

func _paint() -> void:
	var swing := sin(TAU * clock / PERIOD)
	for row in 2:
		var x0: float = FIRST[row]
		# the light on its long arm, over the row
		var hub := Vector2(x0 + COUNT[row] * W * 0.5, -720)
		var light := hub + Vector2(sin(swing * 0.62), cos(swing * 0.62)) * 250.0
		draw_line(hub, light, Color(0.2, 0.17, 0.28), 4.0)
		SoftGlow.paint(self, light, 170.0, Color(LivingShadow.LAMP, 0.3))
		draw_circle(light, 17.0, LivingShadow.LAMP, true, -1.0, true)
		draw_arc(light, 23.0, 0, TAU, 24, Color(0.2, 0.17, 0.28), 4.0, true)
		for k in COUNT[row]:
			var r := Rect2(x0 + k * W, -height(k, clock), W, height(k, clock))
			Painted.slab(self, r, Color(0.045, 0.025, 0.09, 0.93))
			Painted.slab(self, Rect2(r.position, Vector2(W, 3)), LivingShadow.SHADE)
			Painted.slab(self, Rect2(r.position, Vector2(1.5, r.size.y)), Color(LivingShadow.SHADE, 0.35))
			# the house it belongs to: it stands still, and lower
			var house: float = 34.0 + k * 12.0
			Painted.slab(self, Rect2(r.position.x + 24, -house, W - 48, house), Color(0.17, 0.13, 0.25))
			Painted.cut(self, PackedVector2Array([Vector2(r.position.x + 20, -house), Vector2(r.end.x - 20, -house), Vector2(r.get_center().x + 8, -house - 32)]), Color(0.21, 0.16, 0.3))
		var s: Vector2 = stones[row].position
		var end: float = x0 + COUNT[row] * W + 222.0
		draw_polyline(PackedVector2Array([s + Vector2(20, -2), Vector2(end + 8, s.y - 2), Vector2(end + 8, 14), Vector2(gate_x(row) + 12, 14)]), Color(LivingShadow.SHADE, 0.85 if stones[row].pressed() else 0.22), 2.5)
		Strata.wall(self, Rect2(gate_x(row) - 20, -900, 64, 730), WALL, Strata.Kind.MIRROR)
