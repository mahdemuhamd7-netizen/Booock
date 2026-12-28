class_name TraceCorridor
extends Node2D
## The corridor of traces. One person walked here, and his walk is plain at the way in: the right foot
## drags, and a cane goes down on the left. Three walls cross the corridor, each with three ways and a
## trail to each, and only one trail at a wall is his. Each wall asks something new:
## 1. whose walk it is: one trail has the cane and the lame foot on the wrong sides, one is wet, a memory
##    leaked in from somewhere else;
## 2. what a load does to it: he left the cane here and lifted a box, so his steps sink deep and no cane
##    goes with them;
## 3. he set the box down and took the cane again; one trail with his own walk comes out of its door,
##    toes this way, and the true one goes into a wall where a doorway stood yesterday.
## A wrong way leads back to where the corridor begins. Past the last wall wait his own steps (OwnSteps).

signal leaked

const KEY := "traces"
const PLACE := 4
const WALLS := [540.0, 910.0, 1280.0]
const WALL_W := 30.0
const LEVELS := [0.0, -90.0, -180.0]       # the floor and the two ledges before each wall
const LEDGES := [0.0, 220.0, 170.0]        # how far each ledge reaches back from its wall
const START := 30.0
const LENGTH := 2030.0
const BAND := 34.0                         # the strip of dust along the foot of the wall that keeps the prints
const STRIDE := 38.0
## a walk: which foot drags, which hand holds the cane ("" for none), deep under a load, wet, toes this way
const HIS := {"drag": "R", "cane": "L"}
## for each wall, the trail at each level, and which level is his
const TRAILS := [
	[{"drag": "R", "cane": "L", "wet": true}, {"drag": "L", "cane": "R"}, HIS],
	[{"drag": "R", "cane": "", "deep": true}, HIS, {"drag": "", "cane": "", "deep": true}],
	[{"drag": "R", "cane": "L", "out": true}, HIS, {"drag": "R", "cane": "", "deep": true}]]
const TRUE_WAY := [2, 0, 1]
const DUST := Color(0.56, 0.45, 0.35)
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const WOOD := Color(0.36, 0.25, 0.17)

var gate: TraceThing                # the doorway that stood in the last wall yesterday
var _doors: Array = []              # [wall][level] -> Interactable
var _t := 0.0
@onready var world: Yesterday = get_parent()

func _ready() -> void:
	gate = get_node_or_null("../WallGate") as TraceThing
	for w in WALLS.size():
		var row := []
		for way in LEVELS.size():
			var it := Interactable.new()
			it.prompt = "ادخل"
			it.reach = 34.0
			it.reach_up = 40.0
			it.position = Vector2(WALLS[w] - 22.0, LEVELS[way])
			add_child(it)
			it.used.connect(_through.bind(w, way))
			row.append(it)
		_doors.append(row)

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func _say(lines: Array) -> void:
	world.say(lines)

func _through(_by: Node, w: int, way: int) -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	var wd := world.wanderer
	if fx:
		fx.motes(wd.global_position + Vector2(0, -40), 14, TRACE, 30.0)
	if way == TRUE_WAY[w]:
		wd.global_position = global_position + Vector2(WALLS[w] + WALL_W + 24.0, 0.0)
		Sound.play(&"gate", wd.global_position, 0.05, -8.0)
	else:
		wd.global_position = global_position + Vector2(START, 0.0)
		Sound.play(&"flutter", wd.global_position, 0.05, -4.0)
		if TRAILS[w][way].get("wet", false):
			leaked.emit()
	wd.velocity = Vector2.ZERO
	wd.reset_physics_interpolation()
	if fx:
		fx.flash(wd.global_position + Vector2(0, -40), 80.0, TRACE, 0.4)

## which wall he stands before; WALLS.size() once he is past them all
func section() -> int:
	var x := world.wanderer.global_position.x - global_position.x
	var w := 0
	while w < WALLS.size() and x > WALLS[w]:
		w += 1
	return w

## the thing to look at, not the answer: his walk by the way in, the cane left behind, the box set down
func hint_spot() -> Vector2:
	var w := section()
	if w >= WALLS.size():
		return ($"../OwnSteps" as OwnSteps).hint_spot()
	return global_position + Vector2([170.0, 625.0, 995.0][w], -30.0)

func _process(delta: float) -> void:
	_t += delta
	var last: Interactable = _doors[2][1]
	last.enabled = gate == null or gate.back
	if OnScreen.near(self, 1300.0, Vector2(LENGTH * 0.5, -150)):
		queue_redraw()

func _draw() -> void:
	# the corridor's own walls: dark panels, a rail, a lamp above each wall's ways
	Textures.rect(self, Rect2(0, -330, LENGTH, 330), Color(0.12, 0.09, 0.08), 0.35)
	draw_rect(Rect2(0, -120, LENGTH, 4), Color(0.22, 0.16, 0.12))
	for x in range(40, int(LENGTH) - 80, 120):
		draw_rect(Rect2(x, -110, 80, 78), Color(0.15, 0.11, 0.09), false, 1.5)
	# his walk, plain, by the way in
	_lamp(Vector2(170, -200))
	band(self, 30.0, 300.0, 0.0)
	trail(self, 46.0, 290.0, 0.0, HIS)
	for w in WALLS.size():
		var x: float = WALLS[w]
		_lamp(Vector2(x - 60, -290))
		for way in LEVELS.size():
			var y: float = LEVELS[way]
			var it: Interactable = _doors[w][way]
			if w != 2 or way != 1 or it.enabled:
				var tall := 72.0
				draw_rect(Rect2(x - 38, y - tall + 16, 34, tall - 16), Color(0.03, 0.025, 0.03))
				draw_circle(Vector2(x - 21, y - tall + 17), 17.0, Color(0.03, 0.025, 0.03))
				draw_arc(Vector2(x - 21, y - tall + 17), 18.0, PI, TAU, 12, Color(0.3, 0.22, 0.16), 3.0)
			if it.highlighted:
				SoftGlow.paint(self, Vector2(x - 21, y - 40), 46.0, Color(DUSK, 0.25))
			if world.hinting(PLACE) and w == section() and way == TRUE_WAY[w]:
				SoftGlow.paint(self, Vector2(x - 21, y - 40), 56.0, Color(DUSK, 0.2 + 0.08 * sin(_t * 3.0)))
			var from: float = x - LEDGES[way] if way > 0 else x - 220.0
			band(self, from, x - 42.0, y)
			trail(self, from + 20.0, x - 58.0, y, TRAILS[w][way])
			if way > 0:
				draw_rect(Rect2(from, y, LEDGES[way], 14), Color(0.22, 0.16, 0.12))
				draw_rect(Rect2(from, y, LEDGES[way], 2), Color(DUSK, 0.45))
	# before the second wall: the clean square where a box stood, and the cane left leaning on the wall
	band(self, 580.0, 680.0, 0.0)
	draw_rect(Rect2(590, -28, 46, 22), Color(0.2, 0.15, 0.12))
	draw_rect(Rect2(590, -28, 46, 22), DUST.lightened(0.3), false, 2.0)
	_cane(Vector2(656, -2), 0.22)
	# before the third: the box, set down
	band(self, 950.0, 1050.0, 0.0)
	var box := Rect2(974, -46, 46, 42)
	Textures.rect(self, box, WOOD, 0.4)
	draw_rect(box, WOOD.lightened(0.15), false, 2.0)
	draw_line(box.position, box.end, WOOD.darkened(0.3), 2.0)

func _lamp(p: Vector2) -> void:
	SoftGlow.paint(self, p, 130.0, Color(DUSK, 0.16))
	draw_circle(p, 6.0, Color(1.0, 0.8, 0.5, 0.8))

func _cane(foot: Vector2, lean: float) -> void:
	var top := foot + Vector2(sin(lean), -cos(lean)) * 62.0
	draw_line(foot, top, Color(0.5, 0.34, 0.2), 4.0)
	draw_arc(top + Vector2(-7, 0), 7.0, PI, TAU, 8, Color(0.5, 0.34, 0.2), 4.0)

## the strip of dust that keeps prints, from a to b at height y
static func band(on: CanvasItem, a: float, b: float, y: float) -> void:
	on.draw_rect(Rect2(a, y - BAND, b - a, BAND), Color(DUST, 0.82))
	on.draw_line(Vector2(a, y - BAND), Vector2(b, y - BAND), Color(DUST.lightened(0.2), 0.25), 1.0)

## a walk along the dust from a to b, in the order the steps fell
static func trail(on: CanvasItem, a: float, b: float, y: float, walk: Dictionary) -> void:
	var dir := -1.0 if walk.get("out", false) else 1.0
	var stride := STRIDE * (0.8 if walk.get("deep", false) else 1.0)
	for k in int((b - a) / stride) + 1:
		var x := a + k * stride if dir > 0.0 else b - k * stride
		step(on, Vector2(x, y), dir, "R" if k % 2 == 0 else "L", walk)

## one print: a heel, and a sole narrowing to the toes the way he went. Walking right, his left foot is
## the far one.
const SOLE := [Vector2(-3, -5), Vector2(6, -6), Vector2(13, -3), Vector2(15, 0), Vector2(13, 3), Vector2(6, 6), Vector2(-3, 5)]
static func step(on: CanvasItem, p: Vector2, dir: float, foot: String, walk: Dictionary, ink := Color(0.09, 0.06, 0.05)) -> void:
	var far := (foot == "L") == (dir > 0.0)
	var at := p + Vector2(0, -25.0 if far else -9.0)
	var deep: bool = walk.get("deep", false)
	var size := 1.2 if deep else 0.95
	var col := Color(0.16, 0.36, 0.62) if walk.get("wet", false) else ink
	if walk.get("drag", "") == foot:
		# the lame foot: a long smear behind the heel
		on.draw_line(at + Vector2(-8 * dir, 0), at + Vector2(-25 * dir, 0), Color(col, 0.6), 5.0)
	on.draw_set_transform(at, 0.0, Vector2(dir * size, 0.72 * size))
	if deep:
		on.draw_set_transform(at + Vector2(0, 2.5), 0.0, Vector2(dir * size * 1.2, 0.72 * size * 1.35))
		on.draw_colored_polygon(PackedVector2Array(SOLE), DUST.lightened(0.28))      # dust pushed up round it
		on.draw_circle(Vector2(-9, 0), 5.0, DUST.lightened(0.28))
		on.draw_set_transform(at, 0.0, Vector2(dir * size, 0.72 * size))
	on.draw_colored_polygon(PackedVector2Array(SOLE), col)
	on.draw_circle(Vector2(-9, 0), 4.5, col)
	on.draw_set_transform(Vector2.ZERO)
	if walk.get("wet", false):
		on.draw_circle(at + Vector2(4 * dir, -1), 2.0, Color(0.8, 0.92, 1.0, 0.9))
	# the cane goes down with the lame foot's step, on its own side
	var cane: String = walk.get("cane", "")
	if cane != "" and foot != cane:
		var cane_far := (cane == "L") == (dir > 0.0)
		on.draw_circle(p + Vector2(4 * dir, -25.0 if cane_far else -9.0), 3.6, col)
