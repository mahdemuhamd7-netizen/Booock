extends SideRoom
## Book 4's secret room. One cord wakes three shadows of his, a second, three and six behind him, and four
## stones want standing on at once. The bars hold him and let them by, so they walk ahead of him by as long as
## he leans there.

const STONES := [340.0, 620.0, 1000.0, 1220.0]
const BAR := 760.0
const LATE := [1.0, 3.0, 6.0]
var stones: Array[ShadowPlate] = []

func _build() -> void:
	var town := world as LivingShadow
	guide("three", 120.0)
	var lamps: Array[ShadowLamp] = []
	for k in 3:
		var l := ShadowLamp.new(Vector2(330.0 + k * 170.0, 0), LATE[k], 1600.0)
		l.hung = true
		l.whose = town.twin(k)
		add_child(l)
		lamps.append(l)
	add_child(LampCord.new(Vector2(190, 0), lamps[0], false, [lamps[1], lamps[2]]))
	for x: float in STONES:
		var s := ShadowPlate.new(Vector2(x, 0))
		add_child(s)
		stones.append(s)
	var bars := Barrier.new(Rect2(BAR, -220, 16, 220), Barrier.Look.BARS, LivingShadow.HIS)
	bars.open = is_solved()
	add_child(bars)
	add_child(Barrier.new(Rect2(1256, -220, 12, 220), Barrier.Look.SHADOW_DOOR, LivingShadow.SHADES))
	set_meta("bars", bars)

func _tick(_delta: float) -> void:
	if not is_solved() and _inside and stones.all(func(s): return s.pressed()):
		solve()
	get_meta("bars").open = is_solved()

func _paint() -> void:
	Painted.slab(self, Rect2(BAR - 6, -640, 28, 420), wall.lightened(0.06))
	for s in stones:
		draw_polyline(PackedVector2Array([s.position + Vector2(0, 2), s.position + Vector2(0, 14), Vector2(1370, 14), Vector2(1370, -60)]), Color(LivingShadow.SHADE, 0.85 if s.pressed() or is_solved() else 0.22), 2.5)
	sheet(Vector2(1370, -110))
