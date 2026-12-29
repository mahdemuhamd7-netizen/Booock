extends SideRoom
## A round window of three discs, red, green and blue, laid one on another, each clear in some of its sectors. Every
## lever turns some of them at once, and the light through them all is to come out as the window asked for
## (tools/find_rose.py). In the hidden room only the shadow is shown: the colours that do not pass.

const CREAM := Sleepers.PALE
const INK := Sleepers.INK
@export var sectors := 8
@export var discs: Array = []                 ## by colour: the sectors that are clear
@export var levers: Array = []                ## each: how far it turns every disc
@export var asked: Array = []                 ## how far each is to be turned
@export var shadow := false
var turned: Array[int] = [0, 0, 0]
var _seen: Array[float] = [0.0, 0.0, 0.0]
var _spots: Array[Interactable] = []

func _build() -> void:
	gaze = 90.0
	guide("rose_shadow" if shadow else "rose", 120.0)
	spot(Vector2(210, 0), "ابدأ من جديد", again, 34.0)
	for i in levers.size():
		_spots.append(spot(Vector2(420 + i * 170, 0), "أدر الأقراص", func(): pull(i), 44.0))
	if is_solved():
		turned.assign(asked)
		_seen.assign(asked)

func again() -> void:
	if not is_solved():
		Sound.play(&"shuffle", global_position + Vector2(640, -200))
		turned.fill(0)

func pull(i: int) -> void:
	if is_solved():
		return
	for k in 3:
		turned[k] = posmod(turned[k] + levers[i][k], sectors)
	Sound.play(&"lever", _spots[i].global_position, 0.05)
	if range(sectors).all(func(s): return through(s, turned) == through(s, asked)):
		solve()

## the colours that pass one sector
func through(s: int, by: Array) -> int:
	var l := 0
	for k in 3:
		if posmod(s - by[k], sectors) in discs[k]:
			l |= 1 << k
	return l

func _tick(delta: float) -> void:
	for k in 3:
		var way := wrapf(turned[k] - _seen[k], -sectors * 0.5, sectors * 0.5)
		_seen[k] = fposmod(_seen[k] + clampf(way, -delta * 7.0, delta * 7.0), sectors)
	for i in _spots:
		i.enabled = not is_solved()

func _paint() -> void:
	var o := Vector2(600, -300)
	SoftGlow.paint(self, o, 260.0, Color(0.8, 1.0, 0.95, 0.2 + 0.3 * joined))
	_window(o, 122.0, func(s): return through(s, turned))
	var q := Vector2(960, -300)
	_window(q, 78.0, func(s): return through(s, asked) ^ (7 if shadow else 0), shadow)
	draw_line(o + Vector2(140, 0), q - Vector2(94, 0), Color(CREAM, 0.35), 2.0)
	for k in 3:                                   # the discs one by one
		var c := Vector2(300, -430 + k * 108)
		draw_circle(c, 46.0, Color(0.08, 0.13, 0.16))
		for s: int in discs[k]:
			_sector(c, 43.0, s + _seen[k], GlassHall.LIGHTS[1 << k])
		draw_arc(c, 46.0, 0, TAU, 40, Color(0.7, 0.8, 0.8), 3.0, true)
		Sleepers.mark(self, k, c + Vector2(-64, 0), 8.0, 1.0, GlassHall.LIGHTS[1 << k])
	for i in levers.size():
		var p := _spots[i].position
		SoftGlow.paint(self, p + Vector2(0, -36), 60.0, Color(1.0, 0.95, 0.8, 0.6 if _spots[i].highlighted else 0.0))
		Painted.stand(self, Painted.of(GlassKingdom.ART, "crank"), p + Vector2(0, 2), 66.0)
		var has := range(3).filter(func(k): return levers[i][k] != 0)
		draw_rect(Rect2(p + Vector2(-54, -138), Vector2(108, 56)), Color(CREAM, 0.95))
		draw_rect(Rect2(p + Vector2(-54, -138), Vector2(108, 56)), INK, false, 2.0)
		for j in has.size():                      # which discs it turns, which way, and how far
			var c := p + Vector2((j - (has.size() - 1) * 0.5) * 34.0, -122)
			var by: int = levers[i][has[j]]
			Sleepers.mark(self, has[j], c, 7.0, 1.0, GlassHall.LIGHTS[1 << has[j]].darkened(0.08))
			for n in absi(by):
				var a := c + Vector2((n - (absi(by) - 1) * 0.5) * 11.0, 24)
				var d := 5.0 * signf(by)
				draw_colored_polygon(PackedVector2Array([a + Vector2(-d, -7), a + Vector2(d, 0), a + Vector2(-d, 7)]), INK)
	Painted.slab(self, Rect2(206, -46, 8, 46), Color(0.5, 0.64, 0.66))
	draw_arc(Vector2(210, -56), 9.0, 0.6, TAU, 16, CREAM, 3.5, true)
	if pages > 0:
		sheet(Vector2(length - 110.0, -110))

func _sector(c: Vector2, r: float, s: float, col: Color) -> void:
	var pts := PackedVector2Array([c])
	for k in 7:
		pts.append(c + Vector2.from_angle((s + k / 6.0) * TAU / sectors - PI / 2) * r)
	draw_colored_polygon(pts, col)

func _window(c: Vector2, r: float, by: Callable, dark := false) -> void:
	draw_circle(c, r + 12, INK)
	draw_circle(c, r + 9, Color(0.72, 0.82, 0.8) if not dark else Color(0.34, 0.38, 0.42))
	draw_circle(c, r, Color(0.06, 0.1, 0.13))
	for s in sectors:
		var l: int = by.call(s)
		if l > 0:
			_sector(c, r, s, GlassHall.LIGHTS[l].darkened(0.3) if dark else GlassHall.LIGHTS[l])
	for s in sectors:                             # leaded, and each colour told by its marks too
		var way := Vector2.from_angle(s * TAU / sectors - PI / 2)
		draw_line(c, c + way * r, INK, 3.0)
		var l: int = by.call(s)
		var m := c + Vector2.from_angle((s + 0.5) * TAU / sectors - PI / 2) * r * 0.76
		var has := range(3).filter(func(k): return l >> k & 1)
		for j in has.size():
			Sleepers.mark(self, has[j], m + Vector2((j - (has.size() - 1) * 0.5) * 11.0, 0) * (r / 122.0), 4.5 * maxf(0.8, r / 122.0), 1.0, INK)
	draw_circle(c, r * 0.13, Color(0.72, 0.82, 0.8))
	draw_arc(c, r * 0.13, 0, TAU, 20, INK, 2.0, true)
