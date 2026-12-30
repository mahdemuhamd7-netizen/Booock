class_name BookWorld
extends Node2D
## Base for every book's world. Puts the Wanderer at the book's entry point, names the place in the HUD,
## and builds simple ground from `ground` rectangles. Each book's own scene adds its puzzles and secrets.

@export var book_id: StringName
@export var ground: Array[Rect2] = []
@export var ground_colour := Color(0.12, 0.1, 0.09)
@export var edge_colour := Color(0.97, 0.74, 0.44)
@export var sky_colour := Color(0.05, 0.045, 0.04)
@export var width := 2000.0
@export var landmark := ""              ## a picture of the book's own, seen far off from everywhere open in it
@export var landmark_tint := Color(0.5, 0.5, 0.5)

@onready var wanderer: Wanderer = $Wanderer
var _halls: Array[Node2D] = []
var _ways: Array[WayBetween] = []       ## where the floor rises or drops, from left to right
var _far: Node2D

## the name of the book's own sound, the same as its folder's
static func _voice(data: BookData) -> String:
	return String(data.world_scene).get_file().get_basename() if data.wing_id > 0 else ""

func _ready() -> void:
	var data := BookManager.get_book(book_id)
	if WorldManager.current_book == null:
		WorldManager.adopt(data)
	var entry := get_node_or_null(String(data.entry_point)) as Node2D
	if entry:
		wanderer.global_position = entry.global_position
		wanderer.reset_physics_interpolation()
	$UI/HUD.show_title(data.title)
	AbilityManager.apply(wanderer, $UI/TouchControls)
	# a book sounds and breathes like the wing it stands in; the test shelf like the hall
	var place := "wing%d" % data.wing_id if data.wing_id > 0 else "hall"
	Sound.ambience(place, _voice(data))
	var air := AreaAir.new()
	add_child(air)
	air.enter(place)
	add_child(Grade.new())
	Atmosphere.lay(self, wanderer, book_id, width)
	$UI/Fade.modulate.a = 0.0
	while has_node("Hall%d" % _halls.size()):
		_halls.append(get_node("Hall%d" % _halls.size()))
	while has_node("Way%d" % _ways.size()):
		_ways.append(get_node("Way%d" % _ways.size()))
	if landmark != "":
		_lay_landmark()
	if has_node("SealedDoor"):
		ProgressManager.marked.connect(_on_page)
		tree_exiting.connect(func(): ProgressManager.marked.disconnect(_on_page))
	if not _ways.is_empty():
		add_child(Follow.new())
	var cam := wanderer.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.limit_right = int(width)
		cam.zoom = Vector2.ONE * 1.25
		cam.reset_smoothing.call_deferred()
	for r in ground:
		var b := StaticBody2D.new()
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = r.size
		c.shape = s
		c.position = r.get_center()
		b.add_child(c)
		add_child(b)

## The floor's height at x, along the book's own way; over a rise or a drop, the floor before it.
func floor_at(x: float) -> float:
	var y := 600.0
	if x <= width:
		for w in _ways:
			if x >= w.position.x + WayBetween.WIDE:
				y = w.position.y + w.rise
	return y

## Which hall x is in: -1 before the first, and one more than the last past its end.
func hall_at(x: float, step: float) -> int:
	var k := -1
	while k + 1 < _halls.size() and x >= _halls[k + 1].position.x:
		k += 1
	if k == _halls.size() - 1:
		var end := _halls[k].position.x + step
		if not _ways.is_empty() and _ways[-1].position.x > _halls[k].position.x:
			end += WayBetween.WIDE
		if x >= end:
			return k + 1
	return k

## The book's far mark, and over it a light for each of its halls, lit as the hall is settled.
func _lay_landmark() -> void:
	var p := Parallax2D.new()
	p.z_index = -30
	p.scroll_scale = Vector2(0.03, 1)
	_far = Node2D.new()
	_far.draw.connect(_draw_landmark)
	p.add_child(_far)
	add_child.call_deferred(p)            # after the book's own sky
	ProgressManager.marked.connect(_on_far_changed)
	tree_exiting.connect(func(): ProgressManager.marked.disconnect(_on_far_changed))

## a hidden page taken: how many of the book's are found now
func _on_page(_id: StringName, list: String, value: String) -> void:
	var all: PackedStringArray = $SealedDoor.items
	if list == "items" and value in all:
		var got := Array(all).filter(func(k): return ProgressManager.has(book_id, "items", k)).size()
		$UI/HUD.tell(tr("صفحة مخفية: %d من %d") % [got, all.size()])

func _on_far_changed(_id: StringName, list: String, _value: String) -> void:
	if list == "puzzles":
		_far.queue_redraw()

func _draw_landmark() -> void:
	var foot := Vector2(840, 606)         # behind the houses, over their roofs
	Painted.stand(_far, Painted.of("res://worlds/books/%s/art/%%s.png" % scene_file_path.get_file().get_basename(), landmark), foot, 450.0, landmark_tint)
	var all := stations()
	for i in all.size():
		var at := foot + Vector2((i - (all.size() - 1) * 0.5) * 52.0, -376.0 + 8.0 * sin(i * 2.1))      # high, and still inside the lowest view
		var on := ProgressManager.has(book_id, "puzzles", all[i][1])
		if on:
			SoftGlow.paint(_far, at, 46.0, Color(1.0, 0.8, 0.45, 0.75))
		_far.draw_circle(at, 9.0, Color(0.12, 0.09, 0.08, 0.8))
		_far.draw_circle(at, 6.5, Color(1.0, 0.9, 0.62) if on else landmark_tint.lerp(Color(0.5, 0.45, 0.45), 0.4))

## Where each place of the book begins and the puzzle that settles it, in order. Most books are halls in a row.
func stations() -> Array:
	var all := []
	while has_node("Hall%d" % all.size()):
		var h := get_node("Hall%d" % all.size())
		all.append([h.position + Vector2(-60, -2), h.key])
	return all

## Coming back to a book left halfway: he stands at the first place not yet settled, not at the book's door.
func resume() -> void:
	if ProgressManager.book(book_id).completed:
		return
	var all := stations()
	var k := 0
	while k < all.size() and ProgressManager.has(book_id, "puzzles", all[k][1]):
		k += 1
	if k == 0 or k == all.size():
		return
	wanderer.global_position = all[k][0]
	wanderer.velocity = Vector2.ZERO
	wanderer.reset_physics_interpolation()
	wanderer.get_node("Camera").reset_smoothing.call_deferred()

func _draw() -> void:
	draw_rect(Rect2(-400, -600, width + 800, 2000), sky_colour)
	for r in ground:
		Textures.rect(self, r, ground_colour)
		draw_line(r.position, Vector2(r.end.x, r.position.y), edge_colour.darkened(0.4), 2.0)

## Keeps what is painted far behind level with the floor he is on, as the book rises and sinks.
class Follow extends Node:
	var _backs: Array[Parallax2D] = []
	var _y := NAN

	func _process(delta: float) -> void:
		var world := get_parent() as BookWorld
		if _backs.is_empty():
			for n in world.get_children():
				if n is Parallax2D:
					_backs.append(n)
		var x := world.wanderer.global_position.x
		var to := world.floor_at(x) - 600.0
		for w in world._ways:
			if x > w.position.x and x < w.position.x + WayBetween.WIDE:
				to = w.position.y + (w.high if world.wanderer.global_position.y < w.position.y + w.high + 90.0 else w.low) - 600.0
		_y = to if is_nan(_y) or absf(to - _y) > 700.0 else lerpf(_y, to, minf(1.0, delta * 5.0))
		for p in _backs:
			p.scroll_offset.y = _y
