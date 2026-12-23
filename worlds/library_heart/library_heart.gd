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
	wanderer.frozen = true
	touch.visible = false
	keeper.face(wanderer.global_position.x)
	keeper.talking = true
	dialogue.open(DialogueLines.CHAPTER_1)

func _on_talk_finished() -> void:
	# a short pause so the tap that closed the talk does not also jump or reopen it
	await get_tree().create_timer(0.25).timeout
	wanderer.frozen = false
	keeper.talking = false
	touch.visible = true
