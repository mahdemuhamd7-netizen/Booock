extends ShadowPlace
## 3. The two doors. Bars in the floor drop his shadow into the street below; from there each opens the
## other's doors, only while standing. The layout comes from tests/doors_solver.py: with the one-second lamp
## there is no way through, with the three-second one the shortest way turns back once to hold a door for the
## shadow, and lets that door shut behind it.

const LOW := 180.0                          # the street below
const CELL := 30.0
const FROM := 360.0                         # the middle of the first cell
const HIS_STONES := [4, 23]
const HIS_DOORS := [18, 34]
const SHADE_STONES := [21, 41]
const SHADE_DOORS := [18, 30]
const END := 46
var his: Array[ShadowPlate] = []            # he stands on these; they open the doors below
var below: Array[ShadowPlate] = []
var up_doors: Array[Barrier] = []
var low_doors: Array[Barrier] = []

static func x_of(cell: int) -> float:
	return FROM + cell * CELL

func _build() -> void:
	guide("doors", 60.0)
	put(ShadowLamp.new(Vector2(110, 0), 1.0, 2200.0))
	put(ShadowLamp.new(Vector2(170, 0), 3.0, 2200.0))
	put(Barrier.new(Rect2(200, 0, 280, 14), Barrier.Look.BARS, LivingShadow.HIS))
	for c: int in HIS_STONES:
		his.append(put(ShadowPlate.new(Vector2(x_of(c) + CELL * 0.5, 0))))
	for c: int in SHADE_STONES:
		below.append(put(ShadowPlate.new(Vector2(x_of(c) + CELL * 0.5, LOW))))
	for c: int in HIS_DOORS:
		var d: Barrier = put(Barrier.new(Rect2(x_of(c) - 10, -170, 20, 170), Barrier.Look.DOOR, LivingShadow.HIS))
		d.one_way = true
		up_doors.append(d)
	for c: int in SHADE_DOORS:
		low_doors.append(put(Barrier.new(Rect2(x_of(c) - 10, LOW - 140, 20, 140), Barrier.Look.SHADOW_DOOR, LivingShadow.SHADES)))

func _rules() -> void:
	for k in 2:
		up_doors[k].open = is_solved() or below[k].pressed()
		low_doors[k].open = his[k].pressed()
	if at().x > x_of(END):
		solve()

func _paint() -> void:
	# the street below, seen through the cut
	Strata.wall(self, Rect2(200, 40, x_of(END) + 60 - 200, LOW - 40), Color(0.075, 0.06, 0.12), Strata.Kind.MIRROR)
	Strata.wall(self, Rect2(200, 0, 280, 40), Color(0.075, 0.06, 0.12), Strata.Kind.MIRROR)
	for k in 2:
		Strata.wall(self, Rect2(x_of(HIS_DOORS[k]) - 22, -900, 44, 730), WALL, Strata.Kind.MIRROR)
		draw_line(his[k].position + Vector2(0, 4), Vector2(low_doors[k].box.get_center().x, 40), Color(LivingShadow.SHADE, 0.9 if his[k].pressed() else 0.25), 2.5)
		draw_line(below[k].position + Vector2(0, -6), Vector2(up_doors[k].box.get_center().x, 6), Color(LivingShadow.LAMP, 0.9 if below[k].pressed() else 0.2), 2.5)
