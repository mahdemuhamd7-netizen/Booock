class_name KeeperRoom
extends SeedRoom
## The Keeper of the Index holds the old order: in each round he lays laws of the books on the hall, ringed in red, and what is
## planted has to answer them till his seals stand open. Meanwhile drawers of the index come down, stopped by any ledge above
## him, and a ruled line runs along the storey he stands on, to be leapt. Nothing moves while the pouch is open.
## When he can take no more it all begins again from the first round.

enum { DRAWER, LINE }
const WARN := 1.3
const FALL := 0.35                 ## a drawer from the roof to the floor
const RUN := [0.7, 0.7, 0.7, 0.5]  ## a line from wall to wall: slower in the round that first has one
const HIGH := 16.0                 ## of a line over its storey
const EVERY := [5.2, 4.8, 4.6, 5.0]   ## the last is longer only because its line comes 1.1 after its drawers
const THINK := 6.0                 ## before the first blow of a round

@export var rounds: PackedStringArray = []
var health: Health
var turn := 0
var blows: Array[Dictionary] = []  ## {kind, at: column or storey, t: 0 when it comes, hit}
var _clock := THINK
var _count := 0
var _rest := 0.0                   # his seals open: a breath before the next round
var _kx := 1100.0
var _hand := 0.0                   # he rises as a blow gathers, and comes down with it
var _spin := 0.0

func _build() -> void:
	map = rounds[0]
	shut_art = "seal"
	open_art = "seal_open"
	super()
	health = world.get("health")
	health.spent.connect(from_start)
	if is_solved():
		_clear()

## calm: the hall as it was, and nothing in his way
func _clear() -> void:
	blows.clear()
	planted.clear()
	_read("row " + ".".repeat(COLS))
	_places()
	_law()

func from_start() -> void:
	_begin(0)
	world.wanderer.global_position = global_position + Vector2(70, -2)
	world.wanderer.velocity = Vector2.ZERO
	world.wanderer.reset_physics_interpolation()

func _begin(n: int) -> void:
	turn = n
	Sound.heat(float(n) / (rounds.size() - 1))
	blows.clear()
	planted.clear()
	_read(rounds[n])
	_places()
	_law()
	_clock = THINK
	_rest = 0.0
	health.heal(Health.MOST)
	Sound.play(&"pages_burst", global_position + Vector2(_kx, -300))

func _opened() -> void:
	blows.clear()
	_rest = 1.6
	Sound.play(&"solve", world.wanderer.global_position)
	var fx := _fx()
	if fx:
		var wheel := global_position + _wheel()
		fx.shake(7.0)
		for k in 2 if turn + 1 < rounds.size() else 4:
			fx.ring(wheel, 210.0 + 110.0 * k, GOLD_INK, false, 0.7 + 0.25 * k)
		fx.letters(wheel, 18 + 6 * turn, GOLD_INK, 150.0)
	world.call("opened", self)

func _tick(delta: float) -> void:
	super(delta)
	var centre := LEFT + COLS * CELL * 0.5
	var to := gate_x + 110.0 if is_solved() else centre + (400.0 if at().x < centre else -400.0)
	_kx = lerpf(_kx, to, minf(1.0, delta * 1.4))
	var gather := 0.0
	for b in blows:
		if b.t > -WARN and b.t < 0.0:
			gather = maxf(gather, smoothstep(-WARN, -0.1, b.t))
	_hand = lerpf(_hand, gather, minf(1.0, delta * (4.0 if gather > _hand else 14.0)))
	_spin += delta * (0.12 + 1.6 * _hand)
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			if turn + 1 < rounds.size():
				_begin(turn + 1)
			else:
				solve()
				_clear()
				world.call("calmed")
		return
	if is_solved() or not _inside or at().x < LEFT - 40.0 or world.wanderer.frozen or not AbilityManager.time_runs():
		return
	_clock -= delta
	if _clock <= 0.0:
		_clock = EVERY[turn]
		_strike()
	var heard := {}                                    # one sound for all that come at once
	for b in blows:
		var was: float = b.t
		b.t += delta
		if was < 0.0 and b.t >= 0.0 and b.kind == LINE:
			Sound.play(&"slash", global_position + Vector2(front(b), -ROW * b.at))
		if was <= -WARN and b.t > -WARN and not heard.has(b.kind):
			heard[b.kind] = true
			Sound.play(&"drawer_slide" if b.kind == DRAWER else &"rule_draw", world.wanderer.global_position, 0.0)
		if b.kind == DRAWER and was < _lands(b) and b.t >= _lands(b):
			var on := global_position + Vector2(foot(Vector2i(b.at, 0)).x, stop(b.at))
			if not heard.has("land"):
				heard["land"] = true
				Sound.play(&"drawer_land", on)
			if _fx():
				_fx().shake(4.0)
				_fx().scatter(on, 20.0, 4)
		if b.t >= 0.0 and not b.hit and touches(b):
			b.hit = true
			health.hurt(global_position.x + (foot(Vector2i(b.at, 0)).x if b.kind == DRAWER else at().x + 1.0))
			if blows.is_empty():                       # that was the last he could take
				return
	blows.assign(blows.filter(func(b): return b.t < (FALL if b.kind == DRAWER else RUN[turn]) + 0.25))

func _fx() -> Fx:
	return get_tree().get_first_node_in_group("fx") as Fx

func _wheel() -> Vector2:
	return Vector2(_kx, -300.0)

## when a drawer meets what is under it
func _lands(b: Dictionary) -> float:
	return FALL * (640.0 + stop(b.at)) / 640.0

func _strike() -> void:
	var c := clampi(floori((at().x - LEFT) / CELL), 0, COLS - 1)
	_count += 1
	match turn:
		0: _send(DRAWER, c)
		1:
			for d in [-1, 0, 1]:
				_send(DRAWER, c + d)
		2:
			if _count % 2 == 0:
				_send(LINE, storey())
			else:
				_send(DRAWER, c)
				_send(DRAWER, c + (2 if c < COLS / 2 else -2))
		3:
			for d in [-1, 0, 1]:
				_send(DRAWER, c + d)
			_send(LINE, storey(), 1.1)
	Sound.play(&"bell_a", global_position + Vector2(_kx, -300), 0.0, -8.0)

func _send(kind: int, where: int, late := 0.0) -> void:
	if kind == LINE or (where >= 0 and where < COLS):
		blows.append({"kind": kind, "at": where, "t": -WARN - late, "hit": false})

func storey() -> int:
	return clampi(roundi(-at().y / ROW), 0, ROWS - 1)

## the first thing a drawer comes down on
func stop(c: int) -> float:
	for r in range(ROWS - 1, 0, -1):
		if is_ledge(Vector2i(c, r)):
			return -ROW * r
	return 0.0

func low(b: Dictionary) -> float:
	return minf(-640.0 + 640.0 * b.t / FALL, stop(b.at))

func front(b: Dictionary) -> float:
	return LEFT + COLS * CELL * (1.0 - b.t / RUN[turn])

func touches(b: Dictionary) -> bool:
	var p := at()
	if b.kind == DRAWER:
		return b.t <= FALL + 0.08 and absf(p.x - foot(Vector2i(b.at, 0)).x) < 42.0 and p.y - 44.0 < low(b) and p.y > low(b) - 46.0
	var y: float = -ROW * b.at - HIGH
	return b.t <= RUN[turn] and absf(p.x - front(b)) < 34.0 and p.y - 44.0 < y and y < p.y

# --- how it looks ------------------------------------------------------------------------------------------

func _behind() -> void:
	var up := 0.0 if is_solved() else 1.0
	var s := lerpf(1.0, 2.9, up)
	var p := Vector2(_kx, (-150.0 - 26.0 * _hand + 7.0 * sin(_t * 1.1)) * up)
	var ring := p + Vector2(0, -52.0 * s)
	if up > 0.0:                                     # the wheel of the index turns behind him, a seal for every round
		SoftGlow.paint(self, ring, 320.0 + 60.0 * _hand, Color(1.0, 0.76, 0.4, 0.2 + 0.16 * _hand))
		draw_arc(ring, 190.0, 0, TAU, 72, Color(0.62, 0.45, 0.22), 7.0, true)
		draw_arc(ring, 158.0, 0, TAU, 64, Color(0.45, 0.33, 0.2), 3.0, true)
		for k in 24:
			var a := k * TAU / 24.0 + _spin
			draw_line(ring + Vector2.from_angle(a) * 160.0, ring + Vector2.from_angle(a) * 186.0, Color(0.62, 0.45, 0.22), 3.0, true)
		for k in rounds.size():
			var q := ring + Vector2.from_angle(-PI * 0.5 + (k - (rounds.size() - 1) * 0.5) * 0.62) * 190.0
			Painted.mid(self, Painted.of(InkSeed.ART, "seal_open" if k < turn or (k == turn and _rest > 0.0) else "seal"), q, 48.0)
	draw_set_transform(p, 0.0, Vector2(s, s))
	Keeper.figure(self, -1.0 if _kx > at().x else 1.0, _t, sin(_t * 1.6) * 0.8, sin(_t * 0.7) * 0.6 - 3.0 * _hand)
	draw_set_transform(Vector2.ZERO)
	if up > 0.0:                                     # held back a little, so the ledges before him stay the clearest
		draw_rect(Rect2(LEFT, -640, COLS * CELL, 640), Color(0.05, 0.05, 0.1, 0.34))

func _draw() -> void:
	super()
	for b in blows:
		var near := smoothstep(-WARN, 0.0, b.t)
		if b.kind == DRAWER:
			var x := foot(Vector2i(b.at, 0)).x
			if b.t < 0.0:
				if b.t > -WARN:
					draw_rect(Rect2(x - 42, -640, 84, 640 + stop(b.at)), Color(1.0, 0.36, 0.26, 0.08 + 0.16 * near))
					var on := stop(b.at)                        # and what it will come down on
					draw_rect(Rect2(x - 42, on - 4, 84, 8), Color(1.0, 0.42, 0.32, 0.3 + 0.7 * near))
					_drawer(Vector2(x, -600 + 10.0 * sin(_t * 30.0) * near), 1.0)
			else:
				_drawer(Vector2(x, low(b) - 23.0), clampf(1.0 - (b.t - FALL) / 0.25, 0.0, 1.0))
		else:
			var y: float = -ROW * b.at - HIGH
			if b.t < 0.0:
				if b.t > -WARN:
					var x := LEFT - fposmod(_t * 160.0, 36.0) + 36.0       # its strokes run the way it will
					while x < LEFT + COLS * CELL:
						draw_line(Vector2(x, y), Vector2(x + 22, y), Color(1.0, 0.36, 0.26, 0.3 + 0.6 * near), 3.0)
						x += 36.0 if b.t < -0.3 else 22.0        # it closes up just before it runs
					var pen := Vector2(LEFT + COLS * CELL - 16.0, y)           # the nib stands where it will come from
					SoftGlow.paint(self, pen, 40.0 + 40.0 * near, Color(1.0, 0.4, 0.3, 0.4 + 0.5 * near))
					_nib(pen.x + 14.0 * near, y)
			elif b.t <= RUN[turn]:
				var x := maxf(front(b), LEFT)
				draw_line(Vector2(x, y), Vector2(LEFT + COLS * CELL, y), Color(0.02, 0.02, 0.05), 7.0)
				SoftGlow.paint(self, Vector2(x, y), 60.0, Color(1.0, 0.4, 0.3, 0.8))
				_nib(x, y)

func _nib(x: float, y: float) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x - 18, y), Vector2(x + 16, y - 11), Vector2(x + 16, y + 11)]), GOLD_INK)

func _drawer(p: Vector2, a: float) -> void:
	var t := Painted.of(LibraryHeart.ART, "drawers")
	var s := t.get_size()
	draw_texture_rect_region(t, Rect2(p - Vector2(42, 23), Vector2(84, 46)), Rect2(s * Vector2(0.11, 0.115), s * Vector2(0.24, 0.15)), Color(1, 1, 1, a))
