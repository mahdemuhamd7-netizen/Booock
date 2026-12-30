extends ShadowPlace
## 8. A shadow without an owner. It walks the walk it remembers, with room beside it for someone who is not
## there. In the first street he walks beside it himself. In the second it walks below, where only his shadow
## can go, and his shadow comes seconds late: he has to know the walk by heart, and begin it before it does.

const LOW := 200.0
const GATE1 := 1000.0
const GATE2 := 2480.0
const WALK1 := [[1.5, 1], [0.9, 0], [0.7, -1], [0.7, 0], [1.6, 1]]
const WALK2 := [[1.0, 1], [0.8, 0], [0.8, -1], [0.6, 0], [1.5, 1], [1.1, 0], [0.5, -1], [0.5, 0], [1.2, 1]]
var first: LonelyShade
var second: LonelyShade
var gates: Array[Barrier] = []

func _build() -> void:
	guide("alone", 50.0)
	first = put(LonelyShade.new(Vector2(240, 0), WALK1))
	put(ShadowLamp.new(Vector2(1120, 0), 3.0, 1500.0))
	put(Barrier.new(Rect2(1200, 0, 280, 14), Barrier.Look.BARS, LivingShadow.HIS))
	second = put(LonelyShade.new(Vector2(1640, LOW), WALK2))
	for x: float in [GATE1, GATE2]:
		var g := Barrier.new(Rect2(x, -170, 24, 170))
		g.one_way = true
		gates.append(put(g))
	first.settled = is_solved() or world.event("walked")
	second.settled = is_solved()

func _rules() -> void:
	if first.settled and not world.event("walked"):
		world.set_event("walked")
	if second.settled:
		solve()
	gates[0].open = first.settled
	gates[1].open = second.settled

func _paint() -> void:
	const DEEP := Color(0.075, 0.06, 0.12)
	Strata.wall(self, Rect2(1200, 40, GATE2 + 40 - 1200, LOW - 40), DEEP, Strata.Kind.MIRROR)
	Strata.wall(self, Rect2(1200, 0, 280, 40), DEEP, Strata.Kind.MIRROR)
	for x: float in [GATE1, GATE2]:
		Strata.wall(self, Rect2(x - 20, -900, 64, 730), WALL, Strata.Kind.MIRROR)
	# worn into the stone by one walk: where it turns
	for w: LonelyShade in [first, second]:
		var x := w._from
		for l: Array in w.legs:
			if l[1] == 0:
				draw_arc(Vector2(x, w.position.y + 7), 9.0, 0, PI, 10, Color(LivingShadow.SHADE, 0.55), 2.5)
			x += l[1] * l[0] * LonelyShade.RUN
