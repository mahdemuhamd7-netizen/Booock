class_name LightDish
extends Interactable
## A copper dish. When any light reaches it, it throws one of its own: to one side, over to the other level, or to
## the other side, by how it is turned.

const WIDE := 230.0
const FAR := 490.0
var floor: LightFloor
var turns := 0
var glow := 0.0
var _seen := 0.0                  # the way it faces in the drawing

func _init(f: LightFloor, at: Vector2) -> void:
	floor = f
	position = at
	reach = 24.0
	reach_up = 60.0
	prompt = "أدر الصحن"

func use(by: Node) -> void:
	floor.turn(self)
	used.emit(by)

func head() -> Vector2:
	return position - Vector2(0, LightFloor.FLAME_UP)

## where its light falls
func aim() -> Vector2:
	if turns == 1:
		return head() + Vector2(0, -LightFloor.UP if position.y > -100.0 else LightFloor.UP)
	return head() + Vector2((turns - 1) * FAR * (-1.0 if floor.mirrored else 1.0), 0)

func _physics_process(_delta: float) -> void:
	enabled = not floor.is_solved()

func _process(delta: float) -> void:
	glow = move_toward(glow, 1.0 if floor.caught(self) else 0.0, delta * 5.0)
	_seen = lerp_angle(_seen, (aim() - head()).angle(), minf(1.0, delta * 9.0))
	if OnScreen.near(self, 700.0):
		queue_redraw()

func _draw() -> void:
	var c := Vector2(0, -68)
	if glow > 0.0:
		var to := aim() - position
		var side := (to - c).orthogonal().normalized()
		var warm := Color(LastLight.FLAME, 0.26 * glow)
		draw_polygon(PackedVector2Array([c + side * 22.0, to + side * 90.0, to - side * 90.0, c - side * 22.0]), PackedColorArray([warm, Color(warm, 0), Color(warm, 0), warm]))
		SoftGlow.paint(self, c, 70.0, Color(LastLight.FLAME, 0.5 * glow))
	if highlighted:
		SoftGlow.paint(self, c, 60.0, Color(LastLight.FLAME, 0.35))
	Painted.slab(self, Rect2(-4, -62, 8, 62), Color(0.62, 0.4, 0.25))
	Painted.slab(self, Rect2(-18, -8, 36, 8), Color(0.62, 0.4, 0.25))
	var t := Painted.of(LastLight.ART, "dish")
	var s := t.get_size() * 0.5
	var bowl := s.y * 0.68
	draw_set_transform(c, _seen)
	draw_texture_rect_region(t, Rect2(-s.x * 0.5, -bowl * 0.5, s.x, bowl), Rect2(0, 0, t.get_width(), t.get_height() * 0.68), Color.WHITE.lerp(Color(1.25, 1.1, 0.95), glow))
	draw_set_transform(Vector2.ZERO)
