class_name TraceCorridor
extends Node2D
## The corridor of traces. Three walls cross it, each with two ways through, and two trails of footprints
## lead off to the two ways. One trail was left here. The other is a memory that leaked in from somewhere
## else, and carries that place with it: wet steps where no water is, sand where there is none, frost in a
## warm house. Follow the trail that belongs here. The last true trail walks into the wall, where the dust
## still shows a doorway that stood there yesterday. A wrong way leads back to where the corridor begins.

signal leaked

const KEY := "traces"
const PLACE := 4
const WALLS := [280.0, 580.0, 880.0]
const LEDGE := -90.0
const START := 30.0
## for each wall: [lower trail, upper trail], and which of the two is true (0 lower, 1 upper)
const TRAILS := [["wet", "dust"], ["dust", "sand"], ["frost", "dust"]]
const TRUE_WAY := [1, 0, 1]
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK

var gate: TraceThing                # the doorway that stood in the last wall yesterday
var _doors: Array = []              # [wall, way] -> Interactable
var _t := 0.0
@onready var world: Yesterday = get_parent()

func _ready() -> void:
	gate = get_node_or_null("../WallGate") as TraceThing
	for w in WALLS.size():
		var row := []
		for way in 2:
			var it := Interactable.new()
			it.prompt = "ادخل"
			it.reach = 34.0
			it.position = Vector2(WALLS[w] - 22.0, LEDGE if way == 1 else 0.0)
			add_child(it)
			it.used.connect(_through.bind(w, way))
			row.append(it)
		_doors.append(row)

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func _through(_by: Node, w: int, way: int) -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	var wd := world.wanderer
	if fx:
		fx.motes(wd.global_position + Vector2(0, -40), 14, TRACE, 30.0)
	if way == TRUE_WAY[w]:
		wd.global_position = global_position + Vector2(WALLS[w] + 70.0, 0.0)
		Sound.play(&"gate", wd.global_position, 0.05, -8.0)
		if w == WALLS.size() - 1 and not is_solved():
			ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
			Sound.play(&"reveal", wd.global_position)
	else:
		# that trail was somewhere else's memory: it walks him back to where the corridor starts
		wd.global_position = global_position + Vector2(START, 0.0)
		Sound.play(&"flutter", wd.global_position, 0.05, -4.0)
		leaked.emit()
	wd.velocity = Vector2.ZERO
	wd.reset_physics_interpolation()
	if fx:
		fx.flash(wd.global_position + Vector2(0, -40), 80.0, TRACE, 0.4)

func _process(delta: float) -> void:
	_t += delta
	var last: Interactable = _doors[2][1]
	last.enabled = gate == null or gate.back
	if OnScreen.near(self, 900.0, Vector2(540, -150)):
		queue_redraw()

func _draw() -> void:
	# the corridor's own walls: dark panels, a rail, a lamp above each wall's ways
	Textures.rect(self, Rect2(0, -330, 1080, 330), Color(0.12, 0.09, 0.08), 0.35)
	draw_rect(Rect2(0, -120, 1080, 4), Color(0.22, 0.16, 0.12))
	for x in range(40, 1080, 120):
		draw_rect(Rect2(x, -110, 80, 100), Color(0.15, 0.11, 0.09), false, 1.5)
	var from := START
	for w in WALLS.size():
		var x: float = WALLS[w]
		SoftGlow.paint(self, Vector2(x - 60, -230), 110.0, Color(DUSK, 0.14))
		draw_circle(Vector2(x - 60, -230), 6.0, Color(1.0, 0.8, 0.5, 0.8))
		for way in 2:
			var y := LEDGE if way == 1 else 0.0
			var it: Interactable = _doors[w][way]
			var shut := w == 2 and way == 1 and not it.enabled
			if not shut:
				draw_rect(Rect2(x - 30, y - 100, 30, 100), Color(0.03, 0.025, 0.03))
				draw_arc(Vector2(x - 15, y - 86), 15.0, PI, TAU, 10, Color(0.3, 0.22, 0.16), 3.0)
			if it.highlighted:
				SoftGlow.paint(self, Vector2(x - 15, y - 50), 46.0, Color(DUSK, 0.25))
			if world.hinting(PLACE) and way == TRUE_WAY[w]:
				SoftGlow.paint(self, Vector2(x - 15, y - 50), 56.0, Color(DUSK, 0.18 + 0.08 * sin(_t * 3.0)))
			_trail(from, x - 34.0, way == 1, TRAILS[w][way], w * 2 + way)
		draw_rect(Rect2(x - 110, LEDGE, 110, 14), Color(0.22, 0.16, 0.12))
		from = x + 40.0

## a walk of footprints from a to b, along the floor, or up onto the ledge before the wall
func _trail(a: float, b: float, up: bool, kind: String, seed: int) -> void:
	var climb := b - 76.0           # where the ledge begins
	var x := a + 10.0 + seed * 4.0
	var k := 0
	while x < b:
		var on_ledge := up and x > climb + 10.0
		if up and x > climb - 40.0 and not on_ledge:
			x += 26.0
			continue                 # he jumped here: no prints between the floor and the ledge
		var y := (LEDGE if on_ledge else 0.0) - 3.0 + (2.5 if k % 2 == 0 else -2.5)
		_print(Vector2(x, y), kind, k)
		x += 26.0
		k += 1
	if up:
		# the scuff where he pushed off
		draw_line(Vector2(climb - 46, -1), Vector2(climb - 32, -1), Color(0.05, 0.04, 0.03, 0.5), 3.0)

func _print(p: Vector2, kind: String, k: int) -> void:
	match kind:
		"dust":
			draw_set_transform(p, 0.0, Vector2(1.0, 0.38))
			draw_circle(Vector2.ZERO, 7.5, Color(0.5, 0.42, 0.36, 0.5))
			draw_circle(Vector2.ZERO, 5.5, Color(0.04, 0.03, 0.03, 0.85))
			draw_set_transform(Vector2.ZERO)
		"wet":
			draw_set_transform(p, 0.0, Vector2(1.0, 0.38))
			draw_circle(Vector2.ZERO, 6.0, Color(0.16, 0.24, 0.36, 0.7))
			draw_circle(Vector2(-2, -2), 2.0, Color(0.7, 0.85, 1.0, 0.5))
			draw_set_transform(Vector2.ZERO)
			if k % 2 == 0:
				draw_circle(p + Vector2(12, 1), 1.6, Color(0.3, 0.45, 0.6, 0.6))
		"sand":
			for g in 6:
				var o := Vector2(fmod(g * 3.7 + k, 9.0) - 4.5, fmod(g * 1.9, 3.0) - 1.5)
				draw_circle(p + o, 1.3, Color(0.92, 0.72, 0.4, 0.8))
		"frost":
			draw_set_transform(p, 0.0, Vector2(1.0, 0.38))
			draw_circle(Vector2.ZERO, 6.0, Color(0.85, 0.92, 1.0, 0.6))
			draw_set_transform(Vector2.ZERO)
			var s := 2.0 + sin(_t * 4.0 + k) * 1.0
			draw_line(p + Vector2(-s, -4), p + Vector2(s, -4), Color(1, 1, 1, 0.6), 1.0)
			draw_line(p + Vector2(0, -4 - s), p + Vector2(0, -4 + s), Color(1, 1, 1, 0.6), 1.0)
