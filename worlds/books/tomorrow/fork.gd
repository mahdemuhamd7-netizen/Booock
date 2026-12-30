extends MorrowPlace
## 2. The fork. A lamp hangs over the canal, its handle on the near bank. Lit today, tomorrow's city is full
## of life: a bridge has been built, but the crowd at the gate stands too thick to pass. Left dark, tomorrow's
## city is empty: the gate stands open, but the bridge has fallen. On the far bank is a second choice, the
## sluice, and it changes what the first one means: with the canal full, the living city's bridge is drawn up
## and a boat lies under it, and the empty city's fallen timbers float. So he crosses the living city to open
## the water, comes back by its boat, and goes through the empty one over what is left of its bridge.

const CANAL := Vector2(300, 620)
const GATE_X := 1380.0
const BOAT := Rect2(405, -4, 110, 14)
const TIMBERS := [Rect2(362, 8, 66, 12), Rect2(492, 8, 66, 12)]
var lamp := false
var full_canal := false
var _seen_full := false
var _seen_empty := false
var _bridge: Array[CollisionShape2D] = []
var _boat: Array[CollisionShape2D] = []
var _timbers: Array[CollisionShape2D] = []
var _level := 0.0            # the canal as it is drawn, 1 full
var _crowd: Array[CollisionShape2D] = []
var _gate: Array[CollisionShape2D] = []
var _near: Interactable
var _far: Interactable

func _build() -> void:
	_bridge = solids([Rect2(CANAL.x, 0, CANAL.y - CANAL.x, 14)])
	_boat = solids([BOAT], true)
	_timbers = solids(TIMBERS, true)
	_crowd = solids([Rect2(GATE_X - 100, -160, 80, 160)])
	_gate = solids([Rect2(GATE_X, -200, 40, 200)])
	_near = choice(Vector2(240, 0), "أشعل الفانوس", func(): _toggle())
	_far = choice(Vector2(690, 0), "افتح السد", func(): _sluice())
	arch(Vector2(150, 0))
	arch(Vector2(800, 0))

func _toggle() -> void:
	lamp = not lamp
	_near.prompt = "أطفئ الفانوس" if lamp else "أشعل الفانوس"
	Sound.play(&"lift_stop" if lamp else &"shuffle", global_position + Vector2(460, -180), 0.05, -4.0)

func _sluice() -> void:
	full_canal = not full_canal
	_far.prompt = "سد الماء" if full_canal else "افتح السد"
	Sound.play(&"gate", global_position + Vector2(690, -40), 0.05, -4.0)

func full() -> bool:
	return ahead() and lamp

func _turned(_ahead: bool) -> void:
	stand(_bridge, is_solved() or (full() and not full_canal))
	stand(_boat, full() and full_canal and not is_solved())
	stand(_timbers, ahead() and not lamp and full_canal and not is_solved())
	stand(_crowd, full() and not is_solved())
	stand(_gate, not ahead() and not is_solved())

func _tick(delta: float) -> void:
	_level = move_toward(_level, 1.0 if full_canal or is_solved() else 0.0, delta * 1.2)
	var l := at()
	if not is_solved() and l.x > CANAL.x and l.x < CANAL.y and l.y > 60.0:
		back_to(Vector2(200, 0) if l.x < (CANAL.x + CANAL.y) * 0.5 else Vector2(720, 0))
	if ahead() and l.x > 0.0 and l.x < GATE_X:
		if lamp:
			_seen_full = true
		else:
			_seen_empty = true
		if _seen_full and _seen_empty and not world.event("city") and not world.talking():
			world.set_event("city")
			world.say(DialogueLines.TOMORROW_CITY)
	if not is_solved() and l.x > GATE_X + 50.0:
		solve()

func _solved() -> void:
	_turned(ahead())

func _draw() -> void:
	var busy := full() or (is_solved() and ahead())
	var empty := ahead() and not busy
	# the houses along the street: lit and hung with cloth tomorrow if the lamp was lit, shuttered if not
	for k in 6:
		var x := -40.0 + k * 250.0
		if x > CANAL.x - 90.0 and x < CANAL.y:
			continue
		var r := Rect2(x, -330, 170, 330)
		Strata.wall(self, r, Color(0.2, 0.17, 0.22), Strata.Kind.TIMBER)
		for f in 2:                 # the storeys to come, only drawn yet
			draw_rect(Rect2(x + 4, -374.0 - f * 44.0, 162, 44), Color(0.92, 0.82, 0.76, 0.34 - f * 0.12), false, 1.5)
			draw_line(Vector2(x + 4, -330.0 - f * 44.0), Vector2(x + 166, -374.0 - f * 44.0), Color(0.92, 0.82, 0.76, 0.12), 1.0)
		for wy in 3:
			for wx in 3:
				var wr := Rect2(x + 24 + wx * 46, -300 + wy * 80, 22, 32)
				if busy:
					Painted.slab(self, wr, Color(1.0, 0.78, 0.48, 0.8))
				elif empty:
					Painted.slab(self, wr, Color(0.08, 0.07, 0.09))
					draw_line(wr.position, wr.end, WOOD.darkened(0.3), 2.0)
				else:
					Painted.slab(self, wr, Color(0.6, 0.66, 0.86, 0.25 if (wx + wy + k) % 3 == 0 else 0.08))
		if busy:
			for c in 5:
				Painted.cut(self, PackedVector2Array([Vector2(x + c * 34, -340), Vector2(x + c * 34 + 30, -340), Vector2(x + c * 34 + 15, -318)]), [Color(0.8, 0.32, 0.26), Color(0.9, 0.78, 0.5), Color(0.36, 0.5, 0.7)][c % 3])
	# the canal: dark water, and a bridge tomorrow if the city lives
	Painted.slab(self, Rect2(CANAL.x, 0, CANAL.y - CANAL.x, 300), Color(0.04, 0.05, 0.08))
	var wy := lerpf(236.0, 24.0, _level)
	Painted.slab(self, Rect2(CANAL.x, wy, CANAL.y - CANAL.x, 300.0 - wy), Color(0.16, 0.26, 0.42, 0.75))
	for k in 8:
		var y := wy + 4.0 + k * 34.0
		if y > 292.0:
			break
		draw_line(Vector2(CANAL.x + 10, y + sin(_t + k) * 3.0), Vector2(CANAL.y - 10, y + sin(_t * 1.3 + k) * 3.0), Color(0.3, 0.38, 0.55, 0.25), 1.5)
	if is_solved() or (full() and not full_canal):
		Painted.beam(self, Rect2(CANAL.x - 4, -4, CANAL.y - CANAL.x + 8, 18), WOOD)
		for k in 9:
			draw_line(Vector2(CANAL.x + k * 40, -4), Vector2(CANAL.x + k * 40, 14), WOOD.darkened(0.3), 2.0)
			draw_line(Vector2(CANAL.x + k * 40, -4), Vector2(CANAL.x + k * 40, -40), WOOD.darkened(0.2), 2.0)
		draw_line(Vector2(CANAL.x, -40), Vector2(CANAL.y, -40), WOOD.darkened(0.2), 2.5)
	elif busy:
		# its two halves drawn up for the boat that lies below
		for side: float in [1.0, -1.0]:
			var foot := Vector2(CANAL.x if side > 0.0 else CANAL.y, 0)
			draw_line(foot, foot + Vector2(side * 44.0, -150), WOOD, 14.0)
			draw_line(foot + Vector2(side * 44.0, -150), foot + Vector2(-side * 34.0, -190), Color(0.5, 0.45, 0.4), 1.5)
		var by := sin(_t * 1.3) * 1.5
		Painted.cut(self, PackedVector2Array([BOAT.position + Vector2(-14, by), Vector2(BOAT.end.x + 14, BOAT.position.y + by), Vector2(BOAT.end.x - 6, 40 + by), Vector2(BOAT.position.x + 6, 40 + by)]), WOOD.lightened(0.08))
		draw_line(BOAT.position + Vector2(-14, by), Vector2(BOAT.end.x + 14, BOAT.position.y + by), DAWN.darkened(0.2), 3.0)
	elif empty:
		if full_canal:
			for r: Rect2 in TIMBERS:
				Textures.rect(self, r, WOOD.lightened(0.05), 0.4)
				draw_line(r.position, Vector2(r.end.x, r.position.y), DAWN.darkened(0.3), 2.0)
		Painted.beam(self, Rect2(CANAL.x - 4, -4, 40, 18), WOOD.darkened(0.2))
		Painted.beam(self, Rect2(CANAL.y - 36, -4, 40, 18), WOOD.darkened(0.2))
		if not full_canal:
			Painted.cut(self, PackedVector2Array([Vector2(CANAL.x + 36, 14), Vector2(CANAL.x + 60, 200), Vector2(CANAL.x + 46, 204), Vector2(CANAL.x + 30, 16)]), WOOD.darkened(0.3))
	# the lamp, hung over the canal on a rope between two posts, a handle on each bank
	for px in [CANAL.x - 40.0, CANAL.y + 40.0]:
		Painted.beam(self, Rect2(px - 4, -240, 8, 240), WOOD.darkened(0.25))
	draw_line(Vector2(CANAL.x - 40, -230), Vector2(460, -200), Color(0.5, 0.45, 0.4), 1.5)
	draw_line(Vector2(CANAL.y + 40, -230), Vector2(460, -200), Color(0.5, 0.45, 0.4), 1.5)
	Painted.slab(self, Rect2(448, -200, 24, 30), Color(0.15, 0.13, 0.12))
	Painted.slab(self, Rect2(452, -196, 16, 22), Color(1.0, 0.8, 0.45, 0.9) if lamp else Color(0.2, 0.2, 0.24))
	if lamp:
		SoftGlow.paint(self, Vector2(460, -186), 120.0, Color(1.0, 0.76, 0.42, 0.35 + 0.05 * sin(_t * 3.0)))
	Painted.beam(self, Rect2(237, -60, 6, 60), WOOD.darkened(0.3))
	draw_circle(Vector2(240, -62), 7.0, Color(0.6, 0.5, 0.3))
	# the sluice: a wheel on the far bank, and its board in the canal's mouth
	Painted.beam(self, Rect2(686, -50, 8, 50), WOOD.darkened(0.3))
	draw_arc(Vector2(690, -56), 16.0, 0, TAU, 18, Color(0.6, 0.5, 0.3), 4.0)
	for k in 3:
		var sp := Vector2.from_angle(k * PI / 3.0 + _level * 3.0) * 16.0
		draw_line(Vector2(690, -56) - sp, Vector2(690, -56) + sp, Color(0.6, 0.5, 0.3), 2.0)
	Painted.beam(self, Rect2(CANAL.y - 12, 30.0 - 90.0 * _level, 12, 90), WOOD.darkened(0.1))
	# tomorrow's people: many in the living city, and a thick crowd at the gate; nobody in the empty one
	if busy:
		for k in 9:
			var x := fposmod(k * 157.0 + _t * (18.0 + k * 3.0) * (1.0 if k % 2 == 0 else -1.0), 1300.0)
			if x > CANAL.x and x < CANAL.y and not is_solved() and not full():
				continue
			figure(Vector2(x, 0), 40.0, Color(DAWN.darkened(0.2), 0.7))
		if not is_solved():
			for k in 6:
				figure(Vector2(GATE_X - 96 + k * 14, 0), 46.0 + (k % 2) * 6.0, Color(DAWN.darkened(0.35), 0.9))
			Painted.beam(self, Rect2(GATE_X - 100, -70, 70, 50), WOOD)
			draw_circle(Vector2(GATE_X - 86, -16), 14.0, WOOD.darkened(0.3))
			draw_circle(Vector2(GATE_X - 44, -16), 14.0, WOOD.darkened(0.3))
	elif empty:
		for k in 12:
			draw_circle(Vector2(fposmod(k * 113.0 + _t * 12.0, 1300.0), -4.0 - fmod(k * 7.0, 20.0)), 1.5, Color(0.7, 0.66, 0.6, 0.4))
	# the gate: shut today; open tomorrow
	if not ahead() and not is_solved():
		Painted.beam(self, Rect2(GATE_X, -200, 40, 200), WOOD.darkened(0.15))
		for k in 4:
			draw_line(Vector2(GATE_X, -180 + k * 50), Vector2(GATE_X + 40, -180 + k * 50), WOOD.darkened(0.4), 3.0)
	else:
		Painted.cut(self, PackedVector2Array([Vector2(GATE_X, -200), Vector2(GATE_X - 30, -186), Vector2(GATE_X - 30, -12), Vector2(GATE_X, 0)]), WOOD.darkened(0.2))
	# dawn windows: tomorrow's canal, from the near bank; tomorrow's gate, from the far one
	var w1 := window(Rect2(60, -300, 96, 72))
	Painted.slab(self, Rect2(w1.position.x + 8, w1.end.y - 18, w1.size.x - 16, 14), Color(0.1, 0.12, 0.2))
	if lamp and not full_canal:
		Painted.beam(self, Rect2(w1.position.x + 6, w1.end.y - 22, w1.size.x - 12, 4), WOOD)
		for k in 4:
			figure(Vector2(w1.position.x + 18 + k * 18, w1.end.y - 22), 14.0, Color(0.4, 0.26, 0.18, 0.8))
	var w2 := window(Rect2(900, -300, 96, 72))
	Painted.slab(self, Rect2(w2.end.x - 22, w2.position.y + 10, 10, w2.size.y - 14), WOOD.darkened(0.2) if lamp else Color(0.1, 0.08, 0.1))
	if lamp:
		for k in 5:
			figure(Vector2(w2.position.x + 12 + k * 12, w2.end.y - 4), 16.0, Color(0.4, 0.26, 0.18, 0.85))
