class_name ShadowLamp
extends Interactable
## A street lamp that wakes the Wanderer's shadow. The beads hanging under it say how many seconds the shadow
## stays behind; past the end of its light there is no shadow at all.

@export var delay := 3.0
@export var light_reach := 1400.0
var grows := false            ## by its light the shadow is a giant near, and small far
var hung := false             ## out of reach, lit by a LampCord
var whose: Shade              ## the shadow it wakes, when a cord lights several lamps together
var cord: Node                ## the cord it is lit by
var _t := 0.0

const NEAR := 240.0
const FAR := 520.0
var _glow := 0.0

func _init(at := Vector2.ZERO, late := 3.0, far := 1400.0) -> void:
	position = at
	delay = late
	light_reach = far

func _ready() -> void:
	prompt = "أشعل الفانوس"
	reach = 34.0
	reach_up = 80.0
	enabled = not hung

func world() -> LivingShadow:
	return get_tree().get_first_node_in_group("living_shadow") as LivingShadow

func is_lit() -> bool:
	return (whose if whose else world().shade).lamp == self

## lit together with that one, by one cord
func with(l: ShadowLamp) -> bool:
	return cord != null and cord == l.cord

func reaches(p: Vector2) -> bool:
	return absf(p.x - global_position.x) <= light_reach

## how big a shadow at p is by this lamp
func size_at(p: Vector2) -> float:
	if not grows:
		return 1.0
	var d := absf(p.x - global_position.x)
	return 2.0 if d < NEAR else (0.5 if d > FAR else 1.0)

func use(by: Node) -> void:
	world().light(self)
	Sound.play(&"lantern", global_position + Vector2(0, -120))
	used.emit(by)

func _process(delta: float) -> void:
	_t += delta
	_glow = move_toward(_glow, 1.0 if is_lit() else 0.0, delta * 3.0)
	if OnScreen.near(self, 500.0):
		queue_redraw()

func _draw() -> void:
	const IRON := Color(0.13, 0.11, 0.17)
	var head := Vector2(0, -205 if hung else -150)
	var dy := head.y + 150.0
	var flick := 1.0 + 0.05 * sin(_t * 9.0) + 0.04 * sin(_t * 23.0)
	if _glow > 0.0:
		SoftGlow.paint(self, head, 330.0 * flick, Color(LivingShadow.LAMP, 0.26 * _glow))
		SoftGlow.paint(self, head, 90.0 * flick, Color(LivingShadow.LAMP, 0.5 * _glow))
		Painted.cut(self, PackedVector2Array([head + Vector2(-10, 14), head + Vector2(10, 14), Vector2(120, 0), Vector2(-120, 0)]), Color(LivingShadow.LAMP, 0.07 * _glow))
	if highlighted:
		SoftGlow.paint(self, head, 70.0, Color(LivingShadow.LAMP, 0.25))
	if hung:
		draw_line(head + Vector2(0, -34), head + Vector2(0, -58 if grows else -700), IRON.lightened(0.12), 3.0)
	else:
		Painted.slab(self, Rect2(-3, -128, 6, 128), IRON)
		Painted.slab(self, Rect2(-2, -128, 1.5, 128), IRON.lightened(0.18))
		Painted.slab(self, Rect2(-12, -8, 24, 8), IRON.lightened(0.05))
		Painted.slab(self, Rect2(-7, -14, 14, 6), IRON)
	if grows:
		# a ring marks this kind of lamp; on the street, how big a shadow is where
		draw_arc(head, 24.0, 0, TAU, 24, LivingShadow.LAMP.darkened(0.3), 2.0, true)
		for side: float in ([-1.0, 1.0] if is_lit() or world().lamp == null else []):
			for k in 2:
				var x: float = side * [NEAR, FAR][k]
				draw_line(Vector2(x, 0), Vector2(x, -12), Color(LivingShadow.LAMP, 0.7), 3.0)
			_mark(Vector2(side * NEAR * 0.5, 34), 30.0)
			_mark(Vector2(side * (NEAR + FAR) * 0.5, 34), 17.0)
			_mark(Vector2(side * (FAR + 70.0), 34), 9.0)
	# the lantern's cage
	Painted.cut(self, PackedVector2Array([head + Vector2(-15, -14), head + Vector2(15, -14), head + Vector2(0, -32)]), IRON)
	var glass := Color(0.17, 0.15, 0.22).lerp(LivingShadow.LAMP, _glow)
	Painted.cut(self, PackedVector2Array([head + Vector2(-12, -14), head + Vector2(12, -14), head + Vector2(8, 14), head + Vector2(-8, 14)]), glass)
	draw_line(head + Vector2(0, -14), head + Vector2(0, 14), IRON, 1.5)
	Painted.slab(self, Rect2(head + Vector2(-11, 14), Vector2(22, 8)), IRON)
	draw_arc(head + Vector2(0, -36), 5.0, 0, TAU, 12, IRON, 2.0)
	# the beads: a second each, on an arm of their own
	var n := int(delay)
	var x0 := -(n - 1) * 9.0
	draw_line(Vector2(x0 - 8, -104 + dy), Vector2(-x0 + 8, -104 + dy), IRON.lightened(0.1), 3.0)
	for k in n:
		var b := Vector2(x0 + k * 18.0, -88 + dy)
		draw_line(b + Vector2(0, -16), b, IRON.lightened(0.15), 1.0)
		if _glow > 0.0:
			SoftGlow.paint(self, b, 15.0, Color(LivingShadow.SHADE, 0.6 * _glow))
		draw_circle(b, 5.5, Color(0.3, 0.26, 0.4).lerp(LivingShadow.SHADE.lightened(0.25), _glow), true, -1.0, true)

## a small hooded figure cut in the stone of the street
func _mark(feet: Vector2, h: float) -> void:
	var col := Color(LivingShadow.SHADE, 0.35 + 0.35 * _glow)
	Painted.cut(self, PackedVector2Array([feet + Vector2(-h * 0.3, h * 0.5), feet + Vector2(h * 0.3, h * 0.5), feet + Vector2(0, -h * 0.5)]), col)
