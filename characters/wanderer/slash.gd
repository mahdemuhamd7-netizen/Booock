class_name SlashStroke
extends Node2D
## The Wanderer's slash: one stroke of a wet brush. Ink trails with split bristles, paper-white in the
## body, a gold edge that leads. Drawn live from the attack's own clock, so it always agrees with what
## can hit. Side strokes alternate, down then up, so a run of them does not look stamped.

const INK := Color(0.10, 0.085, 0.20)
const PAPER := Color(1.0, 0.95, 0.84)
const GOLD := Color(1.0, 0.74, 0.36)
const STEPS := 26
const LIVE := Vector2(0.14, 0.82)      # the part of the attack the stroke is seen in
## per aim: from angle, to angle, centre, radius, how flat the sweep looks, its tilt
const SWEEPS := {
	"side0": [-128.0, 58.0, Vector2(2, -31), 47.0, 0.70, -0.10],
	"side1": [112.0, -74.0, Vector2(2, -31), 47.0, 0.62, 0.16],
	"up": [18.0, -198.0, Vector2(1, -40), 43.0, 0.92, 0.0],
	"down": [-22.0, 202.0, Vector2(1, -16), 42.0, 0.92, 0.0],
}

@onready var body: Wanderer = get_parent()
var _u := -1.0
var _swing := 0
var _seed := 0
var _shed := false

func _ready() -> void:
	z_index = 1
	body.state_changed.connect(func(_from, to):
		if to == Wanderer.State.ATTACK:
			_swing = 1 - _swing
			_seed = randi()
			_shed = false)

func _process(_delta: float) -> void:
	var was := _u
	_u = -1.0
	if body.state == Wanderer.State.ATTACK:
		var total := Wanderer.ATTACK_DOWN_TIME if body.attack_aim == Wanderer.Aim.DOWN else Wanderer.ATTACK_TIME
		_u = inverse_lerp(LIVE.x, LIVE.y, 1.0 - body._timer / total)
		if _u > 0.22 and not _shed:
			_shed = true
			_shed_ink()
	if _u >= 0.0 or was >= 0.0:
		queue_redraw()

func sweep() -> Array:
	return SWEEPS[["side%d" % _swing, "up", "down"][body.attack_aim]]

func _at(a: float, r: float) -> Vector2:
	var s := sweep()
	var p := Vector2(cos(a), sin(a) * float(s[4])) * r
	p = p.rotated(s[5]) + s[2]
	return Vector2(p.x * body.facing, p.y)

## Drops of ink and a letter or two flung off the end of the stroke.
func _shed_ink() -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx == null:
		return
	var s := sweep()
	var from := deg_to_rad(s[0])
	var to := deg_to_rad(s[1])
	var dir := signf(to - from)
	for i in 9:
		var a := lerpf(from, to, randf_range(0.35, 0.95))
		var p := _at(a, s[3])
		var along := (_at(a + dir * 0.05, s[3]) - p).normalized()
		var out := (p - _at(a, 1.0)).normalized()
		fx.drop(body.global_position + p, (along * randf_range(90, 230) + out * randf_range(20, 90)) + body.velocity * 0.4, INK if i % 3 else GOLD)
	fx.letters(body.global_position + _at(lerpf(from, to, 0.6), s[3]), 1, PAPER, 6.0)

func _draw() -> void:
	if _u < 0.0 or _u > 1.0:
		return
	var s := sweep()
	var from := deg_to_rad(s[0])
	var to := deg_to_rad(s[1])
	var r: float = s[3]
	# the head is thrown across fast; the tail lets go later and hurries after it
	var head := 1.0 - pow(1.0 - clampf(_u / 0.42, 0.0, 1.0), 3.0)
	var tail := pow(clampf((_u - 0.2) / 0.8, 0.0, 1.0), 1.5)
	var fade := 1.0 - smoothstep(0.55, 1.0, _u)
	if head - tail < 0.02:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	# ink: the widest and last to go, its inner side torn into bristles
	_band(from, to, tail, head, r + 1.0, 17.0, 0.55, Color(INK, 0.82 * fade), rng, 0.55)
	# paper-white body, and the gold edge that leads
	_band(from, to, lerpf(tail, head, 0.12), head, r + 1.5, 10.0, 0.7, Color(PAPER, 0.94 * fade * fade), rng, 0.18)
	_band(from, to, lerpf(tail, head, 0.3), head, r + 3.0, 3.6, 0.78, Color(GOLD, fade), rng, 0.0)
	# single hairs of the brush that missed the page
	for k in 5:
		var rr := r - rng.randf_range(9.0, 21.0)
		var a := lerpf(tail, head, rng.randf_range(0.0, 0.35))
		var b := lerpf(tail, head, rng.randf_range(0.55, 0.97))
		var hair := PackedVector2Array()
		for i in 9:
			hair.append(_at(lerpf(from, to, lerpf(a, b, i / 8.0)), rr + sin(i * 0.8 + k) * 0.7))
		draw_polyline(hair, Color(INK.lerp(PAPER, 0.25 + 0.5 * (k % 2)), 0.6 * fade), 1.3, true)
	# the point of the brush, white hot for the moment it moves
	var hot := 1.0 - smoothstep(0.25, 0.6, _u)
	if hot > 0.0:
		var tip := _at(lerpf(from, to, head), r)
		SoftGlow.paint(self, tip, 30.0, Color(GOLD, 0.75 * hot))
		SoftGlow.paint(self, tip, 11.0, Color(1.0, 0.98, 0.9, hot))

## A tapered band along the sweep from t0 to t1, thickest at `belly` of its length, with its outer edge on
## radius r. `torn` bites into its inner edge, the same way for the whole swing.
func _band(from: float, to: float, t0: float, t1: float, r: float, wide: float, belly: float, col: Color, rng: RandomNumberGenerator, torn: float) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var bites := []
	for i in STEPS + 1:
		bites.append(rng.randf())
	for i in STEPS + 1:
		var k := i / float(STEPS)
		var a := lerpf(from, to, lerpf(t0, t1, k))
		var fat := pow(k / belly, 1.25) if k < belly else sqrt(maxf(0.0, 1.0 - (k - belly) / (1.0 - belly)))
		var w := maxf(0.25, wide * fat * (1.0 - torn * bites[i] * (1.0 - k * 0.5)))
		outer.append(_at(a, r))
		inner.append(_at(a, r - w))
	# quads one by one: a torn, curling outline is too tangled to fill as a single shape
	for i in STEPS:
		draw_primitive(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1], inner[i]]), PackedColorArray([col, col, col, col]), PackedVector2Array())
