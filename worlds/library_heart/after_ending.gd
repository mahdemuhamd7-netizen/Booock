class_name AfterEnding
extends Node2D
## The great hall after the seed of ink is planted: threads of ink from the index to the wings and trees with leaves of paper;
## or the index and the galleries in golden chains; or the whiteness come through the walls. Which it is, the last book's save knows.

const AIR := [Color(1.08, 1.0, 0.88), Color(0.9, 0.95, 1.06), Color(1.16, 1.18, 1.22)]
var which := 1
var _t := 0.0

static func chosen() -> int:
	return clampi(int(ProgressManager.book(&"wing6_book3").events.get("ending", 0)), 0, 3)

## how the light of the hall is changed
static func air() -> Color:
	var n := chosen()
	return AIR[n - 1] if n > 0 else Color.WHITE

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self, 1400.0, Vector2(LibraryHeart.CENTER_X, 0.0)):
		queue_redraw()

func _draw() -> void:
	[_threads, _chains, _white][which - 1].call()

func _threads() -> void:
	var c := LibraryHeart.CENTER_X
	for s: float in [-1.0, 1.0]:
		for k in 2:
			Painted.stand(self, Painted.of(InkSeed.ART, "tree%d" % k), Vector2(c + s * (330.0 + k * 520.0), LibraryHeart.FLOOR_Y + 4), 300.0 - k * 50.0, Color.WHITE, s < 0)
	for k in 6:                                       # one for each wing
		var s := -1.0 if k % 2 else 1.0
		var to := Vector2(c + s * 1190.0, LibraryHeart.LEVELS[k / 2] - 130.0)
		var line := PackedVector2Array()
		for i in 33:
			var u := i / 32.0
			line.append(Vector2(c, 260).lerp(to, u) + Vector2(0, sin(u * PI) * (70.0 + 9.0 * sin(_t * 0.8 + k)) + 8.0 * sin(u * 12.0 + _t + k)))
		draw_polyline(line, Color(0.98, 0.78, 0.36, 0.9), 4.0, true)
		var run := fmod(_t * 0.1 + k * 0.17, 1.0) * 32.0
		SoftGlow.paint(self, line[int(run)].lerp(line[mini(int(run) + 1, 32)], fmod(run, 1.0)), 56.0, Color(1.0, 0.86, 0.5, 0.9))
		SoftGlow.paint(self, to, 110.0, Color(1.0, 0.8, 0.45, 0.6))

func _chains() -> void:
	var c := LibraryHeart.CENTER_X
	for k in 6:
		var s := -1.0 if k % 2 else 1.0
		_chain(Vector2(c + s * 60.0, 250.0 + (k / 2) * 110.0), Vector2(c + s * 1190.0, LibraryHeart.LEVELS[k / 2] - 130.0), 110.0)
	for s: float in [-1.0, 1.0]:
		_chain(Vector2(c - s * 170.0, 270), Vector2(c + s * 170.0, 560), 12.0)
	Painted.mid(self, Painted.of(InkSeed.ART, "seal"), Vector2(c, 418), 130.0)

func _chain(a: Vector2, b: Vector2, sag: float) -> void:
	var n := int(a.distance_to(b) / 17.0)
	for i in n:
		var u := i / float(n)
		var p := a.lerp(b, u) + Vector2(0, sin(u * PI) * sag)
		if i % 2:
			draw_arc(p, 9.0, 0, TAU, 12, Color(0.8, 0.6, 0.3), 4.0, true)
		else:
			draw_line(p - (b - a).normalized() * 9.0, p + (b - a).normalized() * 9.0, Color(0.96, 0.78, 0.42), 5.0, true)

func _white() -> void:
	var c := LibraryHeart.CENTER_X
	for k in 9:                                       # bare paper where the wall was
		var p := Vector2(c + sin(k * 2.4) * 1040.0, -760.0 + k * 150.0)
		if absf(p.x - c) < 260.0 and p.y > 0.0:
			p.x += 420.0
		var torn := PackedVector2Array()
		for i in 64:
			var a := i * TAU / 64.0
			torn.append(p + Vector2(cos(a) * 1.35, sin(a)) * (95.0 + 22.0 * sin(k * 3.1)) * (1.0 + 0.15 * sin(a * 3.0 + k) + 0.08 * sin(a * 7.0 + k * 2.0 + _t * 0.3) + 0.025 * sin(a * 23.0)))
		draw_colored_polygon(torn, Color(0.97, 0.96, 0.93, 0.93))
		torn.append(torn[0])
		draw_polyline(torn, Color(0.5, 0.45, 0.42), 4.0, true)
	for k in 26:                                      # pages going up and out
		var u := fmod(_t * (0.03 + 0.008 * (k % 5)) + k * 0.137, 1.0)
		var p := Vector2(c + sin(k * 7.7) * 1100.0 + sin(_t * 0.7 + k) * 30.0, 600.0 - u * 1500.0)
		draw_set_transform(p, sin(_t + k) * 0.7)
		draw_rect(Rect2(-11, -15, 22, 30), Color(0.97, 0.95, 0.9, sin(u * PI)))
		draw_line(Vector2(-7, -6), Vector2(7, -6), Color(0.4, 0.4, 0.5, 0.6 * sin(u * PI)), 1.5)
	draw_set_transform(Vector2.ZERO)
