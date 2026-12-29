class_name TaleArena
extends BookWorld
## Where the Severed Tale can be tried on its own, until the end of book 15 is built and it moves there. He has
## the dash here whatever he has earned, because he will by then.

var health: Health
var tale: SeveredTale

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
	Sound.ambience("deep")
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
	tale.calmed.connect(func(): $UI/HUD.show_title("اكتملت التجربة"))
	$UI/DialogueBox.finished.connect(_talked)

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

func _draw() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for r in ground:
		Painted.ground(self, r, SeveredTale.ART, "leaves", "spines", Color(0.62, 0.52, 0.48))
