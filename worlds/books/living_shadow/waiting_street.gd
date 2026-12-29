extends ShadowPlace
## 1. The town's gate. His shadow stands wherever he stood, late: first a stone that opens a far door, then
## two dark stretches in a row, each lit by a stone behind him. One of the two lamps leaves too little time.

const STONES := [640.0, 1420.0, 1800.0]
const DOOR_X := 1060.0
const DARKS := [Rect2(1900, -330, 280, 330), Rect2(2300, -330, 280, 330)]
var stones: Array[ShadowPlate] = []
var dark: Array[DarkPatch] = []
var door: Barrier

func _build() -> void:
	guide("shade", 330.0)
	put(ShadowLamp.new(Vector2(430, 0), 3.0))
	put(ShadowLamp.new(Vector2(1190, 0), 2.0))
	put(ShadowLamp.new(Vector2(1300, 0), 6.0))
	for x: float in STONES:
		stones.append(put(ShadowPlate.new(Vector2(x, 0))))
	door = put(Barrier.new(Rect2(DOOR_X, -170, 24, 170)))
	door.one_way = true
	for r: Rect2 in DARKS:
		dark.append(put(DarkPatch.new(r)))

func _rules() -> void:
	door.open = is_solved() or stones[0].pressed()
	for k in 2:
		dark[k].lit = is_solved() or stones[k + 1].pressed()
	if at().x > DARKS[1].end.x + 14.0 and at().x < 2800.0:
		solve()

func _paint() -> void:
	# the wall over the door, so no leap clears it
	Strata.wall(self, Rect2(DOOR_X - 20, -900, 64, 730), WALL, Strata.Kind.MIRROR)
	wire(Vector2(STONES[0], 2), Vector2(DOOR_X + 12, 2), stones[0].pressed())
	for k in 2:
		wire(Vector2(STONES[k + 1], 2 + k * 8), Vector2(DARKS[k].get_center().x, 2 + k * 8), dark[k].lit)
	# the one lit spot between the two
	SoftGlow.paint(self, Vector2(2240, -120), 150.0, Color(LivingShadow.LAMP, 0.3))
	Painted.slab(self, Rect2(2237, -128, 6, 128), Color(0.13, 0.11, 0.17))
	draw_circle(Vector2(2240, -130), 8.0, LivingShadow.LAMP)
