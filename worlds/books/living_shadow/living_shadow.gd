class_name LivingShadow
extends BookWorld
## Book 4, "الظل الحي": a town that does not trust the light. A lamp lit wakes the Wanderer's own shadow, and
## it does again whatever he did, a few seconds late: his steps, not his place. It walks where he cannot (the
## dark, the shadows of things, through bars), he walks where there is light. Places are built one after
## another (docs/BOOK4_LIVING_SHADOW.md). The narrator's lines are the story file's own sentences.

const LAMP := Color(1.0, 0.78, 0.46)
const SHADE := Color(0.62, 0.48, 0.95)      # the edge of a shadow that moves by itself
## collision: what both stand on, what is there for him alone, what is there for his shadow alone
const BOTH := 1
const HIS := 16
const SHADES := 32
const SWALLOW := 0.3                        # how long the dark takes to close over him
## where each place begins, its name, and the puzzle that settles it
const PLACES := [[0.0, "باب المدينة", "wait"], [2640.0, "جسر من ظل", "bridge"], [5060.0, "البابان", "doors"],
	[7000.0, "الظل الكبير", "great"], [9200.0, "بلا ضوء", "unlit"], [10200.0, "درج النفس", "stair"],
	[12000.0, "ظلال أطول من البيوت", "taller"], [14300.0, "ظل بلا صاحب", "ownerless"], [16950.0, "الشيء المفقود", "ending"]]

var shades: Array[Shade] = []               ## his shadow, and the others that a cord may wake with it
var shade: Shade:
	get:
		return twin(0)
var lamp: ShadowLamp:                       ## the lamp his shadow lives by just now
	get:
		return shade.lamp
var darks: Array[DarkPatch] = []
var safe := Vector2.ZERO                    # the last lit ground he stood on
var _in_dark := 0.0
var _place := -1
var _talking := false
var _queue: Array = []

func _enter_tree() -> void:
	add_to_group("living_shadow")      # before its places build themselves

func _ready() -> void:
	super()
	wanderer.collision_mask |= HIS
	wanderer.get_node("Camera").zoom = Vector2.ONE
	safe = wanderer.global_position
	$UI/DialogueBox.finished.connect(_on_talk_finished)
	twin(0)

## how this town is built
func region() -> Strata.Kind:
	return Strata.Kind.MIRROR

func solved(i: int) -> bool:
	return ProgressManager.has(book_id, "puzzles", PLACES[i][2])

func mark(i: int) -> void:
	ProgressManager.mark(book_id, "puzzles", PLACES[i][2])

func event(k: String) -> bool:
	return ProgressManager.book(book_id).events.get(k, false)

func set_event(k: String) -> void:
	ProgressManager.set_event(book_id, k, true)

func place() -> int:
	var i := PLACES.size() - 1
	while i > 0 and wanderer.global_position.x < PLACES[i][0]:
		i -= 1
	return i

## his k-th shadow; most places wake only the first
func twin(k: int) -> Shade:
	while shades.size() <= k:
		var s := Shade.new()
		s.world = self
		shades.append(s)
		if is_node_ready():
			add_child(s)
		else:
			add_child.call_deferred(s)      # the places ask for theirs while the world is still being built
	return shades[k]

## everyone who can stand on a stone: him, and those of his shadows that are awake
func bodies() -> Array[CharacterBody2D]:
	var all: Array[CharacterBody2D] = [wanderer]
	for s in shades:
		if s.alive:
			all.append(s)
	return all

## Lighting a lamp puts out the one before it, and his shadow rises from where he stands.
func light(l: ShadowLamp) -> void:
	for s in shades:
		if s.alive and (s == l.whose or l.whose == null or not s.lamp.with(l)):
			s.fade()
	var s: Shade = l.whose if l.whose else shade
	s.lamp = l
	s.rise(l.delay)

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

func in_dark(p: Vector2) -> bool:
	for d in darks:
		if not d.lit and d.area.has_point(p):
			return true
	return false

func _physics_process(delta: float) -> void:
	var at := wanderer.global_position
	if in_dark(at + Vector2(0, -20)):
		_in_dark += delta
		if _in_dark > SWALLOW:
			_back()
	else:
		_in_dark = 0.0
		if at.y > 960.0:
			_back()
		elif wanderer.is_on_floor() and _firm(at):
			safe = at

## ground that will still be there: the book's own, not a bridge that a plate holds up, nor a dark strip lit
## for a moment
func _firm(at: Vector2) -> bool:
	for d in darks:
		if d.area.grow(6.0).has_point(at + Vector2(0, -20)):
			return false
	for r in ground:
		if absf(r.position.y - at.y) < 4.0 and at.x > r.position.x + 12.0 and at.x < r.end.x - 12.0:
			return true
	return false

func _back() -> void:
	_in_dark = 0.0
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(wanderer.global_position + Vector2(0, -30), 16, SHADE, 30.0)
	wanderer.global_position = safe
	wanderer.velocity = Vector2.ZERO
	wanderer.reset_physics_interpolation()
	Sound.play(&"shuffle", safe, 0.05, -2.0)

func _process(_delta: float) -> void:
	if wanderer.global_position.x > width:          # in a room off the way: it names itself (SideRoom)
		_place = -1
		return
	if place() != _place:
		_place = place()
		$UI/HUD.show_title(PLACES[_place][1])
		# two of the streets run over another: the view goes down to hold both
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(wanderer.get_node("Camera"), "offset:y", {2: 95.0, 5: 150.0, 6: -150.0, 7: 120.0}.get(_place, 0.0), 0.8)
		# and nothing in front may hide the lower one
		create_tween().tween_property($Front, "modulate:a", 0.0 if _place in [2, 5, 7] else 1.0, 0.4)
		if _place == 0 and not event("arrived") and not _talking:
			set_event("arrived")
			say(DialogueLines.SHADOW_ARRIVE)
		elif _place == 1 and not event("light"):
			set_event("light")
			say(DialogueLines.SHADOW_LIGHT)
		elif _place == 2 and not event("not_beasts"):
			set_event("not_beasts")
			say(DialogueLines.SHADOW_NOT_BEASTS)
		elif _place == 7 and not event("alone"):
			set_event("alone")
			say(DialogueLines.SHADOW_ALONE)

func _draw() -> void:
	var sk := Sketch.new()
	var lips := Sketch.new()
	for r in ground:
		Strata.lay(self, sk, r, ground_colour, region())
		if r.size.x < 70.0 and r.size.y > 200.0:
			continue
		lips.rect(Rect2(r.position, Vector2(r.size.x, 4)), edge_colour.darkened(0.45))
		lips.line(r.position, Vector2(r.end.x, r.position.y), edge_colour, 2.0)
	sk.flush(self, "ground")
	lips.flush(self, "lips")
