class_name LampCord
extends Interactable
## A cord that lights a lamp hung out of reach. His shadow rises where he stands with the cord in his hand,
## not under the lamp. A cord may also put the lamp out, and the shadow with it, or light several at once, each
## with a shadow of its own.

var lamp: ShadowLamp
var puts_out := true
var others: Array = []
var _t := 0.0

func _init(at := Vector2.ZERO, l: ShadowLamp = null, out := true, more: Array = []) -> void:
	position = at
	lamp = l
	puts_out = out
	others = more
	for o: ShadowLamp in [l] + more:
		if o:
			o.cord = self

func _ready() -> void:
	reach = 30.0
	reach_up = 60.0

func use(by: Node) -> void:
	var w := lamp.world()
	if puts_out and lamp.is_lit():
		w.shade.fade()
	else:
		w.light(lamp)
		for o: ShadowLamp in others:
			w.light(o)
	Sound.play(&"lantern", global_position + Vector2(0, -80))
	used.emit(by)

func _process(delta: float) -> void:
	_t += delta
	prompt = "أطفئ الفانوس" if puts_out and lamp.is_lit() else ("أشعل الفوانيس" if others else "أشعل الفانوس")
	if OnScreen.near(self, 400.0):
		queue_redraw()

func _draw() -> void:
	var sway := sin(_t * 1.1) * 2.0
	var col := Color(0.55, 0.46, 0.36)
	draw_line(Vector2(0, -210), Vector2(sway, -66), col, 2.5)
	if highlighted or lamp.is_lit():
		SoftGlow.paint(self, Vector2(sway, -56), 34.0, Color(LivingShadow.LAMP, 0.45 if highlighted else 0.25))
	draw_colored_polygon(PackedVector2Array([Vector2(sway - 5, -66), Vector2(sway + 5, -66), Vector2(sway + 8, -46), Vector2(sway - 8, -46)]), LivingShadow.LAMP.darkened(0.1 if lamp.is_lit() else 0.45))
