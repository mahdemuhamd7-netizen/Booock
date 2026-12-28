extends ShadowPlace
## 4. The great shadow. By these lamps the shadow is a giant close to the light, and small far from it. A
## giant leaps to a high shelf and weighs enough for its stone; only a small one goes under a low arch. In the
## second street both are asked of one shadow, so the lamp has to be drawn along while it walks.

const HIGH := 150.0
const SHELVES := [Rect2(230, -HIGH, 160, 12), Rect2(1700, -HIGH, 200, 12)]
const GATES := [520.0, 2060.0]
const ARCH_X := 1300.0
const POST := 700.0
const STOPS := [700.0, 1760.0]
var stop := 0
var lamp: ShadowLamp
var stones: Array[ShadowPlate] = []
var gates: Array[Barrier] = []
var _x := 0.0

func _build() -> void:
	guide("great", 50.0)
	var first := ShadowLamp.new(Vector2(120, 0), 3.0)
	first.grows = true
	put(first)
	for k in 2:
		var r: Rect2 = SHELVES[k]
		var shelf := Barrier.new(r, Barrier.Look.SHADOW, LivingShadow.SHADES)
		shelf.through = true
		put(shelf)
		put(Barrier.new(Rect2(r.end.x, -HIGH - 230, 12, 242), Barrier.Look.SHADOW_DOOR, LivingShadow.SHADES))
		var s := ShadowPlate.new(Vector2(r.end.x - 35, -HIGH))
		s.heavy = true
		stones.append(put(s))
		var g := Barrier.new(Rect2(GATES[k], -170, 24, 170))
		g.one_way = true
		gates.append(put(g))
	put(Barrier.new(Rect2(ARCH_X - 20, -420, 40, 390), Barrier.Look.SHADOW_DOOR, LivingShadow.SHADES))
	lamp = ShadowLamp.new(Vector2(STOPS[0], 0), 4.0, 1500.0)
	lamp.grows = true
	lamp.hung = true
	put(lamp)
	put(LampCord.new(Vector2(POST, 0), lamp, false))
	var rope := Interactable.new()
	rope.prompt = "اسحب الفانوس"
	rope.reach = 30.0
	rope.position = Vector2(1970, 0)
	put(rope)
	rope.used.connect(func(_by): pull())
	_x = lamp.position.x

func pull() -> void:
	stop = 1 - stop
	lamp.position.x = STOPS[stop]
	Sound.play(&"lift_stop", world.wanderer.global_position, 0.05, -4.0)

func done_first() -> bool:
	return is_solved() or world.event("giant")

func _rules() -> void:
	gates[0].open = done_first() or stones[0].pressed()
	gates[1].open = is_solved() or stones[1].pressed()
	if at().y < -300.0 or at().y > 10.0:
		return
	if at().x > GATES[0] + 50.0 and at().x < GATES[1] and not done_first():
		world.set_event("giant")
		Sound.play(&"reveal", world.wanderer.global_position)
	if at().x > GATES[1] + 50.0 and at().x < 2200.0:
		solve()

func _paint() -> void:
	for g: float in GATES:
		Strata.wall(self, Rect2(g - 20, -900, 64, 730), WALL, Strata.Kind.MIRROR)
	for k in 2:
		var s: Vector2 = stones[k].position
		var col := Color(LivingShadow.SHADE, 0.85 if stones[k].pressed() else 0.22)
		draw_polyline(PackedVector2Array([s + Vector2(20, -2), Vector2(SHELVES[k].end.x + 24, s.y - 2), Vector2(SHELVES[k].end.x + 24, 14), Vector2(GATES[k] + 12, 14)]), col, 2.5)
	# the rail of the second lamp, and its rope
	const IRON := Color(0.2, 0.17, 0.26)
	draw_line(Vector2(STOPS[0] - 30, -262), Vector2(1970, -262), IRON, 5.0)
	draw_line(Vector2(1970, -262), Vector2(1970, -60 + sin(_t) * 2.0), Color(0.5, 0.42, 0.34), 2.5)
	draw_arc(Vector2(1970, -52 + sin(_t) * 2.0), 8.0, 0, TAU, 14, Color(0.6, 0.5, 0.4), 3.0)
	for x: float in STOPS:
		draw_circle(Vector2(x, -262), 7.0, LivingShadow.SHADE if STOPS[stop] == x else IRON.lightened(0.1))
