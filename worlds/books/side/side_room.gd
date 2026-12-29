class_name SideRoom
extends Node2D
## A room off a book's own way, reached by a WayDoor: another puzzle for whoever is stuck at a hard one, or
## the book's hardest, behind its hidden pages. It stands past the world's right edge; each room builds its
## puzzle in _build(), moves it in _tick() and draws it in _paint().

const GOLD := WayDoor.GOLD
const WOOD := Color(0.34, 0.24, 0.17)
const PAPER := Color(0.93, 0.89, 0.8)

@export var key := ""                         ## what the save knows it by
@export var title := ""
@export var length := 1280.0
@export var pages := 0                        ## a secret room: how many pages join at its end
@export var wall := Color(0.17, 0.14, 0.14)
var world: BookWorld
var joined := 0.0
var gaze := 0.0          ## how far up the view is raised, for a room that is climbed
var _t := 0.0
var _inside := false

func _ready() -> void:
	world = get_parent() as BookWorld
	joined = 1.0 if is_solved() else 0.0
	_build()

func _build() -> void:
	pass

func _tick(_delta: float) -> void:
	pass

func _paint() -> void:
	pass

func is_solved() -> bool:
	return ProgressManager.has(world.book_id, "puzzles", key)

func solve() -> void:
	if is_solved():
		return
	ProgressManager.mark(world.book_id, "puzzles", key)
	Sound.play(&"secret" if pages > 0 else &"reveal", world.wanderer.global_position + Vector2(0, -60))
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(world.wanderer.global_position + Vector2(0, -60), 24, GOLD, 60.0)

func _say(lines: Array) -> void:
	world.call("say" if world.has_method("say") else "_say", lines)

## where the Wanderer stands, from here
func at() -> Vector2:
	return world.wanderer.global_position - global_position

func inside() -> bool:
	return at().x > 0.0 and at().x < length

func spot(pos: Vector2, prompt: String, fn: Callable, reach := 40.0) -> Interactable:
	var i := Interactable.new()
	i.prompt = prompt
	i.reach = reach
	i.footing = true          # or a jump would take what is a storey up
	i.position = pos
	add_child(i)
	i.used.connect(func(_by): fn.call())
	return i

func guide(topic: String, x: float) -> void:
	var g := GuideNote.new()
	g.topic = topic
	g.position = Vector2(x, 0)
	add_child(g)

func box(body: PhysicsBody2D, r: Rect2, one_way := false) -> CollisionShape2D:
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	c.one_way_collision = one_way
	body.add_child(c)
	return c

func _physics_process(delta: float) -> void:
	_t += delta
	if inside() != _inside:
		create_tween().tween_property(world.wanderer.get_node("Camera"), "offset:y", 0.0 if _inside else -gaze, 0.5)
		if not _inside:
			world.get_node("UI/HUD").show_title(title)
	_inside = inside()
	joined = move_toward(joined, 1.0 if is_solved() else 0.0, delta * 0.7)
	_tick(delta)
	if _inside:
		queue_redraw()

func _draw() -> void:
	if world.has_method("region"):
		Strata.wall(self, Rect2(0, -640, length, 640), wall, world.region())
	else:
		Textures.rect(self, Rect2(0, -640, length, 640), wall, 0.3)
	var x := 160.0
	while x < length:                 # piers along the wall, and the dark between them
		Painted.slab(self, Rect2(x - 9, -640, 18, 640), Color(wall.lightened(0.05), 0.7))
		Painted.slab(self, Rect2(x + 9, -640, 5, 640), Color(0, 0, 0, 0.18))
		x += 320.0
	Painted.slab(self, Rect2(0, -14, length, 14), Color(0, 0, 0, 0.2))
	_paint()

## the hidden pages on the wall at a secret room's end: torn apart until its puzzle is settled, then one leaf
func sheet(c: Vector2) -> void:
	SoftGlow.paint(self, c, 60.0 + 50.0 * joined, Color(GOLD, 0.12 + 0.25 * joined))
	var h := 72.0 / pages
	for i in pages:
		var apart := (1.0 - smoothstep(0.0, 1.0, joined)) * 10.0
		var o := c + Vector2(sin(i * 2.4) * apart, -36.0 + (i - (pages - 1) * 0.5) * apart + i * h)
		Painted.slab(self, Rect2(o + Vector2(-24, 0), Vector2(48, h)), PAPER.darkened(0.12 * (1.0 - joined)))
		for k in int(h / 8.0):
			draw_line(o + Vector2(-17, 5 + k * 8), o + Vector2(17 - 6 * (k % 2), 5 + k * 8), Color(0.24, 0.17, 0.12, 0.7), 1.2)
