class_name TaleArena
extends BookWorld
## Behind the last of the seven doors, at the end of book 15: the Severed Tale. When it is calm, the book is done.

var health: Health
var tale: SeveredTale
var _done := false

func _ready() -> void:
	var back := Parallax2D.new()
	back.scroll_scale = Vector2(0.05, 1)
	back.z_index = -30
	var sky := Node2D.new()
	sky.draw.connect(func():
		Painted.sky(sky, preload("res://worlds/books/severed_tale/art/sky.webp"), Color(0.07, 0.028, 0.045), -250.0)
		# the last light lies along the floor, so his dark cloak stands out against it
		var low := Color(0.86, 0.42, 0.22, 0.6)
		var none := Color(low, 0.0)
		sky.draw_polygon(PackedVector2Array([Vector2(-600, 330), Vector2(3400, 330), Vector2(3400, 600), Vector2(-600, 600)]), PackedColorArray([none, none, low, low])))
	back.add_child(sky)
	add_child(back)
	super()
	Sound.ambience("tale")
	var cam: Camera2D = wanderer.get_node("Camera")
	cam.zoom = Vector2.ONE
	cam.limit_left = -200                       # the walls are seen whole, and no corner of the floor lies under a button
	cam.limit_right = int(width) + 200
	wanderer.dash_unlocked = true
	$UI/TouchControls.set_dash_visible(true)
	health = Health.new(wanderer)
	$UI.add_child(health)
	tale = SeveredTale.new(wanderer, health)
	tale.position = Vector2(0, 600)
	add_child(tale)
	move_child(tale, wanderer.get_index())      # behind him
	tale.calmed.connect(_calmed)
	$UI/DialogueBox.finished.connect(_talked)

func _calmed() -> void:
	ProgressManager.book(book_id).completed = true
	ProgressManager.save_game()
	_done = true
	Sound.ambience("wing5", "seven_doors")
	await get_tree().create_timer(2.4, false).timeout      # it is let come to rest before anyone speaks
	_say(DialogueLines.DOORS_END)

func _say(lines: Array) -> void:
	wanderer.frozen = true
	$Interactor.blocked = true
	$UI/TouchControls.visible = false
	$UI/DialogueBox.open(lines)

func _talked() -> void:
	await get_tree().create_timer(0.25).timeout
	wanderer.frozen = false
	$Interactor.blocked = false
	$UI/TouchControls.visible = true
	if _done:
		_done = false
		$UI/HUD.show_title("اكتمل الكتاب")

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for r in ground:
		Painted.ground(self, r, SeveredTale.ART, "leaves", "spines", Color(0.62, 0.52, 0.48))
