class_name Fx
extends Node2D
## Small world effects: dust from footsteps, jumps, landings and turns, and paper scraps.
## Kept in world space so the dust stays where it was kicked up.

const DUST := Color(0.86, 0.76, 0.62)
const PAPER := Color(0.93, 0.89, 0.8)
const MAX := 220

var _p: Array = []   # [pos, vel, life, max_life, size, grow, kind, spin]
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("fx")

func _add(pos: Vector2, vel: Vector2, life: float, size: float, grow: float, kind := 0) -> void:
	if _p.size() >= MAX:
		_p.pop_front()
	_p.append([pos, vel, life, life, size, grow, kind, _rng.randf_range(-6, 6)])

func step(pos: Vector2, dir: float) -> void:
	for i in 2:
		_add(pos + Vector2(_rng.randf_range(-2, 2), -1), Vector2(-dir * _rng.randf_range(15, 40), -_rng.randf_range(6, 18)), _rng.randf_range(0.35, 0.55), 2.0, 5.0)

func jump(pos: Vector2) -> void:
	for i in 6:
		var a := _rng.randf_range(-1, 1)
		_add(pos, Vector2(a * 70.0, -_rng.randf_range(5, 25)), _rng.randf_range(0.3, 0.5), 2.5, 6.0)

func land(pos: Vector2, impact: float) -> void:
	var k := clampf(impact / 900.0, 0.3, 1.0)
	for i in int(6 + 10 * k):
		var side := -1.0 if i % 2 == 0 else 1.0
		_add(pos + Vector2(side * 3, -1), Vector2(side * _rng.randf_range(40, 140) * k, -_rng.randf_range(8, 35) * k), _rng.randf_range(0.35, 0.7), 2.5, 7.0 * k)
	if k > 0.7:
		for i in 2:
			_add(pos + Vector2(_rng.randf_range(-8, 8), -4), Vector2(_rng.randf_range(-50, 50), -_rng.randf_range(80, 130)), 2.2, 3.0, 0.0, 1)

func skid(pos: Vector2, dir: float) -> void:
	for i in 6:
		_add(pos + Vector2(dir * 4, -1), Vector2(dir * _rng.randf_range(40, 110), -_rng.randf_range(5, 30)), _rng.randf_range(0.3, 0.5), 2.0, 6.0)

func count() -> int:
	return _p.size()

func _process(delta: float) -> void:
	var i := 0
	while i < _p.size():
		var p: Array = _p[i]
		p[2] -= delta
		if p[2] <= 0.0:
			_p.remove_at(i)
			continue
		if p[6] == 1:
			# paper scrap: falls slowly and sways
			p[1] = p[1].lerp(Vector2(sin(p[2] * 5.0 + p[7]) * 40.0, 35.0), 1.0 - exp(-3.0 * delta))
		else:
			p[1] *= exp(-5.0 * delta)
			p[1].y -= 6.0 * delta
		p[0] += p[1] * delta
		i += 1
	queue_redraw()

func _draw() -> void:
	for p in _p:
		var t: float = p[2] / p[3]   # 1 -> 0
		if p[6] == 1:
			var ang: float = p[7] + p[2] * 4.0
			var c := PAPER * Color(1, 1, 1, minf(1.0, t * 3.0) * 0.8)
			var x := Vector2(cos(ang), sin(ang)) * 3.5
			var y := Vector2(-x.y, x.x) * 0.6 * absf(sin(p[2] * 6.0))
			draw_colored_polygon(PackedVector2Array([p[0] - x - y, p[0] + x - y, p[0] + x + y, p[0] - x + y]), c)
		else:
			draw_circle(p[0], p[4] + p[5] * (1.0 - t), DUST * Color(1, 1, 1, 0.45 * t))
