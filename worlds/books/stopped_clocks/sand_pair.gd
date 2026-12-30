class_name SandPair
extends Node2D
## Two chambers that share one great hourglass: turn it and the sand sinks in one while it rises in the
## other, carrying whoever stands on it. Each chamber has a wheel, so nobody is ever shut in.
## With `returns`, the right chamber does not keep its sand: a moment after it fills, the hourglass turns
## back by itself and the sand runs home to the left. Time is against whoever rides it up. Once the
## quarter's clock is right (its lever pulled), the sand stays where it is.

const FLOOR := 600.0
const HIGH := 260.0          # the sand's top when a chamber is full
const TIME := 3.6            # seconds for the sand to run through
const SAND := Color(0.8, 0.6, 0.34)

@export var left := Vector2(3500, 3950)      # each chamber's walls
@export var right := Vector2(4150, 4600)
@export var right_full := false
@export var outer_wheel := 0.0               # one more wheel out here, if not 0
@export var returns := false
const HOLD := 2.0            # seconds a returning chamber stays full before the sand runs home

class SandWheel extends Interactable:
	func _ready() -> void:
		prompt = "اقلب"
		reach = 46.0
	func _draw() -> void:
		if highlighted:
			SoftGlow.paint(self, Vector2(0, -34), 60.0, Color(1.0, 0.75, 0.42, 0.35))
		Painted.stand(self, Painted.city("glass"), Vector2(0, 3), 66.0, Color(1.2, 1.15, 1.05) if highlighted else Color.WHITE)

var _share := 0.0            # 0: all the sand is on the left, 1: on the right
var _bodies: Array[AnimatableBody2D] = []
var _wheels: Array[SandWheel] = []    # the first two stand inside, left and right
var _t := 0.0
var held := 0.0              # how long the right chamber has stood full
var _turned := false         # the right chamber was filled by a wheel (the sand only returns then)
var _rot := 0.0              # the hourglass's own turn, eased toward _rot_to
var _rot_to := 0.0
var _wobble := 0.0
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_share = 1.0 if right_full else 0.0
	for span in [left, right]:
		var b := AnimatableBody2D.new()
		var c := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(span.y - span.x, FLOOR - HIGH)
		c.shape = r
		c.position = Vector2((span.x + span.y) * 0.5, r.size.y * 0.5)
		b.add_child(c)
		add_child(b)
		_bodies.append(b)
	for x in [left.x + 90.0, right.x + 90.0, outer_wheel]:
		if x != 0.0:
			var w := SandWheel.new()
			w.position = Vector2(x, FLOOR)
			w.used.connect(func(_by): flip())
			add_child(w)
			_wheels.append(w)
	_place()

func flip() -> void:
	right_full = not right_full
	_turned = right_full
	_rot_to += PI
	Sound.play(&"lever", city.wanderer.global_position)
	Sound.play(&"gate", city.wanderer.global_position)

func running() -> bool:
	return _share != (1.0 if right_full else 0.0)

## The line of the sand's top in a chamber: 0 left, 1 right.
func top(side: int) -> float:
	return lerpf(FLOOR, HIGH, _share if side == 1 else 1.0 - _share)

func _place() -> void:
	for i in 2:
		_bodies[i].position.y = top(i)
		_wheels[i].visible = top(i) > FLOOR - 20.0      # buried
		_wheels[i].enabled = _wheels[i].visible

func _physics_process(delta: float) -> void:
	if AbilityManager.time_runs():
		_t += delta
		var was := absf(_rot_to - _rot) > 0.01
		_rot = move_toward(_rot, _rot_to, delta * PI / 0.55)
		if was and absf(_rot_to - _rot) <= 0.01:
			_wobble = 1.0            # it lands on its stand with a small rock
		_wobble = move_toward(_wobble, 0.0, delta * 1.6)
	if not AbilityManager.time_runs():
		pass                 # time held: the sand hangs where it is
	elif running():
		held = 0.0
		_share = move_toward(_share, 1.0 if right_full else 0.0, delta / TIME)
		_place()
		_keep_clear(1 if right_full else 0)
	elif returns and right_full and _turned and not city.solved(2):
		held += delta
		if held > HOLD:      # the hourglass turns back by itself
			held = 0.0
			flip()
	if OnScreen.near(self, 1100.0, Vector2((left.x + right.y) * 0.5, 400)):
		queue_redraw()

## Someone in the doorway of a chamber that is filling is drawn fully in, so the lintel never catches him.
func _keep_clear(side: int) -> void:
	var w := city.wanderer
	var span := left if side == 0 else right
	if w.global_position.y > top(side) - 12.0 and w.global_position.x > span.x - 9.0 and w.global_position.x < span.y + 9.0:
		w.global_position.x = clampf(w.global_position.x, span.x + 11.0, span.y - 11.0)

func _draw() -> void:
	for i in 2:
		var span := left if i == 0 else right
		Painted.tile(self, Painted.city("brick"), Rect2(span.x, 60, span.y - span.x, FLOOR - 60.0), Color(0.5, 0.42, 0.38))
		var y := top(i)
		if y < FLOOR - 1.0:
			var fill := Rect2(span.x, y, span.y - span.x, FLOOR - y)
			var t := Painted.city("sand")       # its drifts ride up and down with it
			draw_texture_rect_region(t, fill, Rect2(fill.position.x * 2.0, 0, fill.size.x * 2.0, fill.size.y * 2.0), Color(0.86, 0.8, 0.76))
			var deep := Color(0.05, 0.03, 0.03, 0.6)
			draw_polygon(PackedVector2Array([fill.position, Vector2(fill.end.x, y), fill.end, Vector2(fill.position.x, FLOOR)]), PackedColorArray([Color(deep, 0.0), Color(deep, 0.0), Color(deep, 0.6 * fill.size.y / (FLOOR - HIGH)), Color(deep, 0.6 * fill.size.y / (FLOOR - HIGH))]))
			Painted.edge(self, fill.position, fill.size.x)
		if running() and (i == 1) == right_full:       # it pours in from the hourglass, grain by grain
			var px := span.y - 20.0 if i == 0 else span.x + 20.0
			draw_line(Vector2(px, 190), Vector2(px, y), Color(SAND, 0.35), 4.0)
			_grains(Vector2(px, 190), Vector2(px, y), 26, 5.0, 520.0)
			for k in 7:   # and splashes where it lands
				var u := fposmod(_t * 2.2 + k * 0.143, 1.0)
				var sx := (k - 3) * 4.0 * u
				draw_circle(Vector2(px + sx, y - 10.0 * sin(u * PI)), 1.6, Color(SAND.lightened(0.2), 1.0 - u))
	# the hourglass over the wall between them: upright, it turns over when a wheel is turned, and the
	# sand runs from its upper bulb to its lower one while the chambers fill and empty
	var c := Vector2((left.y + right.x) * 0.5, 150)
	Painted.plank(self, Rect2(c + Vector2(-52, 66), Vector2(104, 14)))
	var fell: float = _share if right_full else 1.0 - _share      # how much of this run has fallen
	var turning := absf(_rot_to - _rot) > 0.01
	if turning:
		fell = 0.0
	# the turn: lifted off its stand, swung over with a little overshoot, set down with a rock
	var p := clampf(1.0 - absf(_rot_to - _rot) / PI, 0.0, 1.0)
	var k1 := 1.7
	var eased := 1.0 + (k1 + 1.0) * pow(p - 1.0, 3.0) + k1 * pow(p - 1.0, 2.0)
	var swing := -PI * (1.0 - eased) + sin(_t * 18.0) * 0.06 * _wobble
	var lift := Vector2(0, -18.0 * sin(p * PI)) if turning else Vector2.ZERO
	draw_set_transform(c + lift, swing)
	var glass := Color(0.7, 0.75, 0.8, 0.14)
	for up in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(-34, up * 56), Vector2(34, up * 56)]), glass)
	# the upper bulb empties from its top down to the neck; the lower one fills from its floor
	var top_left := 1.0 - fell
	if top_left > 0.02:
		var y := -56.0 * sqrt(top_left)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(-34.0 * sqrt(top_left), y), Vector2(34.0 * sqrt(top_left), y)]), SAND)
	if fell > 0.02:
		var h := 56.0 * (1.0 - sqrt(1.0 - fell))
		var wy := 34.0 * (56.0 - h) / 56.0
		draw_colored_polygon(PackedVector2Array([Vector2(-34, 56), Vector2(34, 56), Vector2(wy, 56 - h), Vector2(-wy, 56 - h)]), SAND)
	if running() and not turning:
		_grains(Vector2(0, 0), Vector2(0, 56.0 - 56.0 * (1.0 - sqrt(1.0 - fell))), 12, 1.5, 160.0)
	for side in [-1.0, 1.0]:
		draw_line(Vector2(side * 38, -58), Vector2(side * 38, 58), Painted.INK, 7.0)
		draw_line(Vector2(side * 38, -58), Vector2(side * 38, 58), StoppedClocks.BRONZE.darkened(0.35), 4.0)
	for up in [-1.0, 1.0]:
		Painted.plank(self, Rect2(-46, up * 58 - 6, 92, 12))
	draw_set_transform(Vector2.ZERO)

## a stream of single grains from a to b, each with its own little sideways drift
func _grains(a: Vector2, b: Vector2, n: int, spread: float, speed: float) -> void:
	var length := maxf(a.distance_to(b), 1.0)
	for k in n:
		var u := fposmod(_t * speed / length + float(k) / n, 1.0)
		var at := a.lerp(b, u) + Vector2(sin(k * 12.9 + _t * 3.0) * spread * u, 0)
		draw_circle(at, 1.7 if k % 3 else 2.2, SAND.lightened(0.08 * (k % 3)))
