class_name ThreeMornings
extends MorrowPlace
## The room of three mornings, where the book's puzzles come together. Three arches stand side by side, and
## each leads to a different morning of the same tomorrow: a still one, one of wind, one of rain. In the
## basin floats a barge, and three things about it are settled today: which ring it is moored to, how many
## stones it carries, how high its sail is. The far door has three bolts, and each bolt's chain hangs where
## it can be reached only from the barge, and only on its own morning. Whatever is changed today changes the
## tomorrow, and all the bolts drawn in the old one shoot back: one decision must serve all three mornings.
## - still: the barge lies at its ring; each stone sinks it a step.
## - wind: it is blown on a ring for every notch of sail its stones do not hold down.
## - rain: the basin stands a step higher, its current carries off a barge without stones, and a raised sail
##   fills and weighs as a stone for each notch.

enum { STILL, WIND, RAIN }
const RINGS := [640.0, 840.0, 1040.0]         # where the barge can lie
const DECK := Vector2(110, 14)
const STEP := 45.0
const FREE := 115.0                           # how high its deck stands over the water, empty
const WATER := 70.0                           # the basin's water, below the bank
const POOL := Vector2(560, 1110)
const POSTS := [Rect2(705, 40, 70, 260), Rect2(905, 40, 70, 260)]
const DOOR_X := 1300.0
const CHAINS := [Vector2(740, -60), Vector2(840, -60), Vector2(840, 20)]
const REACH := [Vector2(62, 62), Vector2(45, 110), Vector2(45, 25)]   # from where each chain's end can be taken
const BEAM := -300.0

var ring := 0
var stones := 0
var sail := 0
var morning := STILL
var drawn := [false, false, false]            # the bolts drawn in this tomorrow
var _barge := StaticBody2D.new()              # static: laid at once between the days
var _deck: CollisionShape2D
var _shown := Vector2(RINGS[0], 0)            # where it is drawn, easing to where it lies
var _chains: Array[Interactable] = []
var _levers: Array[Interactable] = []
var _door: Array[CollisionShape2D] = []
var _open := 0.0

func _build() -> void:
	_deck = CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = DECK
	_deck.shape = sh
	_deck.position = Vector2(0, DECK.y * 0.5)
	_deck.one_way_collision = true
	_barge.add_child(_deck)
	add_child(_barge)
	solids(POSTS)
	_door = solids([Rect2(DOOR_X, -220, 40, 220)])
	for i in 3:
		var k := i
		arch(Vector2(110 + i * 100, 0)).used.connect(func(_by): morning = k; _lay())
		var c := Interactable.new()
		c.prompt = "اسحب السلسلة"
		c.reach = REACH[i].x
		c.reach_up = REACH[i].y
		c.position = CHAINS[i]
		add_child(c)
		c.used.connect(func(_by): _draw_bolt(k))
		_chains.append(c)
	_levers = [choice(Vector2(390, 0), "بدّل الحلقة", func(): ring = (ring + 1) % 3; _changed(&"lever"), 34.0),
		choice(Vector2(460, 0), "حط حجر", func(): stones = (stones + 1) % 3; _changed(&"step_wood"), 34.0),
		choice(Vector2(530, 0), "ارفع الشراع", func(): sail = (sail + 1) % 3; _changed(&"shuffle"), 34.0)]
	guide("mornings", Vector2(24, 0))
	_lay()

## where the barge lies on a morning, and how deep: x its ring (0-2), y how many steps it is sunk
static func lies(m: int, r: int, st: int, sa: int) -> Vector2i:
	match m:
		WIND: return Vector2i(mini(r + maxi(sa - st, 0), 2), st)
		RAIN: return Vector2i(mini(r + (1 if st == 0 else 0), 2), st + sa)
	return Vector2i(r, st)

static func water(m: int) -> float:
	return WATER - (STEP if m == RAIN else 0.0)

static func deck_y(m: int, sunk: int) -> float:
	return water(m) - FREE + STEP * sunk

## whether the chain of a morning can be taken by someone standing on the barge as it lies then
static func reaches(m: int, r: int, st: int, sa: int) -> bool:
	var at_ := lies(m, r, st, sa)
	var y := deck_y(m, at_.y)
	var gap := maxf(absf(RINGS[at_.x] - CHAINS[m].x) - DECK.x * 0.5, 0.0)
	return y < water(m) and gap < REACH[m].x and absf(y - CHAINS[m].y) < REACH[m].y

func _now() -> int:
	return morning if ahead() else STILL      # tonight is as still as the still morning

func _lay() -> void:
	var l := lies(_now(), ring, stones, sail)
	var y := deck_y(_now(), l.y)
	_barge.position = Vector2(RINGS[l.x], y)
	_deck.set_deferred("disabled", y >= water(_now()))     # sunk

func _changed(s: StringName) -> void:
	Sound.play(s, world.wanderer.global_position, 0.08, -4.0)
	_levers[1].prompt = "شيل الأحجار" if stones == 2 else "حط حجر"
	_levers[2].prompt = "نزّل الشراع" if sail == 2 else "ارفع الشراع"
	if drawn.has(true):
		drawn = [false, false, false]
		Sound.play(&"gate", global_position + Vector2(DOOR_X, -100), 0.05, 0.0)
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if fx:
			for c in CHAINS:
				fx.motes(global_position + Vector2(c.x, BEAM), 8, NIGHT, 20.0)
	_lay()

func _draw_bolt(i: int) -> void:
	drawn[i] = true
	Sound.play(&"lever", global_position + CHAINS[i], 0.05)
	Sound.play(&"gate", global_position + Vector2(DOOR_X, -100), 0.05, -6.0)
	if not drawn.has(false):
		solve()

func _turned(_ahead: bool) -> void:
	_lay()
	stand(_door, not is_solved())

func _solved() -> void:
	stand(_door, false)

func _tick(delta: float) -> void:
	for i in 3:
		_chains[i].enabled = ahead() and morning == i and not drawn[i] and not is_solved() and world.wanderer.is_on_floor()
	var l := at()
	if l.x > POOL.x and l.x < POOL.y and l.y > 90.0:
		back_to(Vector2(530, 0) if l.x < 1000.0 or not is_solved() else Vector2(1150, 0))
	_shown = _shown.lerp(_barge.position, minf(delta * 7.0, 1.0))
	_open = move_toward(_open, 1.0 if is_solved() else 0.0, delta)

## the sign of a morning: a level sun, three streaks, three drops
func _sign(p: Vector2, m: int, c: Color) -> void:
	match m:
		STILL:
			draw_arc(p + Vector2(0, 5), 9.0, PI, TAU, 14, c, 2.5)
			draw_line(p + Vector2(-15, 6), p + Vector2(15, 6), c, 2.5)
		WIND:
			for k in 3:
				draw_line(p + Vector2(-13 + k * 3, -7 + k * 7), p + Vector2(8 + k * 3, -7 + k * 7), c, 2.5)
				draw_arc(p + Vector2(8 + k * 3, -10 + k * 7), 3.0, -PI * 0.5, PI * 0.5, 6, c, 2.0)
		RAIN:
			for k in 3:
				draw_line(p + Vector2(-8 + k * 9, -8), p + Vector2(-12 + k * 9, 8), c, 2.5)

func _draw() -> void:
	var m := _now()
	Strata.wall(self, Rect2(0, -440, 1460, 440), Color(0.19, 0.17, 0.23), Strata.Kind.TIMBER)
	# tall windows onto the day: still, wind, or rain
	for k in 5:
		var r := Rect2(600 + k * 170, -270, 70, 190)
		Painted.slab(self, r, Color(0.98, 0.78, 0.55, 0.42) if ahead() else Color(NIGHT, 0.16))
		if ahead() and m == RAIN:
			Painted.slab(self, r, Color(0.3, 0.38, 0.52, 0.55))
		draw_arc(Vector2(r.get_center().x, r.position.y), 35.0, PI, TAU, 14, WOOD, 4.0)
		draw_rect(r, WOOD, false, 4.0)
	# the basin and its water
	Painted.slab(self, Rect2(POOL.x, 0, POOL.y - POOL.x, 300), Color(0.045, 0.05, 0.08))
	for p in POSTS:
		Textures.rect(self, p, STONE.darkened(0.15), 0.4)
		draw_line(p.position, Vector2(p.end.x, p.position.y), DAWN.darkened(0.25), 2.0)
	_draw_barge(m)
	var wy := water(m)
	Painted.slab(self, Rect2(POOL.x, wy, POOL.y - POOL.x, 300 - wy), Color(0.2, 0.34, 0.5, 0.55))
	for k in 12:
		var x := POOL.x + 14.0 + k * 45.0
		var chop := 1.0 if m == STILL else 3.0
		draw_line(Vector2(x, wy + sin(_t * 1.5 + k) * chop), Vector2(x + 30, wy + sin(_t * 1.5 + k + 0.7) * chop), Color(0.62, 0.76, 0.95, 0.55), 1.8)
	# three rings in the back wall of the basin, one of them holding the rope
	for i in 3:
		draw_arc(Vector2(RINGS[i], 24), 9.0, 0, TAU, 14, DAWN if i == ring else Color(0.45, 0.42, 0.46), 3.0)
	draw_line(Vector2(RINGS[ring], 33), _shown + Vector2(0, 12), Color(0.62, 0.52, 0.38), 2.0)
	# the three mornings over their arches, and the three things settled today
	for i in 3:
		var on: bool = ahead() and morning == i
		draw_circle(Vector2(110 + i * 100, -196), 24.0, STONE.darkened(0.2))
		_sign(Vector2(110 + i * 100, -196), i, DAWN if on or not ahead() else Color(DAWN, 0.35))
	_draw_levers()
	# the beam over the basin: a chain for each bolt, with its morning's sign, down to where its ring hangs
	Painted.beam(self, Rect2(560, BEAM - 8, DOOR_X - 520, 10), WOOD.darkened(0.2))
	for i in 3:
		var c: Vector2 = CHAINS[i]
		var x := c.x + (14.0 if i == RAIN else (-14.0 if i == WIND else 0.0))      # two hang side by side
		var live: bool = ahead() and morning == i and not drawn[i]
		var col := Color(0.75, 0.66, 0.5) if live else Color(0.38, 0.36, 0.4)
		var foot := c.y + (18.0 if drawn[i] or is_solved() else 0.0)
		var y := BEAM
		while y < foot - 10.0:
			draw_arc(Vector2(x, y + 5), 4.0, 0, TAU, 8, col, 1.6)
			y += 9.0
		draw_arc(Vector2(x, foot), 8.0, 0, TAU, 14, col, 3.0)
		if live:
			SoftGlow.paint(self, Vector2(x, foot), 60.0 if _chains[i].highlighted else 34.0, Color(DAWN, 0.35))
		_sign(Vector2(x + (24.0 if i == RAIN else -24.0), BEAM + 26), i, col)
	# the door, its three bolts, and their signs
	var h := 220.0 * (1.0 - _open)
	if h > 1.0:
		Painted.beam(self, Rect2(DOOR_X, -220, 40, h), WOOD)
	for i in 3:
		var shot: bool = not (drawn[i] or is_solved())
		var y := -180.0 + i * 60.0
		Painted.slab(self, Rect2(DOOR_X - (34.0 if shot else 62.0), y, 48, 10), Color(0.7, 0.56, 0.34) if shot else Color(0.42, 0.38, 0.34))
		_sign(Vector2(DOOR_X - 84, y + 4), i, Color(DAWN, 0.4) if shot else DAWN)
	# the day's own air
	if ahead() and m == WIND:
		for k in 16:
			var x := fposmod(k * 97.0 + _t * 520.0, 1400.0)
			var y := -260.0 + fmod(k * 61.0, 300.0)
			draw_line(Vector2(x, y), Vector2(x + 60, y + sin(_t * 3.0 + k) * 5.0), Color(0.95, 0.9, 0.8, 0.3), 1.6)
	elif ahead() and m == RAIN:
		for k in 46:
			var x := POOL.x + fposmod(sin(k * 12.9) * 4375.0 - _t * 60.0, POOL.y - POOL.x)
			var y := -290.0 + fposmod(cos(k * 7.3) * 2963.0 + _t * 620.0, 290.0 + wy)
			draw_line(Vector2(x, y), Vector2(x - 3, y + 18), Color(0.66, 0.78, 0.95, 0.4), 1.5)

func _draw_barge(m: int) -> void:
	var o := _shown
	var hw := DECK.x * 0.5
	# the hull, deep enough that its sinking shows, with a mark at every step
	Painted.cut(self, PackedVector2Array([o + Vector2(-hw, 0), o + Vector2(hw, 0), o + Vector2(hw - 12, FREE + 14), o + Vector2(-hw + 12, FREE + 14)]), WOOD.lightened(0.04))
	for k in 3:
		var y := FREE - STEP * k
		draw_line(o + Vector2(-hw + 6, y), o + Vector2(hw - 6, y), WOOD.darkened(0.35), 2.0)
	Painted.beam(self, Rect2(o + Vector2(-hw - 2, 0), Vector2(DECK.x + 4, 8)), WOOD.lightened(0.16))
	for k in stones:
		draw_circle(o + Vector2(-38 + k * 20, -8), 10.0, STONE.lightened(0.12))
		draw_arc(o + Vector2(-38 + k * 20, -8), 10.0, PI, TAU, 10, STONE.lightened(0.3), 1.5)
	# mast and sail: a notch at a time; blown in the wind, heavy with rain
	draw_line(o + Vector2(34, 0), o + Vector2(34, -150), WOOD.darkened(0.2), 5.0)
	for k in 2:
		draw_line(o + Vector2(28, -70 - k * 60), o + Vector2(40, -70 - k * 60), DAWN.darkened(0.3), 2.0)
	var cloth := Color(0.82, 0.74, 0.6)
	if sail == 0:
		Painted.slab(self, Rect2(o + Vector2(30, -34), Vector2(10, 26)), cloth.darkened(0.15))
	else:
		var top := -20.0 - 60.0 * sail
		var belly := 34.0 + sin(_t * 6.0) * 3.0 if m == WIND else 8.0
		var pts := PackedVector2Array([o + Vector2(36, top)])
		for k in 7:
			var u := k / 6.0
			pts.append(o + Vector2(38 + sin(u * PI) * belly + u * 14.0, lerpf(top, -14.0, u)))
		pts.append(o + Vector2(36, -14))
		Painted.cut(self, pts, cloth.darkened(0.3 if m == RAIN else 0.0))
		if m == RAIN:
			# water gathered in its foot
			for k in sail:
				draw_circle(o + Vector2(46, -20 - k * 16), 11.0, Color(0.42, 0.6, 0.82, 0.85))

func _draw_levers() -> void:
	# a winch with three rings, a heap of stones, a rope with its notches: each shows how it stands
	Painted.beam(self, Rect2(384, -50, 12, 50), WOOD.darkened(0.2))
	draw_circle(Vector2(390, -52), 13.0, WOOD.lightened(0.08))
	for k in 3:
		draw_arc(Vector2(374 + k * 16, -82), 5.0, 0, TAU, 10, DAWN if k == ring else STONE, 2.5)
	for k in 2 - stones:
		draw_circle(Vector2(450 + k * 20, -10), 10.0, STONE.lightened(0.12))
	Painted.beam(self, Rect2(436, -3, 48, 4), WOOD)
	Painted.beam(self, Rect2(527, -90, 6, 90), WOOD.darkened(0.2))
	for k in 3:
		draw_line(Vector2(521, -20 - k * 28), Vector2(539, -20 - k * 28), DAWN if k == sail else STONE, 3.0)
	for t in _levers:
		if t.highlighted:
			SoftGlow.paint(self, t.position + Vector2(0, -40), 50.0, Color(DAWN, 0.25))
