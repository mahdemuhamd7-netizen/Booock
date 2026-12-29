class_name Sleepers
extends RefCounted
## The houses of a street and how long each stays awake, counted in noises, not in seconds. A noise wakes those it
## reaches for as many noises as they have candles, and every other waking house burns one candle less. A house
## startled out of its sleep may wake another. tools/find_sleeping_street.cpp counts by this same rule.

const HUES := [Color(0.93, 0.6, 0.2), Color(0.18, 0.6, 0.62), Color(0.84, 0.34, 0.42), Color(0.52, 0.4, 0.76), Color(0.4, 0.6, 0.26)]
const INK := Color(0.2, 0.14, 0.16)
const PALE := Color(0.98, 0.94, 0.85)

var most: Array[int] = []
var shout: Array = []            ## by house: those it wakes when it is startled
var lit: Array[int] = []         ## candles burning; none, and it sleeps

func _init(candles: Array, shouts := {}) -> void:
	for h in candles.size():
		most.append(int(candles[h]))
		shout.append(shouts.get(h, []))
		lit.append(0)

func awake(h: int) -> bool:
	return lit[h] > 0

func noise(whom: Array) -> void:
	var todo := whom.duplicate()
	var woken := []
	while not todo.is_empty():
		var h: int = todo.pop_back()
		if h in woken:
			continue
		woken.append(h)
		if not awake(h):
			todo.append_array(shout[h])
	for h in lit.size():
		lit[h] = most[h] if h in woken else maxi(0, lit[h] - 1)

func hush(whom: Array) -> void:
	for h: int in whom:
		lit[h] = 0

func rest() -> void:
	lit.fill(0)

## a house's own mark: told by its shape as well as its colour
static func mark(c: CanvasItem, h: int, at: Vector2, r: float, strong := 1.0, hue := Color.TRANSPARENT) -> void:
	var pts := PackedVector2Array()
	match h:
		0:
			for i in 20:
				pts.append(at + Vector2.from_angle(i * TAU / 20) * r)
		1: pts = [at + Vector2(0, -r * 1.1), at + Vector2(r * 1.1, r * 0.85), at + Vector2(-r * 1.1, r * 0.85)]
		2: pts = [at + Vector2(-r, -r) * 0.88, at + Vector2(r, -r) * 0.88, at + Vector2(r, r) * 0.88, at + Vector2(-r, r) * 0.88]
		3: pts = [at + Vector2(0, -r * 1.25), at + Vector2(r, 0), at + Vector2(0, r * 1.25), at + Vector2(-r, 0)]
		_:
			for i in 10:
				pts.append(at + Vector2.from_angle(-PI / 2 + i * TAU / 10) * (r * 1.25 if i % 2 == 0 else r * 0.6))
	c.draw_colored_polygon(pts, Color(hue if hue.a > 0.0 else HUES[h], strong))
	pts.append(pts[0])
	c.draw_polyline(pts, Color(INK, strong), maxf(1.5, r * 0.2), true)

## the marks of all of `whom` side by side
static func marks(c: CanvasItem, whom: Array, at: Vector2, r: float) -> void:
	c.draw_rect(Rect2(at - Vector2(whom.size() * r * 1.35 + 3, r * 1.6), Vector2(whom.size() * r * 2.7 + 6, r * 3.2)), Color(PALE, 0.94))
	c.draw_rect(Rect2(at - Vector2(whom.size() * r * 1.35 + 3, r * 1.6), Vector2(whom.size() * r * 2.7 + 6, r * 3.2)), INK, false, 1.5)
	for i in whom.size():
		mark(c, whom[i], at + Vector2((i - (whom.size() - 1) * 0.5) * r * 2.7, 0), r)

## the row of houses, asleep or awake, each over its candles
func paint(c: CanvasItem, middle: Vector2, t: float) -> void:
	var n := most.size()
	for h in n:
		var at := middle + Vector2((h - (n - 1) * 0.5) * 112.0, 0)
		var up := awake(h)
		if up:
			SoftGlow.paint(c, at + Vector2(0, -36), 74.0, Color(1.0, 0.85, 0.5, 0.55))
		Painted.stand(c, Painted.of(SleepingCity.ART, "awake" if up else "asleep"), at, 78.0 + (0.0 if up else 2.0 * sin(t * 1.4 + h)), Color.WHITE.lerp(HUES[h].lightened(0.35), 0.45))
		mark(c, h, at + Vector2(0, -62), 8.0)
		c.draw_rect(Rect2(at.x - 36, at.y + 3, 72, 26), Color(PALE, 0.94))
		c.draw_rect(Rect2(at.x - 36, at.y + 3, 72, 26), INK, false, 1.5)
		for k in most[h]:
			var p := at + Vector2((k - (most[h] - 1) * 0.5) * 19.0, 27)
			c.draw_rect(Rect2(p.x - 3.5, p.y - 11, 7, 11), HUES[h])
			c.draw_rect(Rect2(p.x - 3.5, p.y - 11, 7, 11), INK, false, 1.2)
			if k < lit[h]:
				c.draw_circle(p + Vector2(0, -16 + sin(t * 9.0 + k)), 4.2, Color(1.0, 0.62, 0.14))
				c.draw_circle(p + Vector2(0, -15), 2.0, Color(1.0, 0.95, 0.7))
		if not shout[h].is_empty():             # whom it startles awake
			var q := at + Vector2(0, 41)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-26, -4), q + Vector2(-14, -10), q + Vector2(-14, 10), q + Vector2(-26, 4)]), INK)
			marks(c, shout[h], q + Vector2(8, 0), 6.0)
