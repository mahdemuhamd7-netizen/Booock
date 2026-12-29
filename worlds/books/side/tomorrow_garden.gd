extends SideRoom
## Book 3's secret room: seven beds, and three tomorrows one after the other. In each bed, today, a reed, an
## ivy, a stone, or nothing. Every night a reed grows a step, unless something is planted on both sides of it;
## ivy grows by the next day as high as its taller neighbour stood the day before; a stone stays one step high.
## What grew must serve two days: on the second he climbs to the chain that draws the ledge's bolt, on the
## third to the ledge. Of 16384 plantings two do both (tests/test_side_rooms.gd counts them).

enum { BARE, REED, IVY, ROCK }
const BEDS := 7
const LAST := 3                       # the furthest day
const X0 := 390.0
const STEP := 120.0
const UNIT := 80.0
const CROWN := 64.0
const CHAIN_BED := 2
const CHAIN_UP := 3
const LEDGE := Rect2(1172, -400, 268, 16)
const DAWN := Tomorrow.DAWN
const LEAF := Color(0.36, 0.52, 0.34)
var beds := [BARE, BARE, BARE, BARE, BARE, BARE, BARE]
var drawn := false
var day := 0
var _spots: Array[Interactable] = []
var _crowns: Array[CollisionShape2D] = []
var _high := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _bar: CollisionShape2D
var _chain: Interactable
var _onward: DawnArch

func _build() -> void:
	gaze = 100.0
	guide("garden", 120.0)
	if is_solved():
		beds = [IVY, IVY, REED, ROCK, IVY, IVY, REED]
		drawn = true
	var a := DawnArch.new()
	a.position = Vector2(195, 0)
	add_child(a)
	_onward = DawnArch.new()
	_onward.position = Vector2(290, 0)
	_onward.to = func(): _go(day + 1 if day < LAST else 1)
	add_child(_onward)
	var body := StaticBody2D.new()
	add_child(body)
	for i in BEDS:
		_spots.append(spot(Vector2(X0 + i * STEP, 0), "ازرع قصباً", func(): _plant(i), 42.0))
		_crowns.append(box(body, Rect2(X0 + i * STEP - CROWN * 0.5, 0, CROWN, 10), true))
	box(body, LEDGE, true)
	_bar = box(body, Rect2(1226, LEDGE.position.y - 240, 14, 240))
	_chain = spot(Vector2(X0 + CHAIN_BED * STEP, -CHAIN_UP * UNIT), "اسحب السلسلة", func(): _draw_bolt(), 30.0)
	_chain.reach_up = 10.0
	(world as Tomorrow).turned.connect(func(ahead: bool): _go(1 if ahead else 0))
	_go.call_deferred(1 if (world as Tomorrow).ahead else 0)

func _plant(i: int) -> void:
	beds[i] = (beds[i] + 1) % 4
	drawn = false                  # another today, another tomorrow
	Sound.play(&"flutter", _spots[i].global_position, 0.05, -4.0)
	_lay()

static func night(b: Array, h: Array) -> Array:
	var o := h.duplicate()
	for i in b.size():
		var l: int = i - 1
		var r: int = i + 1
		if b[i] == REED:
			var crowded: bool = l >= 0 and r < b.size() and b[l] in [REED, IVY] and b[r] in [REED, IVY]
			o[i] = h[i] + (0 if crowded else 1)
		elif b[i] == IVY:
			o[i] = maxi(h[i], maxi(h[l] if l >= 0 else 0, h[r] if r < b.size() else 0))
	return o

## how high each bed stands, in steps, on a day
static func heights(b: Array, on: int) -> Array:
	var h := b.map(func(k): return 0 if k == BARE else 1)
	for _n in on:
		h = night(b, h)
	return h

func _go(to: int) -> void:
	var was := day
	day = to
	_onward.words = "اعبر لليوم اللي بعده" if day < LAST else "ارجع لباچر"
	if day != was and _inside and day > 1:
		Sound.play(&"reveal", world.wanderer.global_position, 0.05, -2.0)
	_lay()

func _lay() -> void:
	var h := heights(beds, day)
	for i in BEDS:
		_crowns[i].position.y = -h[i] * UNIT + 5.0
		_crowns[i].set_deferred("disabled", h[i] == 0)
	_bar.set_deferred("disabled", drawn)

func _draw_bolt() -> void:
	drawn = true
	Sound.play(&"lever", _chain.global_position)
	_lay()

func _tick(delta: float) -> void:
	var h := heights(beds, day)
	for i in BEDS:
		_spots[i].enabled = day == 0 and not is_solved()
		_spots[i].prompt = ["ازرع قصباً", "ازرع لبلاباً", "ضع حجراً", "أفرغ الحوض"][beds[i]]
		_high[i] = move_toward(_high[i], h[i], delta * 9.0)
	_onward.enabled = day > 0
	_onward.visible = day > 0
	_chain.enabled = day == 2 and not drawn and world.wanderer.is_on_floor()
	if _inside and drawn and day == LAST and at().x > 1250.0 and at().y < LEDGE.position.y + 5.0 and world.wanderer.is_on_floor():
		solve()

func _paint() -> void:
	for k in day:                       # how many days on he stands
		draw_arc(Vector2(290 + (k - (day - 1) * 0.5) * 26.0, -190), 9.0, PI, TAU, 12, DAWN, 3.0)
	for i in BEDS:
		var x := X0 + i * STEP
		var top: float = -_high[i] * UNIT
		if _spots[i].highlighted:
			SoftGlow.paint(self, Vector2(x, -20), 56.0, Color(DAWN, 0.25))
		match beds[i]:
			REED:
				for k in 4:
					var sway := sin(_t * 1.3 + k + i) * 3.0
					draw_line(Vector2(x - 18 + k * 12, 0), Vector2(x - 18 + k * 12 + sway, top + 4), LEAF.lightened(0.1 * (k % 2)), 4.0)
				for y in range(1, int(_high[i]) + 1):       # a knot at every step, to count them by
					draw_line(Vector2(x - 22, -y * UNIT + 5), Vector2(x + 22, -y * UNIT + 5), LEAF.darkened(0.35), 3.0)
			IVY:
				draw_line(Vector2(x, 0), Vector2(x, top + 4), WOOD, 4.0)
				var y := 0.0
				while y > top + 14.0:
					var s := sin(y * 0.09) * 12.0
					draw_circle(Vector2(x + s, y - 8), 6.0, Color(0.24, 0.42, 0.36))
					draw_circle(Vector2(x - s * 0.7, y - 15), 4.5, Color(0.3, 0.5, 0.42))
					y -= 14.0
			ROCK:
				Painted.cut(self, PackedVector2Array([Vector2(x - 34, 0), Vector2(x + 34, 0), Vector2(x + 32, top + 6), Vector2(x - 32, top + 6)]), Color(0.36, 0.34, 0.38))
		if beds[i] != BARE:
			Painted.slab(self, Rect2(x - CROWN * 0.5, top, CROWN, 9), (Color(0.46, 0.44, 0.48) if beds[i] == ROCK else LEAF))
			draw_line(Vector2(x - CROWN * 0.5, top), Vector2(x + CROWN * 0.5, top), DAWN.darkened(0.2), 2.0)
		Painted.beam(self, Rect2(x - 38, -9, 76, 9), WOOD.darkened(0.1))
		draw_line(Vector2(x - 38, -9), Vector2(x + 38, -9), WOOD.lightened(0.2), 2.0)
	# the chain over the third bed, and the bolt it draws
	var c := Vector2(X0 + CHAIN_BED * STEP, -CHAIN_UP * UNIT - 52.0)
	var live := day == 2 and not drawn
	draw_line(Vector2(c.x, -640), c, Color(0.5, 0.45, 0.4, 1.0 if live else 0.4), 2.0)
	draw_arc(c + Vector2(0, 9), 9.0, 0, TAU, 16, Color(DAWN, 1.0 if live else 0.35), 4.0)
	for k in 2:
		draw_arc(c + Vector2(28 + k * 22, 6), 7.0, PI, TAU, 10, Color(DAWN, 0.8), 2.5)       # it hangs there on the second day
	Textures.rect(self, LEDGE, Color(0.36, 0.33, 0.4), 0.4)
	draw_line(LEDGE.position, Vector2(LEDGE.end.x, LEDGE.position.y), DAWN.darkened(0.2), 2.0)
	if not drawn:
		Painted.beam(self, Rect2(1226, LEDGE.position.y - 240, 14, 240), WOOD)
	for k in 3:
		draw_arc(Vector2(1190 + k * 16, LEDGE.position.y + 34), 6.0, PI, TAU, 10, Color(DAWN, 0.8), 2.5)
	sheet(Vector2(1340, LEDGE.position.y - 90))
