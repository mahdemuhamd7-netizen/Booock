extends BookWorld
## The world of "الساعات المتوقفة" (The Frozen Clocks), the Time wing's first book. Its places and numbers
## are in frozen_clocks_layout.gd; this script puts the machines, people and secrets in them and keeps the
## book's puzzles: notice the three differences in the town's repeating, carry the machines' time to open
## the way, ring the tower's bells in the order of the moments, and read the torn page.

const L := preload("res://worlds/books/frozen_clocks/frozen_clocks_layout.gd")
const ExitPage := preload("res://systems/world/book_exit.gd")
const Hidden := preload("res://systems/world/hidden_wall.gd")
const Marker := preload("res://systems/world/area_marker.gd")
const PagePickup := preload("res://systems/world/pickup.gd")

var switches := {}     # street, bridge, tower -> TimeSwitch
var people := {}       # moment id -> Townsperson
var bells: Array = []  # TowerBell, left to right
var door: ClockDoor
var great_clock: GreatClock
var torn_page: TornPage
var _rung: Array = []
var _zone := ""
var _talking := false

@onready var dialogue: DialogueBox = $UI/DialogueBox
@onready var touch: TouchControls = $UI/TouchControls
@onready var interactor: Interactor = $Interactor
@onready var machines: Node2D = $Machines   # behind the Wanderer
@onready var front: Node2D = $Front         # in front of him

func _ready() -> void:
	ground.assign(L.SOLID)
	width = L.WIDTH
	air = "archive"     # cold dust, slow; the Time wing's warm sand would not fit a town of cold light
	super._ready()
	var cam := wanderer.get_node("Camera") as Camera2D
	cam.limit_left = 0
	cam.limit_top = int(L.TOP)
	cam.limit_bottom = int(L.BOTTOM)
	for r in L.ONE_WAY:
		_one_way(r)
	_build_machines()
	_build_people()
	_build_tower()
	_build_secrets()
	var exit := ExitPage.new()
	exit.position = L.EXIT
	machines.add_child(exit)
	if is_complete():
		_add_top_exit()
	dialogue.finished.connect(_on_talk_finished)
	if not _event("arrived"):
		ProgressManager.set_event(book_id, "arrived", true)
		_say.call_deferred(DialogueLines.FROZEN_CLOCKS_ARRIVE)

func _draw() -> void:
	pass   # the town paints itself (TownPaint and FarPaint)

func _event(key: String) -> bool:
	return ProgressManager.book(book_id).events.get(key, false)

func _solved(key: String) -> bool:
	return ProgressManager.has(book_id, "puzzles", key)

func is_complete() -> bool:
	return ProgressManager.book(book_id).completed

func _one_way(r: Rect2) -> void:
	var b := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	c.one_way_collision = true
	b.add_child(c)
	machines.add_child(b)

func _switch(id: String, at: Vector2) -> TimeSwitch:
	var s := TimeSwitch.new()
	s.name = "Switch_" + id
	s.position = at
	machines.add_child(s)
	switches[id] = s
	return s

func _gear(sw: TimeSwitch, at: Vector2, r: float, teeth: int, speed: float) -> void:
	var g := MachineGear.new()
	g.position = at
	g.radius = r
	g.teeth = teeth
	g.speed = speed
	g._switch = sw
	machines.add_child(g)

func _platform(sw: TimeSwitch, r: Rect2, travel: Vector2, period: float, phase: float, profile: int, look: int) -> TimedPlatform:
	var p := TimedPlatform.new()
	p.position = r.position
	p.size = r.size
	p.travel = travel
	p.period = period
	p.phase = phase
	p.profile = profile
	p.look = look
	if sw:
		p.switch_path = NodePath("../" + String(sw.name))
	machines.add_child(p)
	return p

func _build_machines() -> void:
	# the clock street: the street clock's hand opens its door while it passes the top
	var street := _switch("street", L.STREET_SWITCH)
	door = ClockDoor.new()
	door.name = "StreetDoor"
	door.position = L.STREET_DOOR
	door.switch_path = NodePath("../Switch_street")
	machines.add_child(door)
	_gear(street, Vector2(2330, 520), 18.0, 8, 1.0)
	_gear(street, Vector2(2356, 480), 12.0, 6, -1.4)
	# the mechanical bridge: three plates come up out of the frozen canal in a wave
	var bridge := _switch("bridge", L.BRIDGE_SWITCH)
	for k in L.BRIDGE_PLATES.size():
		var p := _platform(bridge, Rect2(L.BRIDGE_PLATES[k], L.FLOOR + L.PLATE_DOWN, L.PLATE_W, 16), Vector2(0, -L.PLATE_DOWN), L.BRIDGE_PERIOD, -0.17 * k, TimedPlatform.Profile.PLATE, TimedPlatform.Look.PLATE)
		p.name = "Plate%d" % k
		p.fixed_key = "bridge"
	for g in [[Vector2(3520, 250), 46.0, 12, 0.5], [Vector2(3860, 210), 60.0, 14, -0.4], [Vector2(3700, 120), 30.0, 9, 0.8]]:
		_gear(bridge, g[0], g[1], g[2], g[3])
	# the fountain's water, stopped on its way down
	var water := FrozenWater.new()
	water.position = L.FOUNTAIN
	machines.add_child(water)

func _build_people() -> void:
	for id in L.MOMENTS:
		var m: Dictionary = L.MOMENTS[id]
		var p := Townsperson.new()
		p.name = "Person_" + id
		p.id = id
		p.kind = m.kind
		p.hour = m.time[0]
		p.minute = m.time[1]
		p.position = m.at
		machines.add_child(p)
		p.noticed.connect(_on_noticed)
		p.unchanged.connect(func(): $UI/HUD.show_title("يكرر الحركة نفسها"))
		people[id] = p

func _build_tower() -> void:
	var tower := _switch("tower", L.TOWER_SWITCH)
	var l1 := _platform(tower, L.LIFT_1, Vector2(0, -L.LIFT_1_RISE), 7.0, 0.0, TimedPlatform.Profile.LIFT, TimedPlatform.Look.LIFT)
	l1.name = "Lift1"
	var l2 := _platform(tower, L.LIFT_2, Vector2(0, -L.LIFT_2_RISE), 6.0, 0.5, TimedPlatform.Profile.LIFT, TimedPlatform.Look.LIFT)
	l2.name = "Lift2"
	for k in L.BEAMS.size():
		var r: Rect2 = L.BEAMS[k]
		# each beam waits inside the wall and slides out on its turn
		var inside := Rect2(Vector2(4420.0 - r.size.x - 10.0, r.position.y), r.size)
		var b := _platform(tower, inside, Vector2(r.position.x - inside.position.x, 0), L.BEAM_PERIOD, -0.25 * k, TimedPlatform.Profile.BEAM, TimedPlatform.Look.BEAM)
		b.name = "Beam%d" % k
		b.clip_x = 4420.0
	_gear(tower, Vector2(4920, L.TOP + 70.0), 44.0, 12, 0.3)
	_gear(tower, Vector2(4530, 540), 20.0, 8, -0.9)
	for k in L.STAIR.size():
		var r: Rect2 = L.STAIR[k]
		var inside := Rect2(Vector2(4420.0 - r.size.x - 10.0, r.position.y), r.size)
		var s := _platform(null, inside, Vector2(r.position.x - inside.position.x, 0), 1.0, 0.0, TimedPlatform.Profile.BEAM, TimedPlatform.Look.BEAM)
		s.name = "Stair%d" % k
		s.appear_key = "bells"
		s.clip_x = 4420.0
	for b in L.BELLS:
		var id: String = b[1]
		var bell := TowerBell.new()
		bell.position = Vector2(b[0], -320)
		bell.moment = id
		bell.hour = L.MOMENTS[id].time[0]
		bell.minute = L.MOMENTS[id].time[1]
		bell.lit = _solved(id)
		bell.sounding = _solved("bells")
		bell.rang.connect(_on_bell)
		machines.add_child(bell)
		bells.append(bell)
	great_clock = GreatClock.new()
	great_clock.position = Vector2(4820, -780)
	machines.add_child(great_clock)
	torn_page = TornPage.new()
	torn_page.position = L.TORN_PAGE
	torn_page.read.connect(_on_page_read)
	machines.add_child(torn_page)

func _build_secrets() -> void:
	for id in L.PAGES:
		var p := PagePickup.new()
		p.key = id
		p.position = L.PAGES[id]
		p.collected.connect(func(_k): Sound.play(&"pickup", L.PAGES[id]))
		machines.add_child(p)
	for s in [["cupboard", L.CUPBOARD], ["gears", L.HOLLOW]]:
		var r: Rect2 = s[1]
		var wall := Hidden.new()
		wall.key = s[0]
		wall.size = r.size
		wall.colour = Color(0.13, 0.1, 0.085) if s[0] == "cupboard" else Color(0.065, 0.07, 0.095)
		wall.position = Vector2(r.position.x, r.end.y)
		front.add_child(wall)
		var m := Marker.new()
		m.key = s[0]
		m.size = r.size - Vector2(60, 20)
		m.position = Vector2(r.get_center().x + 20, r.end.y)
		m.discovered.connect(func(_k):
			Sound.play(&"secret", wanderer.global_position)
			$UI/HUD.show_title("مكان مخفي"))
		machines.add_child(m)

func _add_top_exit() -> void:
	if machines.has_node("TopExit"):
		return
	var e := ExitPage.new()
	e.name = "TopExit"
	e.position = L.TORN_PAGE + Vector2(-90, 0)
	machines.add_child(e)

## where the Wanderer is, by place
func zone_at(p: Vector2) -> String:
	if p.x >= L.ZONES.tower[0] and p.y < -540.0:
		return "chamber"
	if p.x >= L.ZONES.gears[0] and p.x < L.ZONES.gears[1] and p.y > 620.0:
		return "gears"
	for z in L.ZONES:
		if z == "gears":
			continue
		if p.x >= L.ZONES[z][0] and p.x < L.ZONES[z][1]:
			return z
	return "gate"

func _process(_delta: float) -> void:
	var p := wanderer.global_position
	var z := zone_at(p)
	if z != _zone:
		_zone = z
		ProgressManager.mark(book_id, "areas", z)
		if L.TITLES.has(z):
			$UI/HUD.show_title(L.TITLES[z])
	if not _solved("bridge") and p.x > L.BRIDGE_DONE_X and p.y < L.FLOOR + 10.0 and p.x < L.ZONES.tower[1]:
		ProgressManager.mark(book_id, "puzzles", "bridge")
	# nothing in the town can be fallen out of, but just in case
	if p.y > L.BOTTOM + 200.0:
		wanderer.global_position = L.ENTRY
		wanderer.velocity = Vector2.ZERO
		wanderer.reset_physics_interpolation()

func _on_noticed(id: String) -> void:
	var n := 0
	for m in L.MOMENTS:
		if _solved(m):
			n += 1
	for b in bells:
		b.lit = _solved(b.moment)
	$UI/HUD.show_title("لاحظت اختلافاً: %d من %d" % [n, L.MOMENTS.size()])
	if n == L.MOMENTS.size() and not _event("noticed_all"):
		ProgressManager.set_event(book_id, "noticed_all", true)
		_say(DialogueLines.FROZEN_CLOCKS_NOTICED)

func _on_bell(bell: TowerBell) -> void:
	if _solved("bells"):
		Sound.play(&"armour", bell.global_position, 0.03, -2.0)
		return
	if not bell.lit:
		Sound.play(&"tap", bell.global_position, 0.02, -6.0)
		$UI/HUD.show_title("الجرس ساكت")
		return
	Sound.play(&"armour", bell.global_position, 0.03)
	if L.ORDER[_rung.size()] != bell.moment:
		# out of order: the round falls silent and starts again
		_rung.clear()
		for b in bells:
			b.sounding = false
		$UI/HUD.show_title("انقطع الرنين")
		return
	_rung.append(bell.moment)
	bell.sounding = true
	if _rung.size() == L.ORDER.size():
		ProgressManager.mark(book_id, "puzzles", "bells")
		Sound.play(&"reveal", great_clock.global_position)
		great_clock.nudge()
		$UI/HUD.show_title("انفتح الطريق للأعلى")
		var fx := get_tree().get_first_node_in_group("fx") as Fx
		if fx:
			fx.shake(4.0)

func _on_page_read() -> void:
	_say(DialogueLines.FROZEN_CLOCKS_PAGE)
	if not is_complete():
		ProgressManager.book(book_id).completed = true
		ProgressManager.set_event(book_id, "torn_page", true)
		_add_top_exit()

func _say(lines: Array) -> void:
	_talking = true
	wanderer.frozen = true
	interactor.blocked = true
	touch.visible = false
	dialogue.open(lines)

func _on_talk_finished() -> void:
	await get_tree().create_timer(0.25).timeout
	_talking = false
	wanderer.frozen = false
	interactor.blocked = false
	touch.visible = true
	if is_complete() and _zone == "chamber":
		$UI/HUD.show_title("اكتمل الكتاب")
