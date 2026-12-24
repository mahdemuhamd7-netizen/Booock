class_name LibraryLayout
## The library's plan (Phase 2): every storey, wing, passage, door, book stand and person, in world
## pixels. One place for the numbers, so the graybox (Phase 3), the map screen and the docs agree.
## Side view: x runs left to right, y runs down; a storey's y is its floor line.
##
## Scale reference: the Wanderer's body is 18 x 44, he jumps 106 high; a stair step rises 60 to 70
## with 20 to 40 between steps; a wing door is 140 x 320.

const WIDTH := 8400.0
const TOP := -1150.0          # under the dome's crown
const BOTTOM := 1800.0        # under the deep archive's floor

## storeys: id -> [name, floor y]
const STOREYS := {
	"top": ["الشرفة العليا", -500.0],
	"upper": ["الطابق العلوي", 60.0],
	"ground": ["الطابق الأرضي", 620.0],
	"lower": ["الأرشيف", 1180.0],
	"deep": ["الأرشيف العميق", 1740.0],
}

## the Grand Archive: the round hall in the middle, from the top gallery down to the ground,
## with the archive hall under it
const HALL := Rect2(3000, -1150, 2400, 1770)
const ARCHIVE_HALL := Rect2(3000, 700, 2400, 480)
const HALL_CENTRE_X := 4200.0

## wings: id -> [storey, side, door x, far end x]; side -1 runs left, +1 right
## 1 upper left, 2 left, 3 lower left, 4 upper right, 5 right, 6 deep and far (approved Dec 24)
const WINGS := {
	1: ["upper", -1, 3000.0, 400.0],
	2: ["ground", -1, 3000.0, 400.0],
	3: ["lower", -1, 3000.0, 400.0],
	4: ["upper", 1, 5400.0, 8000.0],
	5: ["ground", 1, 5400.0, 8000.0],
	6: ["deep", 1, 5400.0, 8000.0],
}
## each wing's three book stands, as distance from its door and height above its floor,
## and how tall each book stands (by how much its world weighs in the story)
const STANDS := [[480.0, 0.0], [1480.0, -280.0], [2400.0, -24.0]]
const BOOK_HEIGHT := {
	&"wing1_book1": 70, &"wing1_book2": 60, &"wing1_book3": 80,
	&"wing2_book1": 64, &"wing2_book2": 74, &"wing2_book3": 86,
	&"wing3_book1": 66, &"wing3_book2": 80, &"wing3_book3": 60,
	&"wing4_book1": 84, &"wing4_book2": 90, &"wing4_book3": 76,
	&"wing5_book1": 72, &"wing5_book2": 58, &"wing5_book3": 92,
	&"wing6_book1": 80, &"wing6_book2": 70, &"wing6_book3": 110,
}

## ways between storeys
const STAIRS := {
	"hall_left": [Rect2(3300, -500, 600, 1120), "ground", "top"],    # ledges up the left of the hall
	"hall_right": [Rect2(4500, -500, 600, 1120), "ground", "top"],   # and the right
	"archive_stair": [Rect2(3040, 620, 260, 560), "ground", "lower"], # a winding stair down at the left
}
const BRIDGES := {
	"top_bridge": Rect2(3000, -500, 2400, 14),   # across the hall under the dome
	"upper_left": Rect2(3000, 60, 600, 14),       # galleries in front of wings 1 and 4
	"upper_right": Rect2(4800, 60, 600, 14),
}
## the old lift at the right of the hall: ground, archive, deep archive
const LIFT := {"x": 5300.0, "stops": ["ground", "lower", "deep"]}

## where people stand: id -> [storey, x]; one on every storey, so each climb or descent meets someone
const PEOPLE := {
	"index_keeper": ["ground", 4030.0],
	"memory_scribe": ["lower", 3500.0],      # among the archive's old books
	"page_merchant": ["upper", 5140.0],      # his stall on the right gallery, before the Matter wing
	"lantern_bearer": ["deep", 5150.0],      # in the dark at the foot of the lift, before the Deleted wing
	"last_knight": ["top", 4200.0],          # place kept on the top bridge; no role until it is given
}
## how far each of them wanders from that spot, left and right; no entry: never leaves it
const ROAM := {
	"memory_scribe": Vector2(-40, 150),     # from the card drawers to the first reading table
	"page_merchant": Vector2(-20, 105),     # beside his stall
	"lantern_bearer": Vector2(-110, 40),    # between his camp and the lift
}

## the centre of the hall
const ASTRAL_INDEX := Vector2(4200, 120)   # golden rings around a floating book, above the stone index
const STONE_INDEX_X := 4200.0
const START := Vector2(3500, 618)          # clear floor ahead, the index in view, no door or book in front

## hidden places: id -> [rect, what opens it]; "" needs only finding
const HIDDEN := {
	"top_reading_room": [Rect2(5400, -820, 500, 320), "dash"],   # past the top bridge, behind a wall of loose pages only a dash breaks
	"fallen_floor": [Rect2(5120, 620, 100, 560), "slash"],        # cracked floor: a downward slash opens a drop to the archive
	"behind_index": [Rect2(4580, 380, 180, 240), ""],             # past the test shelf, a bookcase that is only a face
}

## wings open one after another; the Deleted wing waits for Dreams (approved Dec 24)
const UNLOCK_AFTER := {1: 0, 2: 1, 3: 2, 4: 3, 5: 4, 6: 5}
## the dash is earned late in the Matter wing; which book gives it can be changed here
const DASH_FROM_BOOK := &"wing4_book2"

## camera: how far it shows in each place
const ZOOM := {"hall": 1.2, "index": 0.95, "wing": 1.35, "archive": 1.3}

static func storey_y(id: String) -> float:
	return STOREYS[id][1]
