extends MorrowPlace
## 5. The square of carts. The far gate is lowered only on a market day, when the carters come through it;
## and it is a market day tomorrow only if the market bell is rung today. But on a market day the square
## is full of carts going to and fro, too fast to slip between: struck by one he is set back at the edge of
## the square. Holding time stops them where they are, long enough to climb over.

const LANE := Vector2(320, 940)
const CART := Vector2(110, 70)
const GATE_X := 1140.0
const CARTS := [[380.0, 250.0], [640.0, 300.0], [880.0, 220.0]]    # start, speed
var market := false
var _carts: Array[AnimatableBody2D] = []
var _dir: Array[float] = []
var _gate: Array[CollisionShape2D] = []
var _bell: Interactable
var _ring := 0.0

func _build() -> void:
	for c in CARTS:
		var b := AnimatableBody2D.new()
		b.sync_to_physics = false
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = CART
		cs.shape = sh
		cs.position = Vector2(0, -CART.y * 0.5)
		b.add_child(cs)
		b.position = Vector2(c[0], 0)
		add_child(b)
		_carts.append(b)
		_dir.append(1.0)
	_gate = solids([Rect2(GATE_X, -200, 40, 200)])
	_bell = choice(Vector2(100, 0), "اقرع جرس السوق", func(): _ring_bell(), 46.0)
	arch(Vector2(200, 0))

func _ring_bell() -> void:
	market = not market
	_ring = 1.0
	_bell.prompt = "سكّت الجرس" if market else "اقرع جرس السوق"
	Sound.play(&"gate", global_position + Vector2(100, -120), 0.05, 0.0)

func busy() -> bool:
	return ahead() and market and not is_solved()

func _turned(_ahead: bool) -> void:
	for b in _carts:
		(b.get_child(0) as CollisionShape2D).set_deferred("disabled", not busy())
	stand(_gate, not (is_solved() or (ahead() and market)))

func _physics_process(delta: float) -> void:
	if not busy():
		return
	var l := at()
	var runs := AbilityManager.time_runs()
	for i in _carts.size():
		var b := _carts[i]
		if runs:
			var x := b.position.x + _dir[i] * float(CARTS[i][1]) * delta
			if x > LANE.y - CART.x * 0.5 or x < LANE.x + CART.x * 0.5:
				_dir[i] = -_dir[i]
				x = clampf(x, LANE.x + CART.x * 0.5, LANE.y - CART.x * 0.5)
			b.position.x = x
			# struck by a moving cart: set back at the edge of the square
			var dx := absf(l.x - b.position.x)
			if dx < CART.x * 0.5 + 10.0 and l.y > -CART.y + 6.0 and l.y < 10.0:
				back_to(Vector2(240, 0))
				return

func _tick(delta: float) -> void:
	_ring = move_toward(_ring, 0.0, delta * 0.8)
	if not is_solved() and at().x > GATE_X + 46.0:
		solve()

func _solved() -> void:
	_turned(ahead())

func hint_spot() -> Vector2:
	if not market:
		return global_position + Vector2(100, -80)
	if not ahead():
		return global_position + Vector2(200, -60)
	return global_position + Vector2(LANE.x, -40)

func _cart(at_x: float, y: float, s: float, o: Vector2) -> void:
	var r := Rect2(o + Vector2(at_x - CART.x * 0.5, y - CART.y) * s, CART * s)
	draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.25), Vector2(r.size.x, r.size.y * 0.5)), WOOD)
	draw_rect(Rect2(r.position + Vector2(6, 0) * s, Vector2(r.size.x - 12 * s, r.size.y * 0.3)), Color(0.7, 0.5, 0.3))
	for k in 3:
		draw_circle(r.position + Vector2(16 + k * 24, 6) * s, 7.0 * s, [Color(0.8, 0.4, 0.26), Color(0.6, 0.66, 0.3), Color(0.9, 0.7, 0.3)][k])
	for wx in [r.position.x + 18 * s, r.end.x - 18 * s]:
		draw_circle(Vector2(wx, r.end.y - 12 * s), 13.0 * s, WOOD.darkened(0.35))
		draw_circle(Vector2(wx, r.end.y - 12 * s), 4.0 * s, WOOD.lightened(0.2))

func _draw() -> void:
	var day := busy() or (ahead() and market)
	# stalls round the square: awnings up and goods out on a market day, bare boards otherwise
	for k in 4:
		var x := 300.0 + k * 220.0
		draw_rect(Rect2(x - 4, -260, 6, 160), WOOD.darkened(0.3))
		draw_rect(Rect2(x + 120, -260, 6, 160), WOOD.darkened(0.3))
		if day:
			for c in 6:
				draw_colored_polygon(PackedVector2Array([Vector2(x + c * 21, -264), Vector2(x + c * 21 + 21, -264), Vector2(x + c * 21 + 21, -244), Vector2(x + c * 21 + 10, -236), Vector2(x + c * 21, -244)]), [Color(0.78, 0.3, 0.26), Color(0.92, 0.84, 0.66)][c % 2])
		else:
			draw_rect(Rect2(x - 4, -262, 130, 6), WOOD.darkened(0.2))
	# the market bell on its post
	draw_rect(Rect2(96, -200, 8, 200), WOOD.darkened(0.3))
	draw_rect(Rect2(80, -206, 40, 8), WOOD.darkened(0.2))
	var sw := sin(_t * 14.0) * 0.4 * _ring
	draw_set_transform(Vector2(100, -198), sw, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(16, 30), Vector2(-16, 30)]), Color(0.72, 0.56, 0.3))
	draw_set_transform(Vector2.ZERO)
	if _ring > 0.0:
		SoftGlow.paint(self, Vector2(100, -180), 60.0, Color(DAWN, 0.4 * _ring))
	# the carts: going to and fro tomorrow on a market day; standing by the wall otherwise
	if busy():
		for b in _carts:
			_cart(b.position.x, 0.0, 1.0, Vector2.ZERO)
	else:
		# by the wall, waiting for a market day, drawn small at the back of the square
		for k in 2:
			_cart(560.0 + k * 140.0, -40.0, 0.7, Vector2(300.0, 0.0))
	# the gate: lowered for the carters on a market day
	if is_solved() or (ahead() and market):
		draw_rect(Rect2(GATE_X, -12, 40, 12), WOOD)
		SoftGlow.paint(self, Vector2(GATE_X + 20, -100), 80.0, Color(DAWN, 0.2))
	else:
		draw_rect(Rect2(GATE_X, -200, 40, 200), WOOD.darkened(0.1))
		for k in 5:
			draw_line(Vector2(GATE_X + 4 + k * 8, -200), Vector2(GATE_X + 4 + k * 8, 0), WOOD.darkened(0.4), 2.0)
	# the dawn window: tomorrow's square
	var w := window(Rect2(330, -340, 120, 70))
	if market:
		for k in 3:
			_cart(30.0 + k * 40.0, 0.0, 0.18, Vector2(w.position.x + 8, w.end.y - 4))
		draw_rect(Rect2(w.end.x - 10, w.end.y - 4, 8, 4), WOOD)
	else:
		draw_rect(Rect2(w.end.x - 10, w.position.y + 10, 8, w.size.y - 14), WOOD.darkened(0.2))
	if world.hinting(place):
		draw_arc(hint_spot() - global_position, 26.0, 0.0, TAU, 18, Color(DAWN, 0.7), 2.0, true)
