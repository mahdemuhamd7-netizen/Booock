class_name LastLight
extends BookWorld
## Book 5, "الضوء الأخير": one great lighthouse, climbed from inside. Light is scarce and does not wipe the dark
## away: what a flame reaches is there, what it does not reach is not. Floors stand one over another and are
## walked there and back (docs/BOOK5_LAST_LIGHT.md). The narrator's lines are the story file's own sentences.

const ART := "res://worlds/books/last_light/art/%s.png"
const FLAME := Color(1.0, 0.68, 0.34)
const FOAM := Color(0.5, 0.74, 0.74)
const INK := Color(0.02, 0.04, 0.055)
const STOREY := 700.0          # from one floor to the next
const WELL := 350.0            # the stair's width, at either side of the floors
## each floor's name, and the puzzle that settles it
const PLACES := [["أول شعلة", "first"], ["شعلتان", "two"], ["الجدار الكذاب", "wall"],
	["الثلج والحبل", "ice"], ["الصحن النحاس", "dish"], ["الذي يمشي في الظلام", "statue"], ["المنارة الأخيرة", "ending"]]
const LAST := 6                # the last lighthouse, four storeys in one
const LAST_HIGH := 1020.0

var _place := -1
var _talking := false
var _done := false
var _queue: Array = []
var _stairs: Array[Rect2] = []

func _enter_tree() -> void:
	ground = ground.duplicate()          # its floors add their own stones to it, before the world lays them

func _ready() -> void:
	for k in PLACES.size() - 1:
		_stair(width - WELL if k % 2 == 0 else 0.0, 600.0 - k * STOREY)
	super()
	var f: LightFloor = $Floor6
	f.add_child(LightKeeper.new(f, Vector2(40, 0)))
	f.add_child(GreatLamp.new(f, Vector2(LightFloor.LONG + 200.0, -LightFloor.UP * (f.levels - 1))))
	wanderer.get_node("Camera").zoom = Vector2.ONE
	$UI/DialogueBox.finished.connect(_on_talk_finished)

func region() -> Strata.Kind:
	return Strata.Kind.TOWER

## the steps up the side of the tower, from a floor at y to the next
func _stair(x: float, y: float) -> void:
	var b := StaticBody2D.new()
	add_child(b)
	for k in range(1, 11):
		var r := Rect2(x + (92.0 if k % 2 else 180.0), y - k * 70.0, 78, 14)
		if k == 10:
			r = Rect2(x + 90.0, y - STOREY, 170, 16)
		var c := CollisionShape2D.new()
		c.shape = RectangleShape2D.new()
		c.shape.size = r.size
		c.position = r.get_center()
		c.one_way_collision = true
		b.add_child(c)
		_stairs.append(r)

## each floor is reached from the stair below it
func stations() -> Array:
	return range(PLACES.size()).map(func(k): return [Vector2((width - WELL if k % 2 else 0.0) + 175.0, 598.0 - k * STOREY), PLACES[k][1]])

func solved(i: int) -> bool:
	return ProgressManager.has(book_id, "puzzles", PLACES[i][1])

func mark(i: int) -> void:
	ProgressManager.mark(book_id, "puzzles", PLACES[i][1])

func event(k: String) -> bool:
	return ProgressManager.book(book_id).events.get(k, false)

func set_event(k: String) -> void:
	ProgressManager.set_event(book_id, k, true)

## which floor he is on
func place() -> int:
	return clampi(floori((610.0 - wanderer.global_position.y) / STOREY), 0, PLACES.size() - 1)

func say(lines: Array) -> void:
	if _talking:
		_queue.append(lines)
		return
	_talking = true
	wanderer.frozen = true
	$Interactor.blocked = true
	$UI/TouchControls.visible = false
	$UI/DialogueBox.open(lines)

func _say(lines: Array) -> void:
	say(lines)

func talking() -> bool:
	return _talking

func _on_talk_finished() -> void:
	await get_tree().create_timer(0.25).timeout
	_talking = false
	if not _queue.is_empty():
		say(_queue.pop_front())
		return
	wanderer.frozen = false
	$Interactor.blocked = false
	$UI/TouchControls.visible = true
	if _done:
		_done = false
		$UI/HUD.show_title("اكتمل الكتاب")

## the lamp is lit: he had no whole answer to give
func lit() -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.shake(4.0)
	say(DialogueLines.LIGHT_LIT)

func end() -> void:
	say(DialogueLines.LIGHT_END)
	if not ProgressManager.book(book_id).completed:
		ProgressManager.book(book_id).completed = true
		ProgressManager.save_game()
		_done = true

## the dark gives him back beside the holder at `to`
func back(to: Vector2) -> void:
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(wanderer.global_position + Vector2(0, -30), 16, FOAM, 30.0)
	wanderer.global_position = to + Vector2(0, -2)
	wanderer.velocity = Vector2.ZERO
	wanderer.reset_physics_interpolation()
	Sound.play(&"shuffle", to, 0.05, -2.0)

func _process(_delta: float) -> void:
	if wanderer.global_position.x > width:          # in a room off the way: it names itself (SideRoom)
		_place = -1
		return
	if place() == _place or not wanderer.is_on_floor():
		return
	_place = place()
	$UI/HUD.show_title(PLACES[_place][0])
	if _place == 0 and not event("arrived"):
		set_event("arrived")
		say(DialogueLines.LIGHT_ARRIVE)
	elif _place == 2 and not event("drawings"):
		set_event("drawings")
		say(DialogueLines.LIGHT_DRAWINGS)
	elif _place == LAST and not event("keeper"):
		set_event("keeper")
		say(DialogueLines.LIGHT_KEEPER)

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var top := 600.0 - LAST * STOREY - LAST_HIGH
	Painted.tile(self, Painted.of(ART, "course"), Rect2(0, top, width, 1000.0 - top), Color(0.8, 0.86, 0.92))
	for k in PLACES.size():
		var y := 600.0 - k * STOREY
		var high := LAST_HIGH if k == LAST else 600.0
		for i in 5:
			for up: float in ([60.0, 540.0] if k == LAST else [60.0]):
				Painted.stand(self, Painted.of(ART, "window"), Vector2(WELL + 250.0 + i * 400.0 + (k % 2) * 90.0, y - up), 330.0, Color(0.62, 0.68, 0.74))
		for i in 6:                       # ribs of the tower, each a little darker toward its sides
			var x := WELL + i * 420.0
			draw_rect(Rect2(x - 13, y - high, 26, high), Color(0.045, 0.09, 0.11, 0.85))
			draw_rect(Rect2(x - 13, y - high, 2, high), Color(FOAM, 0.16))
		draw_polygon(PackedVector2Array([Vector2(0, y - high), Vector2(width, y - high), Vector2(width, y - high + 220), Vector2(0, y - high + 220)]), PackedColorArray([Color(INK, 0.85), Color(INK, 0.85), Color(INK, 0), Color(INK, 0)]))
	for r in ground:
		Strata.lay(self, r, region())
	for r in _stairs:
		Painted.plank(self, r, Color(0.78, 0.86, 0.9))
		Painted.edge(self, r.position, r.size.x)

## a flame burning on `at`, `k` its size; `off` keeps two of them from moving as one
static func flame(c: CanvasItem, at: Vector2, k: float, off := 0.0) -> void:
	var t := Time.get_ticks_msec() * 0.001 + off
	SoftGlow.paint(c, at + Vector2(0, -8), (96.0 + 5.0 * sin(t * 9.0)) * k, Color(FLAME, 0.5))
	for layer: Array in [[1.0, Color(0.95, 0.42, 0.16)], [0.66, FLAME.lightened(0.15)], [0.34, Color(1.0, 0.95, 0.8)]]:
		var s: float = layer[0] * k
		var pts := PackedVector2Array()
		for i in 13:                  # up one side and down the other, the tip leaning as it burns
			var u := i / 12.0
			var up := sin(u * PI)
			var lean := up * up * (sin(t * 7.0) * 3.0 + sin(t * 13.0) * 1.6)
			pts.append(at + Vector2(-cos(u * PI) * 9.0 * (1.0 - up * 0.25) + lean, 3.0 - pow(up, 1.6) * (27.0 + 3.0 * sin(t * 11.0))) * s)
		c.draw_colored_polygon(pts, layer[1])
