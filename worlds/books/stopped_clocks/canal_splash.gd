class_name CanalSplash
extends Node2D
## The canal. Its water stopped with the city, smooth as glass. A downward slash into it throws up a
## splash, and here a splash does not fall back: it stands frozen, a crown of water firm enough to stand
## on. The canal takes only three; after that it will not stir. Three crowns, well spaced, make a way over
## to the far bank. The still water is thick and takes him slowly. Sink in it and its moment closes over him: the crowns thaw and he is set back
## on the near bank to try again. Once he is across they stay for good.

const KEY := "bridge"
const QUARTER := 4
const WIDTH := 560.0
const WATER := 160.0          # the water's face, from the bank's top
const CROWN := 72.0           # a frozen splash's top, from the bank's top
const CROWN_W := 80.0
const MOST := 3
const GOOD := [130.0, 290.0, 450.0]   # crowns that make the way, for a later visit and the hint
const FROST := Color(0.72, 0.84, 0.95)
const WATER_COL := Color(0.1, 0.17, 0.22)

var crowns: Array[float] = []      # x of each crown, oldest first
var _bodies: Array[StaticBody2D] = []
var _target := PogoTarget.new()
var _grow: Array[float] = []
var _t := 0.0
@onready var city: StoppedClocks = get_parent()

func _ready() -> void:
	_target.radius = 40.0
	_target.visible = false
	add_child(_target)
	(get_node("../Wanderer") as Wanderer).pogo.connect(_on_pogo)
	if solved():
		for x in GOOD:
			_add(x, 1.0)

func solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func _physics_process(delta: float) -> void:
	_t += delta
	# the water's face takes the slash wherever he is over it
	var lx := clampf(city.wanderer.global_position.x - global_position.x, 20.0, WIDTH - 20.0)
	_target.position = Vector2(lx, WATER)
	_target.monitorable = not solved() and crowns.size() < MOST
	# into the water: its moment closes over him and sets him back on the near bank
	var w := city.wanderer
	var local := w.global_position - global_position
	# (even once the way is set, so a fall from the crowns never leaves him stuck down in the canal)
	if local.x > 0.0 and local.x < WIDTH and local.y > WATER - 6.0:
		# the stopped water is thick as honey: he sinks into it slowly, time enough to strike it
		w.velocity.y = minf(w.velocity.y, 110.0)
		w.velocity.x *= 0.9
		if local.y > WATER + 30.0:
			_sink()
	for i in _grow.size():
		_grow[i] = move_toward(_grow[i], 1.0, delta * 5.0)
	if OnScreen.near(self, 900.0, Vector2(WIDTH * 0.5, 100)):
		queue_redraw()

func _on_pogo() -> void:
	if solved() or city.wanderer.pogo_at.distance_to(global_position + _target.position) > 2.0:
		return
	var x := _target.position.x
	for c in crowns:
		if absf(c - x) < CROWN_W:
			return          # a crown already stands here
	if crowns.size() >= MOST:
		return
	city.wanderer.velocity.y = -700.0     # the water throws him up with its splash, onto the crown
	_add(x, 0.0)
	Sound.play(&"seal_crack", global_position + Vector2(x, WATER), 0.08, -2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(global_position + Vector2(x, CROWN), 14, FROST, 30.0)
		fx.ring(global_position + Vector2(x, WATER), 50.0, FROST, true)

func _add(x: float, grown: float) -> void:
	crowns.append(x)
	_grow.append(grown)
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(CROWN_W, 12)
	c.shape = s
	c.position = Vector2(x, CROWN + 6.0)
	c.one_way_collision = true
	b.add_child(c)
	add_child(b)
	_bodies.append(b)

func _sink() -> void:
	var w := city.wanderer
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(w.global_position, 60.0, FROST, true)
	Sound.play(&"flutter", w.global_position, 0.05, -4.0)
	while not crowns.is_empty() and not solved():
		_melt(0)
	w.global_position = global_position + Vector2(-40, 0)
	w.velocity = Vector2.ZERO

func _melt(i: int) -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(global_position + Vector2(crowns[i], CROWN + 20), 10, FROST, 20.0)
	Sound.play(&"flutter", global_position + Vector2(crowns[i], CROWN), 0.05, -8.0)
	_bodies[i].queue_free()
	crowns.remove_at(i)
	_grow.remove_at(i)
	_bodies.remove_at(i)

func _draw() -> void:
	# the water, held still: a glassy face with the sky's light lying on it, and rings that never spread
	draw_rect(Rect2(0, WATER, WIDTH, 200.0 - WATER), WATER_COL)
	draw_line(Vector2(0, WATER), Vector2(WIDTH, WATER), Color(FROST, 0.55), 2.0)
	for k in 5:
		var x := 50.0 + k * 110.0
		draw_line(Vector2(x, WATER + 8 + k % 2 * 6), Vector2(x + 40, WATER + 8 + k % 2 * 6), Color(FROST, 0.18), 1.5)
	SoftGlow.paint(self, Vector2(WIDTH * 0.5, WATER), 160.0, Color(FROST, 0.06))
	if city.hinting(QUARTER) and not solved():
		for x in GOOD:
			draw_arc(Vector2(x, WATER), 18.0, PI, TAU, 10, Color(FROST, 0.3 + 0.15 * sin(_t * 3.0)), 1.5, true)
	# the frozen splashes: a column of water rising to a crown of spikes, its top flat enough to stand on
	for i in crowns.size():
		var x: float = crowns[i]
		var g: float = _grow[i]
		var top := lerpf(WATER, CROWN, g)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 14, WATER), Vector2(x + 14, WATER), Vector2(x + 9, top + 10), Vector2(x - 9, top + 10)]), Color(FROST, 0.55))
		var crown := PackedVector2Array([Vector2(x - CROWN_W * 0.5, top + 10)])
		for k in 7:
			var u := k / 6.0
			crown.append(Vector2(x - CROWN_W * 0.5 + u * CROWN_W, top - (8.0 if k % 2 == 0 else 2.0) * g))
		crown.append(Vector2(x + CROWN_W * 0.5, top + 10))
		draw_colored_polygon(crown, Color(FROST, 0.75))
		draw_line(Vector2(x - CROWN_W * 0.5 + 4, top), Vector2(x + CROWN_W * 0.5 - 4, top), Color(1, 1, 1, 0.8), 1.5)
		for k in 3:
			draw_circle(Vector2(x - 20 + k * 20, top - 16 - k % 2 * 6), 2.5, Color(FROST, 0.8 * g))
		SoftGlow.paint(self, Vector2(x, top), 50.0, Color(FROST, 0.15))
	# how many the canal will hold: three small marks on the near post
	for k in MOST:
		var used := k < crowns.size()
		draw_circle(Vector2(-14, 20 + k * 12), 3.5, Color(FROST, 0.85) if not used else Color(FROST, 0.2))
