class_name WallDrawing
extends Interactable
## What is left of the keeper's promise: one of four old drawings on the wall. It is read only while light falls
## on it, and what has been read stays read, also after a new start.

const TALL := 128.0
var floor: LightFloor
var index := 0
var read := false
var glow := 0.0

func _init(f: LightFloor, i: int, at: Vector2) -> void:
	floor = f
	index = i
	position = at
	reach = 24.0
	reach_up = 60.0
	prompt = "اقرأ الرسم"

func _ready() -> void:
	read = floor.is_solved() or floor.world.event("promise%d" % index)

func shown() -> bool:
	return floor.is_solved() or floor.lights(position - Vector2(0, 100))

func use(by: Node) -> void:
	read = true
	floor.world.set_event("promise%d" % index)
	Sound.play(&"reveal", global_position + Vector2(0, -90), 0.05, -6.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(global_position + Vector2(0, -100), 16, LastLight.FLAME, 50.0)
	floor.read(self)
	used.emit(by)

func _physics_process(_delta: float) -> void:
	enabled = not read and shown()

func _process(delta: float) -> void:
	glow = move_toward(glow, 1.0 if shown() else 0.0, delta * 5.0)
	if OnScreen.near(self, 300.0):
		queue_redraw()

func _draw() -> void:
	var t := Painted.of(LastLight.ART, "promise%d" % index)
	var size := t.get_size() * TALL / t.get_height()
	var r := Rect2(Vector2(-size.x * 0.5, -TALL - 26.0), size)
	if glow < 1.0:                    # in the dark only the edge of its plaster shows
		for q: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
			draw_dashed_line(q[0], q[1], Color(LastLight.FLAME if not read else LastLight.FOAM, 0.6 * (1.0 - glow)), 2.0, 8.0)
	if glow <= 0.0:
		return
	if not read:
		SoftGlow.paint(self, r.get_center(), 120.0 if highlighted else 96.0, Color(LastLight.FLAME, (0.5 if highlighted else 0.28) * glow))
	draw_texture_rect(t, r, false, Color(1, 1, 1, glow))
	if read:
		draw_rect(r.grow(2.0), Color(Painted.GOLD, 0.8 * glow), false, 2.0)
