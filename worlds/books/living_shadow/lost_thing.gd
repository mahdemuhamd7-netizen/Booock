extends ShadowPlace
## 9. The end. One cord wakes two shadows of his, one two seconds behind him and one five; three stones must
## be stood on at once. Behind the gate lie three things nobody named. What the shadow without an owner lost is
## the one it still holds the shadow of, so that one lies there casting none. Given back, it opens the archive.

const BAR := 900.0
const STONES := [570.0, 710.0, 1190.0]
const GATE := 1300.0
const THINGS := [1450.0, 1620.0, 1790.0]
const RIGHT := 1
const OWNER := 2060.0
const DOOR := 2180.0
const SHELVES := Vector2(2230, 3040)
var lamps: Array[ShadowLamp] = []
var stones: Array[ShadowPlate] = []
var bars: Barrier
var gate: Barrier
var door: Barrier
var held := -1
var _takes: Array[Interactable] = []
var _give: Interactable
var _shrug := 0.0
var _faded := 0.0
var _sprite := AnimatedSprite2D.new()

func _build() -> void:
	guide("two", 50.0)
	for k in 2:
		var l := ShadowLamp.new(Vector2([330.0, 480.0][k], 0), [2.0, 5.0][k], 1500.0)
		l.hung = true
		l.whose = world.twin(k)
		lamps.append(put(l))
	put(LampCord.new(Vector2(150, 0), lamps[0], false, [lamps[1]]))
	for x: float in STONES:
		stones.append(put(ShadowPlate.new(Vector2(x, 0))))
	bars = put(Barrier.new(Rect2(BAR, -200, 16, 200), Barrier.Look.BARS, LivingShadow.HIS))
	put(Barrier.new(Rect2(1226, -200, 12, 200), Barrier.Look.SHADOW_DOOR, LivingShadow.SHADES))
	gate = put(Barrier.new(Rect2(GATE, -170, 24, 170)))
	door = put(Barrier.new(Rect2(DOOR, -170, 24, 170)))
	for k in 3:
		var i := _spot(THINGS[k], "خذه")
		i.used.connect(func(_by): _take(k))
		_takes.append(i)
	_give = _spot(OWNER, "أرجعه إليه")
	_give.used.connect(func(_by): _return())
	LonelyShade.dress(_sprite)
	_sprite.position = Vector2(OWNER, 0)
	_sprite.flip_h = true
	add_child(_sprite)

func _spot(x: float, words: String) -> Interactable:
	var i := Interactable.new()
	i.prompt = words
	i.reach = 34.0
	i.position = Vector2(x, 0)
	put(i)
	return i

func _take(k: int) -> void:
	held = k
	Sound.play(&"pickup", global_position + Vector2(THINGS[k], -60))

func _return() -> void:
	if held == RIGHT:
		held = -1
		solve()
		say_once("given", DialogueLines.SHADOW_GIVEN)
	else:
		_shrug = 1.0
		held = -1
		Sound.play(&"ink", global_position + Vector2(OWNER, -40), 0.05, -4.0)

func say_once(k: String, lines: Array) -> void:
	if not world.event(k):
		world.set_event(k)
		_say(lines)

func hands() -> bool:
	return is_solved() or world.event("three_stones")

func _rules() -> void:
	if not hands() and stones.all(func(s): return s.pressed()):
		world.set_event("three_stones")
		Sound.play(&"reveal", world.wanderer.global_position)
	bars.open = hands()
	gate.open = hands()
	door.open = is_solved()
	for k in 3:
		_takes[k].enabled = not is_solved() and held != k
	_give.enabled = not is_solved() and held >= 0
	if is_solved() and at().x > SHELVES.x + 160.0 and not ProgressManager.book(world.book_id).completed:
		ProgressManager.book(world.book_id).completed = true
		ProgressManager.save_game()
		world.get_node("UI/HUD").show_title("اكتمل الكتاب")

func _process(delta: float) -> void:
	super(delta)
	_shrug = move_toward(_shrug, 0.0, delta)
	_sprite.position.x = OWNER + sin(_shrug * 22.0) * 5.0 * _shrug
	_sprite.self_modulate = _sprite.self_modulate.lerp(Color(0.62, 0.5, 0.36) if is_solved() else Color(0.24, 0.2, 0.34, 0.9), minf(1.0, delta * 2.0))
	if is_solved() and at().x > SHELVES.x:
		_faded = maxf(_faded, clampf((at().x - SHELVES.x) / (SHELVES.y - SHELVES.x - 160.0), 0.0, 1.0))

func _paint() -> void:
	for s in stones:
		draw_polyline(PackedVector2Array([s.position + Vector2(0, 2), s.position + Vector2(0, 14), Vector2(GATE + 12, 14)]), Color(LivingShadow.SHADE, 0.85 if s.pressed() or hands() else 0.22), 2.5)
	for x: float in [GATE, DOOR]:
		Strata.wall(self, Rect2(x - 20, -900, 64, 730), WALL, Strata.Kind.MIRROR)
	Painted.slab(self, Rect2(BAR - 6, -900, 28, 700), WALL)
	for k in 3:
		var c := Vector2(THINGS[k], -62)
		Painted.cut(self, PackedVector2Array([Vector2(c.x - 24, 0), Vector2(c.x + 24, 0), Vector2(c.x + 16, -44), Vector2(c.x - 16, -44)]), Color(0.17, 0.14, 0.23))
		Painted.slab(self, Rect2(c.x - 26, -50, 52, 7), Color(0.27, 0.22, 0.35))
		SoftGlow.paint(self, c + Vector2(-34, -40), 90.0, Color(LivingShadow.LAMP, 0.2))
		draw_circle(c + Vector2(-44, -52), 3.5, LivingShadow.LAMP)
		if held == k or (k == RIGHT and is_solved()):
			continue
		if k != RIGHT:
			_thing(k, c + Vector2(52, 44), 1.5, Color(0.01, 0.0, 0.03, 0.85))
		_thing(k, c, 1.0, Color(0.86, 0.76, 0.6))
	if held >= 0:
		_thing(held, at() + Vector2(0, -74 + sin(_t * 2.5) * 3.0), 0.9, Color(0.86, 0.76, 0.6))
	# in its hands, the shadow of what it lost; or the thing itself
	var h := Vector2(OWNER - 26, -34)
	if is_solved():
		SoftGlow.paint(self, h, 60.0, Color(LivingShadow.LAMP, 0.4))
	else:
		SoftGlow.paint(self, h, 34.0, Color(LivingShadow.SHADE, 0.75))
	_thing(RIGHT, h, 0.95, Color(0.95, 0.85, 0.66) if is_solved() else Color(0.02, 0.0, 0.05))
	_archive()

## three small things, none of which the story names
func _thing(k: int, c: Vector2, s: float, col: Color) -> void:
	match k:
		0:
			draw_arc(c, 11.0 * s, 0.0, TAU, 18, col, 4.0 * s)
			draw_line(c + Vector2(0, 11) * s, c + Vector2(0, 19) * s, col, 4.0 * s)
		1:
			draw_arc(c, 11.0 * s, -0.4, PI + 1.0, 18, col, 4.0 * s)
			draw_line(c + Vector2(0, 11) * s, c + Vector2(0, 19) * s, col, 4.0 * s)
			draw_circle(c, 3.0 * s, col)
		_:
			draw_arc(c, 11.0 * s, -0.4, PI + 1.0, 18, col, 4.0 * s)
			draw_line(c + Vector2(0, 11) * s, c + Vector2(0, 19) * s, col, 4.0 * s)

## the small archive: rows of written lines, no word of them to be read, going out one after another before him
func _archive() -> void:
	var r := Rect2(SHELVES.x, -420, SHELVES.y - SHELVES.x, 420)
	Painted.slab(self, r, Color(0.1, 0.075, 0.13))
	const WOOD := Color(0.21, 0.15, 0.16)
	for j in 4:
		Painted.beam(self, Rect2(r.position.x, -96.0 - j * 96.0, r.size.x, 7), WOOD)
	var x := r.position.x + 12.0
	var i := 0
	while x < r.end.x - 60.0:
		Painted.beam(self, Rect2(x - 8, r.position.y, 6, r.size.y), WOOD.darkened(0.15))
		for j in 4:
			var leaf := Rect2(x + 6, -90.0 - j * 96.0 + 8, 62, 74)
			Painted.slab(self, leaf, Color(0.8, 0.74, 0.63).darkened(0.35 + 0.06 * ((i * 5 + j * 3) % 4)))
			for l in 7:
				# each line has its own moment to go
				var due := fposmod(sin(i * 12.9 + j * 78.2 + l * 37.7) * 43758.5, 1.0)
				var a := clampf(1.0 - (_faded * 1.15 - due * 0.9) * 6.0, 0.0, 1.0)
				if a <= 0.0:
					continue
				var y := leaf.position.y + 10.0 + l * 8.5
				var end := leaf.end.x - 8.0 - fmod(l * 11.0 + i * 7.0, 20.0)
				draw_line(Vector2(leaf.position.x + 7, y), Vector2(end, y), Color(0.17, 0.11, 0.14, 0.85 * a), 2.0)
				if a < 1.0:
					draw_circle(Vector2(end, y - (1.0 - a) * 16.0), 1.5, Color(LivingShadow.SHADE.lightened(0.3), a))
		x += 82.0
		i += 1
	for k in 2:
		SoftGlow.paint(self, Vector2(r.position.x + 200.0 + k * 400.0, -210), 230.0, Color(LivingShadow.LAMP, 0.16 * (1.0 - 0.6 * _faded)))
