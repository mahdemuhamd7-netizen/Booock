extends ShadowPlace
## 6. The stair of the self. One way walked must be right for both: his street has its own holes and walls,
## his shadow's below has others. Walls that stop one of them set the two apart, and at the end each must
## stand on his own stone. The layout is tests/stair_solver.py's: fourteen moves at the least.

const LOW := 200.0
const CELL := 60.0
const FROM := 510.0                          # where the first cell begins
const HIS_WALLS := [12, 15]                  # a wall stands after this cell
const SHADE_WALLS := [2]
const HIS_PITS := [4, 9]                     # a hole two cells wide begins here
const SHADE_PITS := [4, 13]
const HIS_STONE := 19
const SHADE_STONE := 17
const WALL_H := 38.0
var his: ShadowPlate
var below: ShadowPlate
var gate: Barrier

static func x_of(cell: float) -> float:
	return FROM + (cell + 0.5) * CELL

func _build() -> void:
	guide("stair", 50.0)
	put(ShadowLamp.new(Vector2(130, 0), 2.0, 2400.0))
	put(Barrier.new(Rect2(200, 0, 280, 14), Barrier.Look.BARS, LivingShadow.HIS))
	for c: int in HIS_WALLS:
		put(Barrier.new(Rect2(FROM + (c + 1) * CELL - 6, -WALL_H, 12, WALL_H), Barrier.Look.BARS, LivingShadow.HIS))
	for c: int in SHADE_WALLS:
		put(Barrier.new(Rect2(FROM + (c + 1) * CELL - 6, LOW - WALL_H, 12, WALL_H), Barrier.Look.SHADOW_DOOR, LivingShadow.SHADES))
	his = put(ShadowPlate.new(Vector2(x_of(HIS_STONE), 0)))
	below = put(ShadowPlate.new(Vector2(x_of(SHADE_STONE), LOW)))
	gate = put(Barrier.new(Rect2(FROM + 20 * CELL + 2, -170, 24, 170)))

func _rules() -> void:
	gate.open = is_solved()
	if his.under(world.wanderer) and world.shade.alive and below.under(world.shade):
		solve()
	# a fall through one of his holes ends the walk for both
	if at().y > 70.0 and at().x > 0.0 and at().x < FROM + 20 * CELL + 200.0:
		world.shade.fade()
		world.safe = global_position + Vector2(130, 0)
		world._back()

func _paint() -> void:
	Strata.wall(self, Rect2(200, 40, FROM + 20 * CELL - 200, LOW - 40), Color(0.075, 0.06, 0.12), Strata.Kind.MIRROR)
	Strata.wall(self, Rect2(200, 0, 280, 40), Color(0.075, 0.06, 0.12), Strata.Kind.MIRROR)
	for c: int in HIS_PITS:
		Painted.slab(self, Rect2(FROM + c * CELL, 0, CELL * 2, 40), Color(0.02, 0.01, 0.04))
	for c: int in SHADE_PITS:
		Painted.slab(self, Rect2(FROM + c * CELL, LOW, CELL * 2, 300), Color(0.015, 0.008, 0.03))
	Strata.wall(self, Rect2(FROM + 20 * CELL - 18, -900, 64, 730), WALL, Strata.Kind.MIRROR)
	for s: Array in [[his, Color(LivingShadow.LAMP)], [below, Color(LivingShadow.SHADE)]]:
		var p: ShadowPlate = s[0]
		SoftGlow.paint(self, p.position, 70.0, Color(s[1], 0.35 if p.pressed() else 0.14))
