extends ShadowPlace
## 2. The bridge of shadow. Bars stop him and not his shadow, so steps walked against them still carry it on,
## over the shadows of pillars that lie across the gap. In the second gap the lamp hangs on a rail: further
## back, the pillars' shadows grow; but beyond the end of its light there is no shadow to walk on them.

const A_GAP := Vector2(460, 820)
const B_GAP := Vector2(1700, 2260)
const PILLAR2 := 300.0                     # the pillar that stands in the second gap, from its edge
const STOPS := [650.0, 400.0, 150.0]       # how far back the lamp hangs, by its rail
const GROW := 0.5
const REACH := 1060.0
var stop := 2
var lamp: ShadowLamp
var _x := 0.0                              # where the lamp is drawn on its way
var stones: Array[ShadowPlate] = []
var bars: Array[Barrier] = []
var bridges: Array[Barrier] = []
var ends: Array[Barrier] = []
var _lying: Array = []                     # for each stop, the two shadows

func _build() -> void:
	guide("bars", 210.0)
	put(ShadowLamp.new(Vector2(110, 0), 3.0))
	put(Barrier.new(Rect2(A_GAP.x, 0, A_GAP.y - A_GAP.x, 12), Barrier.Look.SHADOW, LivingShadow.SHADES))
	for g: Vector2 in [A_GAP, B_GAP]:
		bars.append(put(Barrier.new(Rect2(g.x - 24, -200, 16, 200), Barrier.Look.BARS, LivingShadow.HIS)))
		bridges.append(put(Barrier.new(Rect2(g.x, 0, g.y - g.x, 16), Barrier.Look.BRIDGE, LivingShadow.BOTH)))
		bridges.back().open = true
		stones.append(put(ShadowPlate.new(Vector2(g.y + 50, 0))))
		ends.append(put(Barrier.new(Rect2(g.y + 80, -130, 12, 130), Barrier.Look.SHADOW_DOOR, LivingShadow.SHADES)))
	for s: float in STOPS:
		var pair: Array = []
		for p: float in [0.0, PILLAR2]:
			var long := minf(GROW * (s + p), B_GAP.y - B_GAP.x - p)
			var b := Barrier.new(Rect2(B_GAP.x + p, 0, long, 12), Barrier.Look.SHADOW, LivingShadow.SHADES)
			b.open = true
			pair.append(put(b))
		_lying.append(pair)
	lamp = put(ShadowLamp.new(Vector2.ZERO, 3.0, REACH))
	_x = B_GAP.x - STOPS[stop]
	lamp.position.x = _x
	guide("rail", 1000.0)
	var rope := Interactable.new()
	rope.prompt = "اسحب الفانوس"
	rope.reach = 30.0
	rope.position = Vector2(B_GAP.x - 80, 0)
	put(rope)
	rope.used.connect(func(_by): pull())

func pull() -> void:
	stop = (stop + 1) % STOPS.size()
	lamp.position.x = B_GAP.x - STOPS[stop]
	Sound.play(&"lift_stop", lamp.global_position, 0.05, -4.0)

func done_first() -> bool:
	return is_solved() or world.event("first_gap")

func _rules() -> void:
	var held := [done_first(), is_solved()]
	for k in 2:
		var on: bool = held[k] or stones[k].pressed()
		bars[k].open = on
		bridges[k].open = not on
	for s in STOPS.size():
		for b: Barrier in _lying[s]:
			b.open = s != stop
	if at().y > -300.0 and at().y < 10.0:
		if at().x > A_GAP.y + 110.0 and not done_first():
			world.set_event("first_gap")
			Sound.play(&"reveal", world.wanderer.global_position)
		if at().x > B_GAP.y + 110.0:
			solve()

func _paint() -> void:
	const IRON := Color(0.13, 0.11, 0.17)
	for k in 2:
		var g: Vector2 = [A_GAP, B_GAP][k]
		Strata.wall(self, Rect2(g.x - 48, -900, 64, 700), WALL, Strata.Kind.MIRROR)
		wire(Vector2(g.y + 50, 2), Vector2(g.y + 6, 2), stones[k].pressed())
		# the depth under the gap
		draw_polygon(PackedVector2Array([Vector2(g.x, 0), Vector2(g.y, 0), Vector2(g.y, 400), Vector2(g.x, 400)]), PackedColorArray([Color(0.03, 0.02, 0.06, 0.3), Color(0.03, 0.02, 0.06, 0.3), Color(0.01, 0.005, 0.03), Color(0.01, 0.005, 0.03)]))
	# the pillars whose shadows are the way
	for x: float in [A_GAP.x - 40, B_GAP.x - 40, B_GAP.x + PILLAR2 - 8]:
		var deep := 400.0 if x > B_GAP.x else 0.0
		Strata.wall(self, Rect2(x - 9, -96, 18, 96 + deep), Color(0.27, 0.23, 0.34), Strata.Kind.MIRROR)
		Painted.slab(self, Rect2(x - 14, -104, 28, 9), Color(0.33, 0.28, 0.42))
	# the lamp's rail and the rope that pulls it
	var l := B_GAP.x - STOPS[0] - 30.0
	draw_line(Vector2(l, -200), Vector2(B_GAP.x - 80, -200), IRON.lightened(0.12), 5.0)
	for s: float in STOPS:
		draw_circle(Vector2(B_GAP.x - s, -200), 7.0, LivingShadow.SHADE if STOPS[stop] == s else IRON.lightened(0.2))
	draw_line(Vector2(lamp.position.x, -200), Vector2(lamp.position.x, -182), IRON.lightened(0.12), 3.0)
	draw_line(Vector2(B_GAP.x - 80, -200), Vector2(B_GAP.x - 80, -60 + sin(_t) * 2.0), Color(0.5, 0.42, 0.34), 2.5)
	draw_arc(Vector2(B_GAP.x - 80, -52 + sin(_t) * 2.0), 8.0, 0, TAU, 14, Color(0.6, 0.5, 0.4), 3.0)
	# where the lamp's light ends: past this a shadow cannot be
	var far := lamp.position.x + REACH
	if world.lamp == lamp:
		draw_polygon(PackedVector2Array([Vector2(far, -260), Vector2(far + 60, -260), Vector2(far + 60, 0), Vector2(far, 0)]), PackedColorArray([Color(0.01, 0.0, 0.03, 0.0), Color(0.01, 0.0, 0.03, 0.75), Color(0.01, 0.0, 0.03, 0.75), Color(0.01, 0.0, 0.03, 0.0)]))
		draw_line(Vector2(far, -260), Vector2(far, 0), Color(LivingShadow.LAMP, 0.35), 2.0)
