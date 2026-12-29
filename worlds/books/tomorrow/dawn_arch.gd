class_name DawnArch
extends Interactable
## The dawn arch: a stone arch with the first light of tomorrow in it. Through it, the Wanderer walks into
## the tomorrow of the place he stands in, as his choices today have made it; through it again, back to
## today, where things can still be changed.

const DAWN := Tomorrow.DAWN
const NIGHT := Tomorrow.NIGHT
const STONE := Color(0.32, 0.3, 0.36)
var to := Callable()      ## leads here instead of between today and tomorrow
var words := ""
var _t := 0.0

func _ready() -> void:
	reach = 44.0
	reach_up = 90.0
	_name()

func _name() -> void:
	var w := get_tree().get_first_node_in_group("tomorrow") as Tomorrow
	if to.is_valid():
		prompt = words
		return
	prompt = "ارجع لليوم" if w and w.ahead else "اعبر للغد"

func use(by: Node) -> void:
	var w := get_tree().get_first_node_in_group("tomorrow") as Tomorrow
	if to.is_valid():
		to.call()
	elif w:
		w.cross()
	used.emit(by)

func _process(delta: float) -> void:
	_t += delta
	_name()
	if OnScreen.near(self, 700.0):
		queue_redraw()

func _draw() -> void:
	var w := get_tree().get_first_node_in_group("tomorrow") as Tomorrow
	var going := NIGHT if w and w.ahead else DAWN
	# the light inside: tomorrow's dawn from today, tonight's blue from tomorrow
	var inner := PackedVector2Array()
	for i in 13:
		var a := PI + i * PI / 12.0
		inner.append(Vector2(cos(a) * 30.0, -118.0 + sin(a) * 30.0))
	inner.append(Vector2(30, 0))
	inner.append(Vector2(-30, 0))
	Painted.cut(self, inner, Color(going, 0.32 + 0.08 * sin(_t * 1.8)))
	SoftGlow.paint(self, Vector2(0, -80), 90.0 + (14.0 if highlighted else 0.0), Color(going, 0.22))
	for k in 5:
		var y := -10.0 - k * 22.0 - fmod(_t * 18.0 + k * 9.0, 22.0)
		draw_circle(Vector2(sin(_t + k) * 14.0, y), 1.6, Color(going.lightened(0.3), 0.6))
	# the stones of the arch
	for side: float in [-1.0, 1.0]:
		Painted.slab(self, Rect2(side * 30.0 - (12.0 if side < 0.0 else 0.0), -118, 12, 118), STONE)
		for k in 5:
			draw_line(Vector2(side * 30.0 - (12.0 if side < 0.0 else 0.0), -20.0 - k * 22.0), Vector2(side * 30.0 + (0.0 if side < 0.0 else 12.0), -20.0 - k * 22.0), STONE.darkened(0.3), 1.5)
	draw_arc(Vector2(0, -118), 36.0, PI, TAU, 18, STONE, 12.0)
	draw_circle(Vector2(0, -156), 5.0, Color(going, 0.9))
