class_name WingSeal
extends Interactable
## The seal across a wing's door: a pale sheet of stone carrying the wing's mark. It blocks the way
## until the wing opens (the wing before it is finished), then cracks and falls away once, when the
## Wanderer comes near, and stays gone. Reading it says what opens it.

signal broke(id: int)

const W := 34.0
## The seal fills the wing from floor to ceiling, so there is no gap above it to jump through.
## The wing sets this to its own height before the seal is added.
var H := 520.0
const PALE := Color(0.82, 0.79, 0.73)

var wing: WingData
var _body: StaticBody2D
var _shape: CollisionShape2D
var _break := -1.0     # -1 whole, 0..1 breaking, >= 1 gone
var _t := 0.0

func _ready() -> void:
	prompt = "المس الجدار" if wing.id == 6 else "اقرأ الختم"
	reach = 90.0
	reach_up = 90.0
	_body = StaticBody2D.new()
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(W, H)
	_shape.shape = r
	_shape.position = Vector2(0, -H * 0.5)
	_body.add_child(_shape)
	add_child(_body)
	if LibraryManager.seal_broken(wing.id):
		_gone()

func is_whole() -> bool:
	return _break < 0.0

func is_gone() -> bool:
	return _break >= 1.0

## What the seal says when read.
func text() -> String:
	if wing.id == 6:
		return tr("جدار أبيض لا يحمل اسماً. ينشقّ بعد أن تكتمل الكتب الخمسة عشر.")
	var before := BookManager.wing(wing.id - 1)
	return tr("ختم %s. ينفتح هذا الجناح بعد أن تكتمل كتب %s الثلاثة.") % [wing.display_name(), before.display_name() if before else ""]

## Starts the seal giving way (also used by tests and the demo).
func crack() -> void:
	if _break < 0.0:
		_break = 0.0
		Sound.play(&"seal_crack", global_position + Vector2(0, -H * 0.4))
		enabled = false
		highlighted = false

func _gone() -> void:
	_break = 1.0
	enabled = false
	_shape.set_deferred("disabled", true)
	visible = false

func _process(delta: float) -> void:
	_t += delta
	if _break < 0.0:
		if LibraryManager.wing_open(wing.id):
			var w := get_tree().get_first_node_in_group("wanderer") as Node2D
			if w and absf(w.global_position.x - global_position.x) < 200.0 and absf(w.global_position.y - global_position.y) < 200.0:
				crack()
	elif _break < 1.0:
		var was := _break
		_break = minf(1.0, _break + delta / 1.6)
		if _break < 0.7 and randf() < delta * 26.0:   # chips and sparks while it cracks
			var chips := get_tree().get_first_node_in_group("fx") as Fx
			if chips:
				var at := global_position + Vector2(randf_range(-W, W) * 0.5, -H * randf())
				chips.shards(Rect2(at, Vector2(4, 4)), 2, PALE.darkened(0.3), Vector2.ZERO)
				chips.sparks(at, Vector2.ZERO, 3, wing.colour.lightened(0.4), 140.0)
				chips.shake(2.0 + 3.0 * _break)
		if was < 0.7 and _break >= 0.7:
			var fx := get_tree().get_first_node_in_group("fx") as Fx
			if fx:
				var mid := global_position + Vector2(0, -H * 0.55)
				fx.scatter(global_position, H, 40)
				fx.shards(Rect2(global_position + Vector2(-W * 0.5, -H), Vector2(W, H)), 60, PALE.darkened(0.3), Vector2(0, -40))
				fx.flash(mid, 340.0, wing.colour.lightened(0.3), 0.8)
				fx.ring(mid, 190.0, wing.colour.lightened(0.3), false, 0.7)
				fx.motes(mid, 26, wing.colour.lightened(0.3), 90.0)
				fx.letters(mid, 12, wing.colour.lightened(0.3), 80.0)
				fx.shake(11.0)
			Sound.play(&"seal_break", global_position + Vector2(0, -H * 0.4), 0.0)
			_shape.set_deferred("disabled", true)
		if _break >= 1.0:
			LibraryManager.break_seal(wing.id)
			_gone()
			broke.emit(wing.id)
	if OnScreen.near(self, 600.0):
		queue_redraw()

func _draw() -> void:
	if wing == null or is_gone():
		return
	var col := wing.colour
	var k := maxf(_break, 0.0)
	var shake := Vector2(sin(_t * 70.0) * 3.0 * k, 0) if k > 0.0 and k < 0.7 else Vector2.ZERO
	var fall := 0.0 if k < 0.7 else (k - 0.7) / 0.3
	var a := 1.0 - fall
	var r := Rect2(Vector2(-W * 0.5, -H) + shake + Vector2(0, fall * 30.0), Vector2(W, H))
	if wing.id == 6:             # a blank white wall with no name; when it opens, a crack runs down it
		draw_rect(r, Color(0.93, 0.92, 0.89, a))
		draw_rect(Rect2(r.position, Vector2(4, H)), Color(1, 1, 1, a))
		if highlighted:
			draw_rect(r.grow(3), Color(1, 1, 1, 0.35 * a), false, 3.0)
		if k > 0.0:
			var line := PackedVector2Array()
			for i in 15:
				line.append(r.position + Vector2(W * 0.5 + sin(i * 2.7) * 9.0, H * minf(1.0, k * 1.5) * i / 14.0))
			draw_polyline(line, Color(0.08, 0.07, 0.1, a), 2.0 + 7.0 * k, true)
		return
	draw_rect(r, PALE.darkened(0.25) * Color(1, 1, 1, a))
	draw_rect(r.grow(-4), PALE.darkened(0.4) * Color(1, 1, 1, a))
	# the wing's mark: a ring with a stroke for each book, glowing faintly
	var c := r.position + Vector2(W * 0.5, H - 186.0)
	var pulse := 0.55 + 0.25 * sin(_t * 1.6)
	if highlighted:
		pulse = 1.0
	draw_arc(c, 11.0, 0, TAU, 24, col * Color(1, 1, 1, pulse * a), 2.5)
	for i in 3:
		var ang := -PI * 0.5 + i * TAU / 3.0
		draw_line(c + Vector2(cos(ang), sin(ang)) * 5.0, c + Vector2(cos(ang), sin(ang)) * 16.0, col * Color(1, 1, 1, pulse * a), 2.0)
	for y in [256.0, 122.0, 64.0, 330.0, 420.0]:
		draw_line(r.position + Vector2(7, H - y), r.position + Vector2(W - 7, H - y), col * Color(1, 1, 1, 0.35 * a), 1.5)
	# where the sheet meets the ceiling, a band of the wing's colour, so it reads as one wall
	draw_rect(Rect2(r.position + Vector2(-4, 0), Vector2(W + 8, 10)), col.darkened(0.5) * Color(1, 1, 1, a))
	if k > 0.0:
		# cracks of light spreading from the mark
		for i in 6:
			var ang := i * 1.05 + 0.3
			var len := 40.0 + 120.0 * k
			draw_line(c, c + Vector2(cos(ang) * 0.25, sin(ang)) * len, col.lightened(0.4) * Color(1, 1, 1, a), 2.0)
		draw_circle(c, 18.0 + 40.0 * k, col * Color(1, 1, 1, 0.25 * a))
