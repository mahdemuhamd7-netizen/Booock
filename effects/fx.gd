class_name Fx
extends Node2D
## Small world effects: dust, paper scraps, sparks, stone shards, drifting letters, motes of light, rings
## and flashes, and the shake of something heavy.
## Kept in world space so the dust stays where it was kicked up.

const DUST := Color(0.86, 0.76, 0.62)
const PAPER := Color(0.93, 0.89, 0.8)
const INK := Color(0.34, 0.38, 0.66)
const GOLD := Color(1.0, 0.78, 0.45)
const LETTERS := ["ا", "ب", "ج", "د", "ر", "س", "ع", "ق", "ك", "ل", "م", "ن", "ه", "و", "ي"]
const MAX := 320
## what comes down lands: how much each keeps of its fall and of its slide when it meets a floor
const LANDS := {SCRAP: [0.0, 0.0], SPARK: [0.35, 0.6], SHARD: [0.32, 0.5], DROP: [0.0, 0.0]}
const STAIN := 0.9          # seconds a drop of ink stays on the floor
enum { PUFF, SCRAP, SPARK, SHARD, LETTER, MOTE, RING, FLASH, DROP, WAVE }

var _p: Array = []   # [pos, vel, life, max_life, size, grow, kind, spin, colour, floor y, lying]
var _shake := 0.0
var _shaken := Vector2.ZERO   # what the shake has added to the camera
var _font: Font
var _ghosts: Array = []   # [texture, pos, flip, scale, offset, life]
var _rng := RandomNumberGenerator.new()

## where a thing that lives at world x `at`, repeating every 2*half, shows in the stretch round `cx`:
## it stays at its own place in the world as the view moves past, it never rides along with the view
static func around(at: float, cx: float, half: float) -> float:
	return cx - half + fposmod(at - (cx - half), half * 2.0)

func _ready() -> void:
	add_to_group("fx")
	_font = load("res://resources/fonts/text_bold.tres")

func _add(pos: Vector2, vel: Vector2, life: float, size: float, grow: float, kind := PUFF, colour := GOLD) -> void:
	if quality < 2 and not kind in [RING, FLASH] and _rng.randf() > share():
		return
	if _p.size() >= MAX:
		_p.pop_front()
	_p.append([pos, vel, life, life, size, grow, kind, _rng.randf_range(-6, 6), colour, _floor_under(pos) if kind in LANDS else INF, false])

## The first floor below a point, or INF. Asked once when a piece is born and again where it lands.
func _floor_under(pos: Vector2, reach := 900.0) -> float:
	var q := PhysicsRayQueryParameters2D.create(pos, pos + Vector2(0, reach), 1)
	var who := get_tree().get_first_node_in_group("wanderer") as CollisionObject2D
	if who:
		q.exclude = [who.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else INF

## A piece reaching its floor. It may have drifted off a ledge since it was born: then it falls on.
func _land_piece(p: Array) -> void:
	var under := _floor_under(Vector2(p[0].x, p[9] - 6.0))
	if under > p[9] + 3.0:
		p[9] = under
		return
	p[0].y = p[9]
	var keep: Array = LANDS[p[6]]
	p[1] = Vector2(p[1].x * keep[1], -p[1].y * keep[0])
	if absf(p[1].y) < 45.0:
		p[1] = Vector2.ZERO
		p[10] = true
		if p[6] == DROP:
			p[2] = STAIN
			p[3] = STAIN

func step(pos: Vector2, dir: float) -> void:
	for i in 1:
		_add(pos + Vector2(_rng.randf_range(-2, 2), -1), Vector2(-dir * _rng.randf_range(15, 40), -_rng.randf_range(6, 18)), _rng.randf_range(0.35, 0.55), 2.0, 5.0)

func jump(pos: Vector2) -> void:
	for i in 3:
		var a := _rng.randf_range(-1, 1)
		_add(pos, Vector2(a * 70.0, -_rng.randf_range(5, 25)), _rng.randf_range(0.3, 0.5), 2.5, 6.0)

func land(pos: Vector2, impact: float) -> void:
	var k := clampf(impact / 900.0, 0.3, 1.0)
	_add(pos + Vector2(0, 2), Vector2.ZERO, 0.38, 46.0 + 70.0 * k, 0.0, WAVE)
	for i in int(2 + 4 * k):
		var side := -1.0 if i % 2 == 0 else 1.0
		_add(pos + Vector2(side * 3, -1), Vector2(side * _rng.randf_range(40, 140) * k, -_rng.randf_range(8, 35) * k), _rng.randf_range(0.35, 0.7), 2.5, 7.0 * k)
	if k > 0.7:
		for i in 2:
			_add(pos + Vector2(_rng.randf_range(-8, 8), -4), Vector2(_rng.randf_range(-50, 50), -_rng.randf_range(80, 130)), 2.2, 3.0, 0.0, 1)

func skid(pos: Vector2, dir: float) -> void:
	for i in 3:
		_add(pos + Vector2(dir * 4, -1), Vector2(dir * _rng.randf_range(40, 110), -_rng.randf_range(5, 30)), _rng.randf_range(0.3, 0.5), 2.0, 6.0)

## a fading copy of a sprite frame, for the dash trail
func ghost(tex: Texture2D, pos: Vector2, flip: bool, scl: Vector2, off: Vector2) -> void:
	_ghosts.append([tex, pos, flip, scl, off, 0.28])
	if _ghosts.size() > 24:
		_ghosts.pop_front()
	for i in 2:
		_add(pos + Vector2(_rng.randf_range(-6, 6), -_rng.randf_range(10, 40)), Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-10, 10)), 0.35, 1.6, 2.0)

## A page torn loose behind the dash.
func page(pos: Vector2, dir: float) -> void:
	_add(pos + Vector2(0, -_rng.randf_range(10, 40)), Vector2(-dir * _rng.randf_range(40, 90), -_rng.randf_range(10, 50)), _rng.randf_range(0.9, 1.4), 3.0, 0.0, 1)

## A seal giving way: a spray of pale scraps over its height.
func scatter(pos: Vector2, height: float, n: int) -> void:
	for i in n:
		_add(pos + Vector2(_rng.randf_range(-14, 14), -_rng.randf_range(0, height)), Vector2(_rng.randf_range(-140, 140), -_rng.randf_range(20, 160)), _rng.randf_range(1.4, 2.4), 3.0, 0.0, 1)

## Bright streaks thrown along `dir` (zero: every way) that arc down and die.
func sparks(pos: Vector2, dir: Vector2, n: int, colour := GOLD, speed := 260.0) -> void:
	for i in n:
		var a := _rng.randf() * TAU if dir == Vector2.ZERO else dir.angle() + _rng.randf_range(-0.7, 0.7)
		_add(pos, Vector2(cos(a), sin(a)) * speed * _rng.randf_range(0.35, 1.0), _rng.randf_range(0.25, 0.6), _rng.randf_range(1.8, 3.2), 0.0, SPARK, colour)

## Chips of stone flying out of an area and falling.
func shards(area: Rect2, n: int, colour: Color, push := Vector2(0, -120)) -> void:
	for i in n:
		var at := area.position + area.size * Vector2(_rng.randf(), _rng.randf())
		_add(at, push + Vector2(_rng.randf_range(-150, 150), _rng.randf_range(-130, 60)), _rng.randf_range(0.7, 1.4), _rng.randf_range(2.5, 7.0), 0.0, SHARD, colour.darkened(_rng.randf_range(0.0, 0.35)))

## Letters loosened from a page, rising and fading.
func letters(pos: Vector2, n: int, colour := GOLD, spread := 30.0) -> void:
	for i in n:
		_add(pos + Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread) * 0.5), Vector2(_rng.randf_range(-26, 26), -_rng.randf_range(24, 70)), _rng.randf_range(1.1, 2.2), _rng.randf_range(13, 21), 0.0, LETTER, colour)

## Motes of light floating up.
func motes(pos: Vector2, n: int, colour := GOLD, spread := 16.0) -> void:
	for i in n:
		_add(pos + Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread)), Vector2(_rng.randf_range(-18, 18), -_rng.randf_range(16, 60)), _rng.randf_range(0.8, 1.8), _rng.randf_range(4.5, 9.0), 0.0, MOTE, colour)

## A drop of ink, long while it flies.
func drop(pos: Vector2, vel: Vector2, colour: Color) -> void:
	_add(pos, vel, _rng.randf_range(0.3, 0.6), _rng.randf_range(1.2, 2.8), 0.0, DROP, colour)

## A ring opening out to `radius`; flattened when it runs along a floor.
func ring(pos: Vector2, radius: float, colour := GOLD, flat := false, life := 0.45) -> void:
	_add(pos, Vector2.ZERO, life, 4.0, radius, RING, colour)
	_p[-1][7] = 0.22 if flat else 1.0

func flash(pos: Vector2, radius: float, colour := GOLD, life := 0.35) -> void:
	_add(pos, Vector2.ZERO, life, radius, 0.0, FLASH, colour)

static var shake_on := true   # the player's settings
static var quality := 2       # 0 plain, 1 middling, 2 everything

## How much of what floats and flies is kept at this quality.
static func share() -> float:
	return [0.35, 0.65, 1.0][quality]

## Marks something as a refinement that shows only from this quality up.
static func finery(what: Node, level: int) -> void:
	what.set_meta("finery", level)
	what.add_to_group("finery")
	what.set("visible", quality >= level)

func shake(px: float) -> void:
	if not shake_on:
		return
	if px >= 2.5 and px > _shake:
		Input.vibrate_handheld(int(10.0 + px * 4.0))      # felt in the hand too, on a phone
	_shake = maxf(_shake, px)

func _shake_camera(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null or (_shake <= 0.0 and _shaken == Vector2.ZERO):
		return
	_shake = maxf(0.0, _shake * exp(-7.0 * delta) - 0.6 * delta)
	if _shake < 0.15:
		_shake = 0.0
	var now := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _shake
	cam.offset += now - _shaken
	_shaken = now

func count() -> int:
	return _p.size()

func _process(delta: float) -> void:
	_shake_camera(delta)
	for g in _ghosts:
		g[5] -= delta
	_ghosts = _ghosts.filter(func(g): return g[5] > 0.0)
	var i := 0
	while i < _p.size():
		var p: Array = _p[i]
		p[2] -= delta
		if p[2] <= 0.0:
			_p.remove_at(i)
			continue
		if p[10]:
			i += 1
			continue
		match p[6]:
			SCRAP:   # falls slowly and sways
				p[1] = p[1].lerp(Vector2(sin(p[2] * 5.0 + p[7]) * 40.0, 35.0), 1.0 - exp(-3.0 * delta))
			SPARK:
				p[1] *= exp(-2.5 * delta)
				p[1].y += 420.0 * delta
			SHARD, DROP:
				p[1].y += 760.0 * delta
			LETTER, MOTE:
				p[1].x = lerpf(p[1].x, sin(p[2] * 2.6 + p[7]) * 22.0, 1.0 - exp(-2.0 * delta))
			PUFF:
				p[1] *= exp(-5.0 * delta)
				p[1].y -= 6.0 * delta
		p[0] += p[1] * delta
		if p[1].y > 0.0 and p[0].y >= p[9]:
			_land_piece(p)
		i += 1
	queue_redraw()

func _draw() -> void:
	for g in _ghosts:
		var tex: Texture2D = g[0]
		var s: Vector2 = g[3]
		var size := tex.get_size() * s
		var pos: Vector2 = g[1] + (g[4] - tex.get_size() * 0.5) * s
		draw_set_transform(Vector2.ZERO)
		var rect := Rect2(pos, size)
		if g[2]:
			rect = Rect2(Vector2(pos.x + size.x, pos.y), Vector2(-size.x, size.y))
		# tinted as ink, after the story's ink and pages, so it reads against the warm library
		draw_texture_rect(tex, rect, false, INK * Color(1, 1, 1, g[5] / 0.28 * 0.6))
	for p in _p:
		var t: float = p[2] / p[3]   # 1 -> 0
		if p[6] >= SPARK:
			_draw_bright(p, t)
		elif p[6] == SCRAP:
			var ang: float = p[7] + p[2] * 4.0 if not p[10] else 0.12 * signf(p[7])
			var c := PAPER * Color(1, 1, 1, minf(1.0, t * 3.0) * 0.8)
			var flat := 0.25 + 0.75 * absf(sin(p[2] * 6.0)) if not p[10] else 0.35
			draw_set_transform(p[0], ang, Vector2(1.0, flat))
			Painted.mid(self, Painted.of(Painted.FX, "scrap"), Vector2.ZERO, 15.0, c)
			draw_set_transform(Vector2.ZERO)
		else:
			var tall: float = (p[4] + p[5] * (1.0 - t)) * 3.4
			Painted.frame(self, Painted.of(Painted.FX, "dust"), int((1.0 - t) * 6.0), 6, p[0] - Vector2(0, tall * 0.3), tall, Color(1, 1, 1, 0.75))

func _draw_bright(p: Array, t: float) -> void:
	var at: Vector2 = p[0]
	var col: Color = p[8]
	match p[6]:
		SPARK:
			var tail: Vector2 = p[1] * 0.05
			draw_line(at - tail, at, Color(col, t), p[4] * t + 0.4)
			Painted.mid(self, Painted.of(Painted.FX, "spark"), at, p[4] * 5.0 * t, Color(col.lightened(0.3), t))
		SHARD:
			var a: float = p[7] * (p[3] - p[2]) * 1.5 if not p[10] else 0.0
			var x := Vector2(cos(a), sin(a)) * float(p[4])
			var y := Vector2(-x.y, x.x) * 0.6
			draw_colored_polygon(PackedVector2Array([at - x, at + y, at + x * 0.8, at - y * 0.9]), Color(col, minf(1.0, t * 2.5)))
		LETTER:   # a fleck of a page, turning as it rises (no letters: the player asked for none)
			var a: float = p[7] * (p[3] - p[2]) * 2.0
			var x := Vector2(cos(a), sin(a)) * float(p[4]) * 0.28
			var y := Vector2(-x.y, x.x) * 0.7
			SoftGlow.paint(self, at, p[4] * 1.4, Color(col, sin(t * PI) * 0.35))
			draw_colored_polygon(PackedVector2Array([at - x - y, at + x - y, at + x + y, at - x + y]), Color(col.lightened(0.3), sin(t * PI) * 0.9))
		MOTE:
			SoftGlow.paint(self, at, p[4] * 2.2, Color(col, sin(t * PI) * 0.8))
			Painted.mid(self, Painted.of(Painted.FX, "star"), at, p[4] * 1.9, Color(col.lightened(0.5), sin(t * PI)))
		DROP when p[10]:   # a small stain, spread flat
			draw_set_transform(at, 0.0, Vector2(1.0, 0.28))
			draw_circle(Vector2.ZERO, p[4] * (2.4 - 0.8 * t), Color(col, t * 0.85))
			draw_set_transform(Vector2.ZERO)
		DROP:
			draw_line(at - (p[1] as Vector2).limit_length(220.0) * 0.022, at, Color(col, minf(1.0, t * 2.0)), p[4])
			draw_circle(at, p[4] * 0.62, Color(col, minf(1.0, t * 2.0)))
		RING:
			var r: float = lerpf(p[4], p[5], 1.0 - t * t)
			draw_set_transform(at, 0.0, Vector2(1.0, p[7]))
			draw_arc(Vector2.ZERO, r, 0, TAU, 36, Color(col, t * 0.8), 1.5 + 4.0 * t)
			draw_set_transform(Vector2.ZERO)
			if p[7] == 1.0 and p[5] >= 60.0:      # something was put right: the painted burst
				Painted.frame(self, Painted.of(Painted.FX, "burst"), int((1.0 - t) * 6.0), 6, at, p[5] * 1.3, Color(col.lightened(0.4), 1.0))
		WAVE:
			var tall: float = p[4] * 0.42
			Painted.frame(self, Painted.of(Painted.FX, "land"), int((1.0 - t) * 6.0), 6, at - Vector2(0, tall * 0.38), tall, Color(1, 1, 1, 0.8 * minf(1.0, t * 3.0)))
		FLASH:
			SoftGlow.paint(self, at, p[4] * (1.15 - 0.15 * t), Color(col, t * t * 0.9))
