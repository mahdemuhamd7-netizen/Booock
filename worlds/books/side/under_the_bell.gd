extends SideRoom
## The way round the street of windows: a long dream over the street that creaks at every step. The great bell of the
## city sounds on its own time, and while it sounds no step is heard. The strip above shows when it will.

const PULSE := [[0.9, 1.1], [1.3, 0.8], [0.6, 1.3], [1.5, 0.7], [0.8, 1.0]]      ## [silence, bell], over and over
const DECK := -150.0
const RUNS := [Vector2(250, 470), Vector2(560, 760), Vector2(850, 1050)]          ## the dream, and the gaps in it
const LEDGE := Vector2(1050, 1140)
const SCALE := 110.0                    ## how far the strip moves in a second
var clock := 0.0
var asleep := true
var _wait := 0.0
var _up := 0.0
var _deck: Array[CollisionShape2D] = []
var _was_air := false
var _bell := AudioStreamPlayer2D.new()

func _build() -> void:
	gaze = 90.0
	guide("under_bell", 130.0)
	for r: Vector2 in RUNS:
		_deck.append(box(_body(), Rect2(r.x, DECK, r.y - r.x, 12), true))
	box(_body(), Rect2(170, DECK, 80, 12), true)
	box(_body(), Rect2(185, DECK * 0.5, 60, 10), true)
	box(_body(), Rect2(LEDGE.x, DECK, LEDGE.y - LEDGE.x, -DECK))
	_bell.stream = load("res://audio/sfx/bell_a.wav")
	_bell.pitch_scale = 0.5
	_bell.bus = &"SFX"
	_bell.position = Vector2(640, -400)
	add_child(_bell)

func _body() -> StaticBody2D:
	var b := StaticBody2D.new()
	add_child(b)
	return b

static func around() -> float:
	return PULSE.reduce(func(a, p): return a + p[0] + p[1], 0.0)

static func sounds(t: float) -> bool:
	t = fposmod(t, around())
	for p: Array in PULSE:
		if t < p[0]:
			return false
		t -= p[0]
		if t < p[1]:
			return true
		t -= p[1]
	return false

func on_dream() -> bool:
	return absf(at().y - DECK) < 6.0 and RUNS.any(func(r): return at().x > r.x + 4 and at().x < r.y - 4)

func _wake() -> void:
	asleep = false
	_wait = 1.8
	Sound.play(&"lantern", global_position + at())
	for d in _deck:
		d.set_deferred("disabled", true)

func _tick(delta: float) -> void:
	_up = move_toward(_up, 0.0 if asleep else 1.0, delta * 5.0)
	if not _inside:
		return
	var before := sounds(clock)
	clock += delta
	if sounds(clock) and not before:
		_bell.play()
	if not asleep:
		_wait -= delta
		if _wait <= 0.0:
			asleep = true
			for d in _deck:
				d.set_deferred("disabled", false)
		return
	if is_solved():
		return
	var w := world.wanderer
	if w.is_on_floor():
		if on_dream() and (absf(w.velocity.x) > 40.0 or _was_air) and not sounds(clock) and not sounds(clock - 0.15):
			_wake()
		elif at().x > LEDGE.x + 6 and at().y < DECK * 0.5:
			solve()
	_was_air = not w.is_on_floor()

func _paint() -> void:
	var cam := world.wanderer.get_node("Camera") as Camera2D
	var here := 1.0 - _up
	var hue: Color = Sleepers.HUES[3]
	for r: Vector2 in RUNS:
		var x := r.x
		while x < r.y - 4:
			draw_line(Vector2(x, DECK + 1), Vector2(minf(x + 9, r.y), DECK + 1), Color(hue, 0.8 * _up), 2.5)
			for pass_ in 2:
				draw_circle(Vector2(clampf(x + 8, r.x + 10, r.y - 10), DECK + 10 + 1.5 * sin(_t * 1.6 + x)), 11.0 if pass_ == 0 else 9.0, Color(hue.darkened(0.4) if pass_ == 0 else hue.lerp(Color.WHITE, 0.5), here))
			x += 18.0
		draw_rect(Rect2(r.x, DECK, r.y - r.x, 7), Color(hue.lerp(Color.WHITE, 0.65), here))
		draw_line(Vector2(r.x, DECK), Vector2(r.y, DECK), Color(hue.darkened(0.35), here), 2.0)
	for b: Rect2 in [Rect2(170, DECK, 80, 14), Rect2(185, DECK * 0.5, 60, 10), Rect2(LEDGE.x, DECK, LEDGE.y - LEDGE.x, -DECK)]:
		Painted.slab(self, b, Color(0.56, 0.45, 0.42))
		Painted.edge(self, b.position, b.size.x)
	if not _inside:
		return
	var loud := sounds(clock)
	var c := Vector2(cam.get_screen_center_position().x - global_position.x, -400)
	SoftGlow.paint(self, c, 150.0, Color(1.0, 0.8, 0.45, 0.6 if loud else 0.1))
	draw_set_transform(c + Vector2(0, -90), 0.16 * sin(clock * 13.0) if loud else 0.0)
	Painted.stand(self, Painted.of(SleepingCity.ART, "bell"), Vector2(0, 100), 110.0)
	draw_set_transform(Vector2.ZERO)
	var strip := Rect2(c + Vector2(-300, 24), Vector2(600, 34))
	Painted.slab(self, strip.grow(5), Color(0.36, 0.27, 0.28))
	draw_rect(strip, Sleepers.PALE)
	var t := clock - 1.0                     # what sounds now is under the mark, what is to come is on its right
	var line := strip.position.x + SCALE
	var k := fposmod(t, around())
	var from := t - k
	for n in 2:
		for p: Array in PULSE:
			var a: float = line + (from + p[0] - clock) * SCALE
			var b: float = a + p[1] * SCALE
			a = clampf(a, strip.position.x, strip.end.x)
			b = clampf(b, strip.position.x, strip.end.x)
			if b > a:
				draw_rect(Rect2(a, strip.position.y + 5, b - a, 24), Color(0.92, 0.6, 0.2))
			from += p[0] + p[1]
	draw_line(Vector2(line, strip.position.y - 7), Vector2(line, strip.end.y + 7), Sleepers.INK, 3.5)
