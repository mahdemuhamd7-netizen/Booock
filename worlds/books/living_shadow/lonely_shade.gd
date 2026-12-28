class_name LonelyShade
extends Node2D
## A shadow with no one before it. It walks one walk over and over, leaving room beside it for whoever it once
## walked with. Kept company from the first step to the last, it stays where the walk ends.

const RUN := 240.0
const WAIT := 4.0                       # it stands at the beginning
const AFTER := 1.6
const BESIDE := -46.0                   # where the other one would be
const NEAR := 72.0
const PATIENCE := 0.35
var legs: Array = []                    ## [seconds, which way]
var clock := 0.0
var together := false
var settled := false
var _alone := 0.0
var _from := 0.0
var _t := 0.0
var _sprite := AnimatedSprite2D.new()
var world: LivingShadow

func _init(p := Vector2.ZERO, walk: Array = []) -> void:
	position = p
	_from = p.x
	legs = walk

func _ready() -> void:
	world = get_tree().get_first_node_in_group("living_shadow") as LivingShadow
	dress(_sprite)
	add_child(_sprite)
	z_index = 1

static func dress(s: AnimatedSprite2D) -> void:
	s.sprite_frames = load("res://characters/wanderer/wanderer_frames.tres")
	s.scale = Vector2(0.333, 0.373)
	s.offset = Vector2(0, -90)
	s.self_modulate = Color(0.24, 0.2, 0.34, 0.9)
	Shade.edge(s, Color(0.86, 0.8, 0.98))
	s.play("idle")

func walk_time() -> float:
	var n := 0.0
	for l: Array in legs:
		n += l[0]
	return n

## how far along it is, and which way it goes, so many seconds into the walk
func stride(t: float) -> Vector2:
	var x := 0.0
	for l: Array in legs:
		if t <= l[0]:
			return Vector2(x + l[1] * RUN * maxf(t, 0.0), l[1] if t > 0.0 else 0.0)
		x += l[1] * RUN * l[0]
		t -= l[0]
	return Vector2(x, 0.0)

func _accompanied() -> bool:
	var spot := global_position + Vector2(BESIDE, 0)
	for b in world.bodies():
		if absf(b.global_position.x - spot.x) < NEAR and absf(b.global_position.y - spot.y) < 12.0:
			return true
	return false

func _physics_process(delta: float) -> void:
	if settled:
		position.x = _from + stride(INF).x
		return
	clock += delta
	var whole := walk_time()
	var now := stride(clock - WAIT)
	position.x = _from + now.x
	if clock < WAIT:
		together = _accompanied()
		_alone = 0.0
	elif clock < WAIT + whole:
		_alone = 0.0 if _accompanied() else _alone + delta
		if _alone > PATIENCE:
			together = false
	elif together:
		settled = true
		Sound.play(&"reveal", global_position)
	elif clock > WAIT + whole + AFTER:
		clock = 0.0
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if fx:
			fx.motes(global_position + Vector2(0, -30), 12, LivingShadow.SHADE, 24.0)
	var want := "run" if now.y != 0.0 else "idle"
	if _sprite.animation != want:
		_sprite.play(want)
	if now.y != 0.0:
		_sprite.flip_h = now.y < 0.0
	elif clock < WAIT:
		_sprite.flip_h = false

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self, 300.0):
		queue_redraw()

func _draw() -> void:
	SoftGlow.paint(self, Vector2(0, -28), 72.0, Color(0.8, 0.72, 0.98, 0.3))
	# the room it leaves beside it: warm while someone fills it
	var c := Vector2(BESIDE, -26)
	var col := LivingShadow.LAMP if together or settled else LivingShadow.SHADE
	SoftGlow.paint(self, c, 44.0, Color(col, 0.34 if together else 0.14))
	if not settled:
		var line := PackedVector2Array()
		for k in 21:
			var a := k * TAU / 20.0
			line.append(c + Vector2(cos(a) * 14.0, sin(a) * 27.0))
		draw_polyline(line, Color(col, 0.45 + 0.2 * sin(_t * 2.0)), 1.5)
	# while it waits to begin, its seconds gather over it
	if not settled and clock < WAIT:
		for k in int(WAIT):
			draw_circle(Vector2((k - (WAIT - 1.0) * 0.5) * 13.0, -78), 3.5, Color(LivingShadow.SHADE.lightened(0.2), 0.9 if clock > k else 0.2))
