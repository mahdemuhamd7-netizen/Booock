extends Node2D
## Stage 1: the library heart. Walk, jump, and talk to the Index Keeper.

@onready var wanderer: Wanderer = $Wanderer
@onready var keeper: Keeper = $Keeper
@onready var dialogue: DialogueBox = $UI/DialogueBox
@onready var touch: TouchControls = $UI/TouchControls
@onready var fade: ColorRect = $UI/Fade

func _ready() -> void:
	keeper.player_near_changed.connect(touch.set_talk_visible)
	dialogue.finished.connect(_on_talk_finished)
	create_tween().tween_property(fade, "modulate:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	if "--demo" in OS.get_cmdline_user_args():
		add_child(load("res://tests/demo_driver.gd").new())

func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("interact") and keeper.player_near and not wanderer.frozen:
		start_talk()

func start_talk() -> void:
	wanderer.start_interact()
	wanderer.frozen = true
	touch.visible = false
	_frame_talk(true)
	keeper.face(wanderer.global_position.x)
	keeper.talking = true
	dialogue.open(DialogueLines.CHAPTER_1)

func _on_talk_finished() -> void:
	# a short pause so the tap that closed the talk does not also jump or reopen it
	await get_tree().create_timer(0.25).timeout
	wanderer.frozen = false
	keeper.talking = false
	_frame_talk(false)
	touch.visible = true

## the camera leans in on the two of them while they talk
func _frame_talk(on: bool) -> void:
	var cam: Camera2D = wanderer.get_node("Camera")
	var mid := (keeper.global_position.x - wanderer.global_position.x) * 0.5
	# let the camera go below the room edge so the two stay above the dialogue box
	cam.limit_bottom = 900 if on else 720
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cam, "zoom", Vector2.ONE * (1.6 if on else 1.0), 0.8)
	t.tween_property(cam, "offset", Vector2(mid, 24) if on else Vector2.ZERO, 0.8)
