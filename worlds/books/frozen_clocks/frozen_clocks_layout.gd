extends RefCounted
## The Frozen Clocks (الساعات المتوقفة), first book of the Time wing: every place and number in one file,
## shared by the world's collision, its painting and its tests.
## From the story (page 4): a small town where life stopped at one moment; the fountain's water does not
## finish falling, birds hang above the roofs, the townspeople repeat the same movements without knowing.
## The Wanderer has to notice the small differences between one repetition and the next, until he finds
## that the town is trying to recover the memory of an event that never finished. In the clock tower he
## finds a torn page. Everything else here is place and puzzle, not story.

const FLOOR := 600.0
const WIDTH := 5000.0
const TOP := -1100.0
const BOTTOM := 1000.0

## places, left to right; name -> [x0, x1]
const ZONES := {
	"gate": [0.0, 700.0],
	"square": [700.0, 2380.0],
	"clock_room": [2420.0, 3300.0],
	"bridge": [3300.0, 4000.0],
	"gears": [4000.0, 4380.0],
	"tower": [4380.0, 5000.0],
}
## the name shown when the Wanderer walks into each place
const TITLES := {
	"square": "ساحة المدينة",
	"clock_room": "غرفة الساعات",
	"bridge": "الجسر الميكانيكي",
	"gears": "بين التروس",
	"tower": "برج الساعة",
	"chamber": "قلب البرج",
}

## solid ground and walls
const SOLID := [
	Rect2(-80, -1400, 80, 2400),          # the town's edge on the left
	Rect2(5000, -1400, 80, 2400),         # and on the right
	Rect2(-80, 600, 3480, 400),           # the streets, as far as the canal
	Rect2(3400, 820, 600, 180),           # the canal: its water froze where it stood
	Rect2(4000, 600, 380, 20),            # the street over the hollow in the gears
	Rect2(4000, 820, 380, 180),           # the hollow's floor
	Rect2(4380, 600, 700, 400),           # the tower's ground
	Rect2(1180, 560, 240, 40),            # the fountain's rim
	Rect2(1460, 528, 70, 72),             # a crate by the baker's awning
	Rect2(700, 540, 50, 60),              # a barrel
	Rect2(2380, -1400, 40, 1800),         # the clock street's house front, over its door
	Rect2(2420, 260, 880, 40),            # the clock room's ceiling
	Rect2(3300, -1400, 40, 1700),         # the clock room's far wall, down to its open side
	Rect2(4380, -1400, 40, 1800),         # the tower's wall, over its door
	Rect2(4420, 300, 420, 24),            # tower, first floor
	Rect2(4560, 0, 280, 24),              # tower, second floor
	Rect2(4420, -320, 420, 24),           # tower, the bell floor
	Rect2(4640, -560, 360, 24),           # tower, the clock's chamber
	Rect2(4420, -1000, 580, 40),          # the tower's roof
]
## thin ledges you can jump up through and drop down from
const ONE_WAY := [
	Rect2(760, 470, 180, 12),             # roof of the first house
	Rect2(1560, 450, 140, 12),            # the baker's awning
	Rect2(1740, 372, 220, 12),            # the tall roof, under the hanging birds
	Rect2(2840, 525, 90, 12),             # a shelf in the clock room
	Rect2(2960, 450, 340, 12),            # the clock room's gallery
	Rect2(3410, 745, 65, 12),             # steps up out of the canal
	Rect2(3410, 672, 65, 12),
	Rect2(4700, 225, 100, 12),            # tower: from the first floor up
]

const FOUNTAIN := Vector2(1300, 560)
const ENTRY := Vector2(280, 598)
const EXIT := Vector2(190, 600)
const STREET_DOOR := Vector2(2400, 600)   # opens while the street clock's hand stands at the top
const STREET_SWITCH := Vector2(2290, 600)
const BRIDGE_SWITCH := Vector2(3360, 600)
const TOWER_SWITCH := Vector2(4480, 600)
## the bridge: three plates rise from the frozen canal in a wave while its machine runs
const BRIDGE_PLATES := [3485.0, 3657.0, 3829.0]
const PLATE_W := 160.0
const PLATE_DOWN := 190.0
const BRIDGE_PERIOD := 4.2
const BRIDGE_DONE_X := 4030.0
## the tower: two lifts in its shaft and two beams that slide out of its wall
const LIFT_1 := Rect2(4850, 600, 140, 16)    # waits level with the ground, rises to the first floor
const LIFT_1_RISE := 300.0
const LIFT_2 := Rect2(4850, 0, 140, 16)      # rises to the bell floor (top -320)
const LIFT_2_RISE := 320.0
const BEAMS := [Rect2(4520, 150, 90, 14), Rect2(4430, 75, 90, 14)]
const BEAM_PERIOD := 3.6
## the stair to the clock's chamber, out of the wall once the bells have rung in order
const STAIR := [Rect2(4440, -400, 90, 14), Rect2(4560, -480, 90, 14)]
## the three moments the town keeps trying to finish, and who repeats each
const MOMENTS := {
	"moment_1": {"time": [11, 52], "at": Vector2(1060, 600), "kind": 0},
	"moment_2": {"time": [11, 53], "at": Vector2(1650, 600), "kind": 1},
	"moment_3": {"time": [11, 54], "at": Vector2(2650, 600), "kind": 2},
}
## the bells on the bell floor, left to right, and the moment each answers to
const BELLS := [[4500.0, "moment_3"], [4620.0, "moment_1"], [4740.0, "moment_2"]]
const ORDER := ["moment_1", "moment_2", "moment_3"]   # earliest first
const TORN_PAGE := Vector2(4900, -560)
## the town's clocks all stand at the moment it stopped (as the Time wing's great clock does)
const STOPPED := [11, 55]
## secrets: hidden walls, the places behind them, and the pages kept there
const CUPBOARD := Rect2(3150, 300, 150, 150)       # behind the clock room's panelling
const HOLLOW := Rect2(4000, 620, 200, 200)         # the way into the gears from the frozen canal
const PAGES := {
	"page_roof": Vector2(1910, 345),
	"page_cupboard": Vector2(3250, 425),
	"page_gears": Vector2(4300, 795),
}
