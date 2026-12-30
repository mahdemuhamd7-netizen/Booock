class_name GreatLamp
extends Interactable
## The lamp of the last lighthouse, dark until the promise has been put together again. Then its two beams go
## round, and the scrap of ink lies before it: read, it ends the book.

const TALL := 300.0
const HEART := Vector2(0, -176)
const SCRAP := Vector2(-96, -34)
var floor: LightFloor
var burn := 0.0
var _fire: AudioStreamPlayer2D
var _t := 0.0

func _init(f: LightFloor, at: Vector2) -> void:
	floor = f
	position = at
	reach = 46.0
	prompt = "اقرأ الشذرة"

func in_reach(pos: Vector2) -> bool:
	return enabled and absf(pos.x - global_position.x - SCRAP.x) < reach and absf(pos.y - global_position.y) < reach_up

func _ready() -> void:
	burn = 1.0 if floor.is_solved() else 0.0
	_fire = Sound.attach_loop(&"fire", self, -60.0)

func use(by: Node) -> void:
	floor.world.end()
	used.emit(by)

func _process(delta: float) -> void:
	_t += delta
	enabled = floor.is_solved()
	burn = move_toward(burn, 1.0 if floor.is_solved() else 0.0, delta * 0.45)
	_fire.volume_db = -6.0 + linear_to_db(maxf(burn, 0.001))
	if burn > 0.0 or OnScreen.near(self, 500.0):
		queue_redraw()

func _draw() -> void:
	if burn > 0.0:
		for k in 2:                       # each beam comes round: long to one side, short as it faces us, long to the other
			var turn := cos(_t * 0.7 + PI * k)
			var to := HEART + Vector2(turn * 2300.0, 120.0 * sin(_t * 0.35))
			var wide := lerpf(150.0, 330.0, absf(turn))
			var c := Color(LastLight.FLAME.lightened(0.25), 0.3 * burn * (0.35 + 0.65 * absf(turn)))
			draw_polygon(PackedVector2Array([HEART + Vector2(0, -34), to + Vector2(0, -wide), to + Vector2(0, wide), HEART + Vector2(0, 34)]), PackedColorArray([c, Color(c, 0), Color(c, 0), c]))
		SoftGlow.paint(self, HEART, 330.0 * burn, Color(LastLight.FLAME, 0.55 * burn))
	Painted.stand(self, Painted.of(LastLight.ART, "lamp"), Vector2(0, 4), TALL, Color(0.8, 0.86, 0.92).lerp(Color(1.2, 1.08, 0.95), burn))
	if burn > 0.0:
		SoftGlow.paint(self, HEART, 90.0, Color(1.0, 0.92, 0.75, 0.9 * burn))
		LastLight.flame(self, HEART + Vector2(0, 22), 2.6 * burn)
	if burn >= 1.0:
		var p := SCRAP + Vector2(0, sin(_t * 2.0) * 4.0)
		SoftGlow.paint(self, p, 66.0 if highlighted else 46.0, Color(LastLight.FLAME, 0.7 if highlighted else 0.45))
		Painted.mid(self, Painted.of(LastLight.ART, "scrap"), p, 44.0)
