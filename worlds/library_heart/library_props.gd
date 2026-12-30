extends Node2D
## Small things that make the round hall lived in: loose pages fallen on the ground floor, stirring when
## the Wanderer walks by, and lanterns hung on chains under the galleries, swaying a little.

const PAGES := [3360.0, 3610.0, 3890.0, 4470.0, 4720.0, 5020.0]
const LANTERNS := [Vector2(3420, 100), Vector2(4980, 100)]
## book carts: the Index Keeper's books waiting to go back on the shelves, and the Memory Scribe's in the archive
const CARTS := [Vector2(3790, 620), Vector2(3262, 1180)]
const FLOOR := 620.0
const PAPER := Color(0.88, 0.84, 0.74)
const IRON := Color(0.09, 0.075, 0.065)
const WARM := Color(1.0, 0.75, 0.42)
var _t := 0.0
var _stir: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

var _still := Node2D.new()      # what never moves, laid once
var _live := Node2D.new()       # and what does, over it

func _ready() -> void:
	for layer: Array in [[_still, _draw_still], [_live, _draw_live]]:
		layer[0].texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		layer[0].draw.connect(layer[1])
		add_child(layer[0])

func _process(delta: float) -> void:
	_t += delta
	var w := get_tree().get_first_node_in_group("wanderer") as Node2D
	if w:
		for i in PAGES.size():
			var near := absf(w.global_position.x - PAGES[i]) < 40.0 and absf(w.global_position.y - FLOOR) < 10.0
			_stir[i] = move_toward(_stir[i], 1.0 if near else 0.0, delta * (4.0 if near else 1.2))
	queue_redraw()
	_live.queue_redraw()

## The place he enters by, where the six ways of the library meet: a round inlay let into the floor, six
## bands of the wings' colours running out of it, a worn runner from it to the stone index, two standing
## candle stands either side, and the dome's light falling on it.
const ENTRY := Vector2(3500, 620)
const INDEX_X := 4200.0

func _draw() -> void:
	SoftGlow.paint(self, ENTRY + Vector2(0, -70), 230.0, Color(WARM, 0.07 + 0.015 * sin(_t * 0.8)))

func _draw_still() -> void:
	var c := ENTRY + Vector2(0, 10)
	# the runner, faded where feet have worn it, from the inlay to the index
	var run := Rect2(Vector2(ENTRY.x + 40, FLOOR + 2), Vector2(INDEX_X - ENTRY.x - 260, 12))
	Painted.slab(_still, run, Color(0.3, 0.1, 0.09, 0.75))
	Painted.slab(_still, Rect2(run.position, Vector2(run.size.x, 2)), Color(0.8, 0.6, 0.35, 0.55))
	Painted.slab(_still, Rect2(run.position + Vector2(0, run.size.y - 2), Vector2(run.size.x, 2)), Color(0.8, 0.6, 0.35, 0.4))
	for k in int(run.size.x / 26.0):
		Ink.diamond(_still, run.position + Vector2(13 + k * 26, 6), 2.5, Color(0.8, 0.6, 0.35, 0.35))
	# the inlay: an oval of stone seen at a slant, six bands of colour from its heart, a ring of gold
	_still.draw_set_transform(c, 0.0, Vector2(1.0, 0.16))
	_still.draw_circle(Vector2.ZERO, 120.0, Color(0.1, 0.085, 0.075))
	for k in 6:
		var wing := BookManager.wing(k + 1)
		var col: Color = wing.colour if wing else Color(0.8, 0.6, 0.35)
		var a := k * TAU / 6.0 + PI / 6.0
		var d := Vector2.from_angle(a)
		var o := d.orthogonal() * 9.0
		Painted.cut(_still, PackedVector2Array([o * 0.4, d * 112.0 + o, d * 112.0 - o, -o * 0.4]), Color(col, 0.6))
	_still.draw_arc(Vector2.ZERO, 112.0, 0, TAU, 64, Color(0.97, 0.74, 0.44, 0.7), 5.0, true)
	_still.draw_arc(Vector2.ZERO, 98.0, 0, TAU, 64, Color(0.97, 0.74, 0.44, 0.25), 3.0, true)
	_still.draw_set_transform(Vector2.ZERO)
	# candle stands either side of the way in
	for sx in [-160.0, 160.0]:
		var b := ENTRY + Vector2(sx, 0)
		Painted.slab(_still, Rect2(b + Vector2(-12, -4), Vector2(24, 4)), IRON)
		_still.draw_line(b + Vector2(0, -4), b + Vector2(0, -92), IRON.lightened(0.08), 3.0)
		_still.draw_line(b + Vector2(-16, -92), b + Vector2(16, -92), IRON.lightened(0.08), 2.5)
		for k in 3:
			var cp := b + Vector2(-14 + k * 14, -92)
			Painted.slab(_still, Rect2(cp + Vector2(-2.5, -12 - (k % 2) * 4), Vector2(5, 12 + (k % 2) * 4)), PAPER)
	for c_ in CARTS:
		_cart(c_)

func _draw_live() -> void:
	# the heart of the inlay, and the flames of the stands
	_live.draw_set_transform(ENTRY + Vector2(0, 10), 0.0, Vector2(1.0, 0.16))
	_live.draw_circle(Vector2.ZERO, 26.0, Color(0.97, 0.74, 0.44, 0.55 + 0.1 * sin(_t * 1.5)))
	_live.draw_circle(Vector2.ZERO, 18.0, Color(0.1, 0.085, 0.075))
	_live.draw_set_transform(Vector2.ZERO)
	for sx in [-160.0, 160.0]:
		var b := ENTRY + Vector2(sx, 0)
		for k in 3:
			var cp := b + Vector2(-14 + k * 14, -92)
			var f := sin(_t * 9.0 + k + sx) * 1.2
			var tip := cp + Vector2(f, -22 - (k % 2) * 4)
			Painted.cut(_live, PackedVector2Array([cp + Vector2(-2.5, -12 - (k % 2) * 4), cp + Vector2(2.5, -12 - (k % 2) * 4), tip]), Color(1.0, 0.8, 0.45))
		SoftGlow.paint(_live, b + Vector2(0, -108), 90.0, Color(WARM, 0.25 + 0.04 * sin(_t * 7.0 + sx)))
	for i in PAGES.size():
		var x: float = PAGES[i]
		var lift := _stir[i] * (4.0 + 3.0 * sin(_t * 9.0 + i))
		var tilt := 0.12 * sin(i * 2.3) + _stir[i] * 0.25 * sin(_t * 7.0 + i)
		var c := Vector2(x, FLOOR - 1.5 - lift)
		var r := Vector2(13, 3.5)
		var pts := PackedVector2Array([c + Vector2(-r.x, r.y).rotated(tilt), c + Vector2(r.x, r.y * 0.4).rotated(tilt), c + Vector2(r.x * 0.9, -r.y).rotated(tilt), c + Vector2(-r.x, -r.y * 0.6).rotated(tilt)])
		Painted.cut(_live, pts, PAPER.darkened(0.25 + 0.05 * (i % 3)))
		Textures.paint(_live, Rect2(c - r, r * 2.0), Textures.paper(), 0.5)
		for k in 2:
			_live.draw_line(c + Vector2(-8, -1 + k * 2).rotated(tilt), c + Vector2(7, -1 + k * 2).rotated(tilt), Color(0.2, 0.17, 0.14, 0.45), 1.0)
	for l in LANTERNS:
		var sway := sin(_t * 0.9 + l.x) * 0.06
		var end: Vector2 = l + Vector2(0, 160).rotated(-sway)
		var prev: Vector2 = l
		for k in 9:   # chain links
			var p: Vector2 = l.lerp(end, (k + 1) / 9.0)
			_live.draw_line(prev, p, IRON.lightened(0.1), 2.0)
			_live.draw_circle(p, 1.6, IRON.lightened(0.18))
			prev = p
		var flick := sin(_t * 6.0 + l.x) * 0.03 + sin(_t * 11.0) * 0.02
		SoftGlow.paint(_live, end + Vector2(0, 18), 150.0, Color(WARM, 0.2 + flick))
		Painted.cut(_live, PackedVector2Array([end + Vector2(-10, 4), end + Vector2(10, 4), end + Vector2(7, 32), end + Vector2(-7, 32)]), Color(WARM, 0.85))
		Painted.slab(_live, Rect2(end + Vector2(-12, 0), Vector2(24, 5)), IRON)
		Painted.slab(_live, Rect2(end + Vector2(-9, 32), Vector2(18, 4)), IRON)
		for x in [-6.0, 0.0, 6.0]:
			_live.draw_line(end + Vector2(x, 5), end + Vector2(x * 0.8, 32), IRON, 1.5)

func _cart(at: Vector2) -> void:
	var wood := Color(0.17, 0.12, 0.085)
	for side in [-1.0, 1.0]:
		var wheel := at + Vector2(side * 26.0, -9)
		_still.draw_circle(wheel, 9.0, IRON)
		_still.draw_arc(wheel, 9.0, 0, TAU, 14, Color(0.25, 0.2, 0.15), 1.5, true)
		_still.draw_circle(wheel, 2.0, Color(0.45, 0.35, 0.2))
	Painted.slab(_still, Rect2(at + Vector2(-38, -40), Vector2(76, 24)), wood)
	Textures.paint(_still, Rect2(at + Vector2(-38, -40), Vector2(76, 24)), Textures.wood(), 0.5)
	Painted.slab(_still, Rect2(at + Vector2(-38, -42), Vector2(76, 3)), Color(0.66, 0.5, 0.31))
	_still.draw_line(at + Vector2(38, -30), at + Vector2(58, -58), wood.lightened(0.1), 3.0)
	var cols := [Color(0.45, 0.18, 0.14), Color(0.2, 0.3, 0.38), Color(0.4, 0.33, 0.2), Color(0.26, 0.36, 0.26), Color(0.42, 0.24, 0.3)]
	var x := -34.0
	for k in 8:
		var w := 6.0 + (k * 5) % 5
		var h := 18.0 + (k * 7) % 12
		var lean := 0.0 if k < 7 else -0.35
		_still.draw_set_transform(at + Vector2(x, -42), lean, Vector2.ONE)
		Painted.slab(_still, Rect2(0, -h, w, h), cols[k % cols.size()])
		_still.draw_line(Vector2(1, -h + 4), Vector2(w - 1, -h + 4), Color(0.95, 0.72, 0.42, 0.5), 1.0)
		_still.draw_set_transform(Vector2.ZERO)
		x += w + 1.0
