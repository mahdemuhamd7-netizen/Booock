extends SideRoom
## Shards of the earlier books that give no single answer. Each is touched into one of three pans, and the next, and out again.
## The pans are to weigh the same, with every shard in one, and no two that gainsay each other in the same (tools/find_shards.py).

const INK := Color(0.05, 0.06, 0.13)
const PANS := [Color(0.95, 0.72, 0.3), Color(0.45, 0.72, 0.95), Color(0.9, 0.45, 0.5)]
@export var weights: PackedInt32Array = []
@export var against: PackedStringArray = []      ## pairs, "03"
@export var answer: PackedInt32Array = []        ## the pan of each: how it is shown once it is settled
var lies: Array[int] = []                         ## the pan of each shard, or -1
var _spots: Array[Interactable] = []
var _tilt: Array[float] = [0.0, 0.0, 0.0]

func _build() -> void:
	gaze = 90.0
	guide("shard_scale", 120.0)
	spot(Vector2(230, 0), "ابدأ من جديد", again, 36.0)
	for i in weights.size():
		lies.append(answer[i] if is_solved() else -1)
		_spots.append(spot(Vector2(shard_x(i), 0), "انقل الشذرة", func(): touch(i), 44.0))

func shard_x(i: int) -> float:
	return 710.0 + (i - (weights.size() - 1) * 0.5) * 98.0

func again() -> void:
	if not is_solved():
		Sound.play(&"shuffle", global_position + Vector2(230, -40))
		lies.fill(-1)

func touch(i: int) -> void:
	if is_solved():
		return
	lies[i] = -1 if lies[i] == 2 else lies[i] + 1
	Sound.play(&"tap", _spots[i].global_position, 0.1)
	if settled():
		solve()

func weight(pan: int) -> int:
	var n := 0
	for i in lies.size():
		n += weights[i] if lies[i] == pan else 0
	return n

func clash(pair: String) -> bool:
	return lies[int(pair[0])] >= 0 and lies[int(pair[0])] == lies[int(pair[1])]

func settled() -> bool:
	return not -1 in lies and weight(0) == weight(1) and weight(1) == weight(2) and not Array(against).any(clash)

func _tick(delta: float) -> void:
	for p in 3:
		_tilt[p] = lerpf(_tilt[p], (weight(p) - (weight(0) + weight(1) + weight(2)) / 3.0) * 4.0, minf(1.0, delta * 5.0))
	for s in _spots:
		s.enabled = not is_solved()

func _paint() -> void:
	var top := Vector2(710, -470)
	SoftGlow.paint(self, top + Vector2(0, 90), 340.0, Color(1.0, 0.86, 0.5, 0.12 + 0.3 * joined))
	Painted.slab(self, Rect2(top.x - 330, top.y, 660, 10), Color(0.62, 0.46, 0.24))
	for p in 3:
		var c := Vector2(710 + (p - 1) * 300.0, -330 + clampf(_tilt[p], -50, 50))
		for s: float in [-1.0, 1.0]:
			draw_line(Vector2(c.x, top.y + 8), c + Vector2(84 * s, 0), Color(0.75, 0.6, 0.35), 2.5, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-96, 0), c + Vector2(96, 0), c + Vector2(66, 24), c + Vector2(-66, 24)]), PANS[p])
		draw_polyline(PackedVector2Array([c + Vector2(-96, 0), c + Vector2(96, 0), c + Vector2(66, 24), c + Vector2(-66, 24), c + Vector2(-96, 0)]), INK, 2.5, true)
		var here := range(lies.size()).filter(func(i): return lies[i] == p)
		for k in here.size():
			_shard(here[k], c + Vector2((k - (here.size() - 1) * 0.5) * 40.0, -27), 0.62)
	for pair in against:                              # those that gainsay each other
		var a := Vector2(shard_x(int(pair[0])), -138)
		var b := Vector2(shard_x(int(pair[1])), -138)
		var line := PackedVector2Array()
		for j in 17:
			line.append(a.lerp(b, j / 16.0) + Vector2(0, -(16.0 + absf(b.x - a.x) * 0.13) * sin(PI * j / 16.0)))
		draw_polyline(line, Color(1.0, 0.25, 0.2) if clash(pair) else Color(0.85, 0.4, 0.4, 0.6), 4.0 if clash(pair) else 2.0, true)
	for i in weights.size():
		var p := Vector2(shard_x(i), -96)
		if _spots[i].highlighted:
			SoftGlow.paint(self, p, 74.0, Color(0.95, 0.72, 0.25, 0.8))
		if lies[i] >= 0:
			draw_arc(p, 41.0, 0, TAU, 32, PANS[lies[i]], 5.0, true)
			draw_line(p + Vector2(0, 44), Vector2(p.x, -8), PANS[lies[i]], 3.0, true)
		_shard(i, p, 1.0)
	Painted.slab(self, Rect2(226, -46, 8, 46), Color(0.42, 0.36, 0.3))
	draw_arc(Vector2(230, -56), 9.0, 0.6, TAU, 16, SeedRoom.GOLD_INK, 3.5, true)
	if pages > 0:
		sheet(Vector2(length - 110.0, -110))

## its weight is the marks on it: a long one is five
func _shard(i: int, p: Vector2, k: float) -> void:
	Painted.mid(self, Painted.of(InkSeed.ART, "shard%d" % (i % 3)), p, 72.0 * k)
	if k < 1.0:
		return
	var n := weights[i]
	for f in n / 5:
		draw_line(p + Vector2(-17, 13 - f * 8), p + Vector2(17, 13 - f * 8), INK, 4.0)
	for d in n % 5:
		draw_circle(p + Vector2((d - (n % 5 - 1) * 0.5) * 10.0, -14), 3.6, INK)
