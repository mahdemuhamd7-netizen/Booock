extends Painted
## Far behind the town, moving slower than it (inside a Parallax2D): the night sky, a cold moon, the
## clock towers of the rest of the town and gears hanging in the air where time caught them.

const SKY_TOP := Color(0.02, 0.025, 0.045)
const SKY_LOW := Color(0.085, 0.11, 0.155)
const MOON := Color(0.8, 0.87, 0.95)
const FAR := Color(0.06, 0.075, 0.105)
const FAR_LIT := Color(0.12, 0.15, 0.2)
const BRASS := Color(0.6, 0.5, 0.34)

func _ready() -> void:
	area = Rect2(-1200, -1400, 4200, 2600)
	build()

func paint() -> void:
	# the sky, banded from the dark overhead to a paler line over the roofs
	for k in 26:
		var y := area.position.y + k * 100.0
		rect(Rect2(area.position.x, y, area.size.x, 101), SKY_TOP.lerp(SKY_LOW, clampf((y + 900.0) / 1300.0, 0.0, 1.0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 160:
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(-1400, 200))
		circle(p, rng.randf_range(0.6, 1.5), Color(MOON, rng.randf_range(0.15, 0.5)))
	# the moon, the only light the town has left
	var m := Vector2(900, -420)
	glow(m, 420.0, Color(MOON, 0.08))
	glow(m, 160.0, Color(MOON, 0.18))
	circle(m, 54.0, MOON)
	circle(m + Vector2(14, -10), 9.0, MOON.darkened(0.08))
	circle(m + Vector2(-18, 16), 6.0, MOON.darkened(0.06))
	# the far town: roofs, and clock towers with faces at the same minute
	var x := area.position.x
	while x < area.end.x:
		var w := rng.randf_range(80, 160)
		var top := rng.randf_range(80, 260)
		rect(Rect2(x, top, w, 1200), FAR)
		poly(PackedVector2Array([Vector2(x - 4, top), Vector2(x + w * 0.5, top - rng.randf_range(30, 80)), Vector2(x + w + 4, top)]), FAR)
		x += w
	for t in [[-700.0, -260.0], [-150.0, -420.0], [520.0, -200.0], [1500.0, -520.0], [2200.0, -300.0], [2700.0, -440.0]]:
		var tx: float = t[0]
		var ty: float = t[1]
		rect(Rect2(tx - 50, ty, 100, 1400), FAR)
		rect(Rect2(tx - 50, ty, 6, 1400), FAR_LIT.darkened(0.3))
		poly(PackedVector2Array([Vector2(tx - 62, ty), Vector2(tx, ty - 140), Vector2(tx + 62, ty)]), FAR)
		clock(Vector2(tx, ty + 70), 34.0, FAR_LIT, FAR.darkened(0.3), 11, 55)
	# gears held in the air over the town
	for g in [[Vector2(-300, -620), 70.0], [Vector2(300, -760), 40.0], [Vector2(1250, -720), 90.0], [Vector2(1900, -820), 50.0], [Vector2(2450, -640), 64.0]]:
		gear(g[0], g[1], 12, FAR_LIT.lerp(BRASS, 0.2), 0.3)
