class_name TraceThing
extends Interactable
## Something in the town that stood otherwise yesterday. Today it lies here; a faint trace in the dust
## shows how and where it stood. A touch sends it back to yesterday (the world keeps only one so at a
## time). Once the place it belongs to is settled it stays as it was yesterday for good.

const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const WOOD := Color(0.36, 0.25, 0.17)
const IRON := Color(0.22, 0.21, 0.24)

@export_enum("door", "ladder", "cart", "plank", "wallgate", "candle", "key", "quill") var kind := "door"
@export var yday_at := Vector2.ZERO               ## where it stood yesterday, from here
@export var today_solid: Array[Rect2] = []        ## what blocks today (local)
@export var yday_solid: Array[Rect2] = []         ## what stands yesterday (local)
@export var ramp_from := Vector2.ZERO             ## a plank leaned yesterday from here...
@export var ramp_to := Vector2.ZERO               ## ...to here (both local); none if equal
@export var own_time := false                     ## keeps its own time: not one-at-a-time, and a second touch brings it home

var back := false        ## stands as it did yesterday
var fixed := false       ## its place is settled: it stays so
var glow := 0.0          ## how fresh the change is
var _today: Array[CollisionShape2D] = []
var _yday: Array[CollisionShape2D] = []
var _t := 0.0

func _ready() -> void:
	prompt = "رجّعه لأمس"
	reach = 56.0
	var body := StaticBody2D.new()
	add_child(body)
	for r in today_solid:
		_today.append(_box(body, r))
	for r in yday_solid:
		_yday.append(_box(body, r))
	if ramp_from != ramp_to:
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(ramp_from.distance_to(ramp_to), 12)
		c.shape = s
		c.position = (ramp_from + ramp_to) * 0.5 - (ramp_to - ramp_from).orthogonal().normalized() * 6.0
		c.rotation = (ramp_to - ramp_from).angle()
		body.add_child(c)
		_yday.append(c)
	_apply()

func _box(body: StaticBody2D, r: Rect2) -> CollisionShape2D:
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.get_center()
	body.add_child(c)
	return c

func use(by: Node) -> void:
	var world := get_tree().get_first_node_in_group("yesterday") as Yesterday
	if own_time:
		go_back(not back)
	elif world:
		world.restore(self)
	used.emit(by)

## Sends it back to yesterday, or home to today.
func go_back(on: bool) -> void:
	if back == on:
		return
	back = on
	glow = 1.0
	enabled = (not back or own_time) and not fixed
	prompt = "رجّعه لليوم" if back and own_time else "رجّعه لأمس"
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		var p := global_position + (yday_at if back else Vector2.ZERO) + Vector2(0, -40)
		fx.motes(p, 18, DUSK if back else TRACE, 40.0)
		fx.ring(p, 70.0, DUSK if back else TRACE)
	Sound.play(&"reveal" if back else &"shuffle", global_position, 0.06, -2.0 if back else -6.0)
	_apply()

## Its place is settled: it stays as it was yesterday.
func fix() -> void:
	fixed = true
	enabled = false
	if not back:
		back = true
		glow = 1.0
		_apply()

func _apply() -> void:
	for c in _today:
		c.set_deferred("disabled", back)
	for c in _yday:
		c.set_deferred("disabled", true)   # turned on in _physics_process once nobody stands inside
	queue_redraw()

func _physics_process(delta: float) -> void:
	_t += delta
	glow = move_toward(glow, 0.0, delta * 0.8)
	if back:
		var w := get_tree().get_first_node_in_group("wanderer") as Node2D
		for c in _yday:
			if c.disabled:
				var body := w.global_position + Vector2(0, -40) if w else Vector2.INF
				var clear := true
				if c.rotation != 0.0:
					var a := global_position + ramp_from
					var b := global_position + ramp_to
					# not across his body: the plank's height where he stands must miss him, head to feet
					if w:
						var feet := w.global_position
						var in_span := feet.x > minf(a.x, b.x) - 14.0 and feet.x < maxf(a.x, b.x) + 14.0
						var u := clampf((feet.x - a.x) / (b.x - a.x), 0.0, 1.0)
						var y := lerpf(a.y, b.y, u)
						clear = not (in_span and y > feet.y - 90.0 and y < feet.y + 2.0)
				else:
					var r := Rect2(c.global_position - (c.shape as RectangleShape2D).size * 0.5, (c.shape as RectangleShape2D).size)
					clear = w == null or not r.grow(10.0).has_point(w.global_position + Vector2(0, -30))
				if clear:
					c.disabled = false
	if OnScreen.near(self, 700.0, yday_at):
		queue_redraw()

func _draw() -> void:
	if back:
		if glow > 0.0:
			SoftGlow.paint(self, yday_at + Vector2(0, -50), 120.0, Color(DUSK, 0.35 * glow))
		_shape(yday_at, true, 1.0)
	else:
		# the dust remembers it, standing where it stood
		_shape(yday_at, true, 0.0)
		if glow > 0.0:
			SoftGlow.paint(self, Vector2(0, -30), 90.0, Color(TRACE, 0.3 * glow))
		_shape(Vector2.ZERO, false, 1.0)
		if highlighted:
			SoftGlow.paint(self, Vector2(0, -30), 60.0, Color(DUSK, 0.18))
	Textures.foot_shadow(self, (yday_at if back else Vector2.ZERO), 50.0)

## draws the thing as it stood yesterday (whole) or as it lies today; real 0 is only its trace in the dust
func _shape(at: Vector2, whole: bool, real: float) -> void:
	var trace := real <= 0.0
	var tc := Color(TRACE, 0.22 + 0.06 * sin(_t * 2.0))
	var wood := tc if trace else WOOD
	var iron := tc if trace else IRON
	var lw := 1.5 if trace else 3.0
	match kind:
		"door":
			if whole:
				# the door stands open on its hinge, swung toward us; the doorway is clear
				var pts := PackedVector2Array([at + Vector2(-20, 0), at + Vector2(-46, 12), at + Vector2(-46, -186), at + Vector2(-20, -200)])
				_poly(pts, wood, trace)
				if not trace:
					for k in 3:
						draw_line(at + Vector2(-26 - k * 7, 3 + k * 2), at + Vector2(-26 - k * 7, -192 + k * 2), WOOD.darkened(0.3), 1.5)
					draw_circle(at + Vector2(-40, -96), 4.0, Color(0.7, 0.56, 0.32))
			else:
				# its boards, broken, jammed across the frame
				for k in 6:
					var y := -20.0 - k * 32.0
					var tilt := 10.0 if k % 2 == 0 else -12.0
					var b := PackedVector2Array([at + Vector2(-22, y + tilt), at + Vector2(22, y - tilt), at + Vector2(22, y - tilt - 20), at + Vector2(-22, y + tilt - 20)])
					_poly(b, wood.darkened(0.08 * (k % 2)), trace)
				for k in 5:
					draw_line(at + Vector2(-14 + k * 7, -200 + k * 9), at + Vector2(-10 + k * 6, -178 + k * 9), WOOD.darkened(0.4), 1.0)
		"ladder":
			if whole:
				# laid flat over the pit as it lay yesterday: a way across
				var L := 280.0
				draw_line(at + Vector2(0, -4), at + Vector2(L, -4), wood, lw * 1.6)
				draw_line(at + Vector2(0, 8), at + Vector2(L, 8), wood, lw * 1.6)
				var x := 10.0
				while x < L:
					draw_line(at + Vector2(x, -4), at + Vector2(x, 8), wood, lw)
					x += 24.0
			else:
				for k in 4:
					var a := -0.4 + k * 0.28
					var c := at + Vector2(-10 + k * 8, -8 - k * 4)
					draw_line(c - Vector2.from_angle(a) * 40.0, c + Vector2.from_angle(a) * 40.0, wood, lw * 1.4)
				for k in 5:
					draw_line(at + Vector2(-30 + k * 14, -2), at + Vector2(-24 + k * 14, -18), wood.darkened(0.2), lw)
		"plank":
			if whole:
				var a := ramp_from
				draw_line(ramp_from + Vector2(0, 0), ramp_to, wood, 10.0 if not trace else 3.0)
				if not trace:
					draw_line(ramp_from + Vector2(0, -4), ramp_to + Vector2(0, -4), WOOD.lightened(0.15), 2.0)
					var n := int(ramp_from.distance_to(ramp_to) / 40.0)
					for k in n:
						var p := a.lerp(ramp_to, (k + 0.5) / n)
						draw_line(p + Vector2(-3, -6), p + Vector2(3, 6), WOOD.darkened(0.35), 2.0)
			else:
				for k in 3:
					var y := -6.0 - k * 9.0
					_box_draw(Rect2(at + Vector2(-50 + k * 6, y - 8), Vector2(96 - k * 10, 8)), wood.darkened(0.1 * k), trace)
		"cart":
			if whole:
				var r := Rect2(at + Vector2(-45, -80), Vector2(90, 56))
				_box_draw(r, wood, trace)
				if not trace:
					for k in 3:
						draw_line(r.position + Vector2(0, 14 + k * 14), r.position + Vector2(90, 14 + k * 14), WOOD.darkened(0.3), 1.5)
				for s in [-26.0, 26.0]:
					draw_circle(at + Vector2(s, -14), 14.0, iron if not trace else tc, not trace, lw if trace else -1.0)
					draw_circle(at + Vector2(s, -14), 4.0, wood)
			else:
				draw_circle(at + Vector2(-30, -10), 14.0, iron, false, lw)
				draw_arc(at + Vector2(20, -6), 14.0, 0.4, 2.6, 8, iron, lw)
				_poly(PackedVector2Array([at + Vector2(-20, 0), at + Vector2(40, 0), at + Vector2(34, -22), at + Vector2(-10, -30)]), wood, trace)
		"wallgate":
			if whole:
				# a doorway stood here yesterday
				draw_rect(Rect2(at + Vector2(-24, -110), Vector2(48, 110)), Color(0.04, 0.035, 0.04) if not trace else Color(0, 0, 0, 0))
				draw_arc(at + Vector2(0, -86), 24.0, PI, TAU, 12, wood if not trace else tc, lw)
				draw_line(at + Vector2(-24, -86), at + Vector2(-24, 0), wood if not trace else tc, lw)
				draw_line(at + Vector2(24, -86), at + Vector2(24, 0), wood if not trace else tc, lw)
			else:
				draw_rect(Rect2(at + Vector2(-26, -112), Vector2(52, 112)), Color(0.2, 0.17, 0.15))
				for k in 4:
					draw_line(at + Vector2(-26, -28 * k - 8), at + Vector2(26, -28 * k - 8), Color(0.26, 0.22, 0.2), 1.5)
		"candle":
			if not trace:
				# a low stool it stands on
				draw_rect(Rect2(at + Vector2(-20, -10), Vector2(40, 6)), WOOD)
				draw_line(at + Vector2(-15, -4), at + Vector2(-18, 0), WOOD.darkened(0.3), 2.0)
				draw_line(at + Vector2(15, -4), at + Vector2(18, 0), WOOD.darkened(0.3), 2.0)
			at += Vector2(0, -10)
			var lit := whole and not trace
			_box_draw(Rect2(at + Vector2(-7, -46), Vector2(14, 30)), Color(0.9, 0.86, 0.76) if not trace else tc, trace)
			_box_draw(Rect2(at + Vector2(-16, -16), Vector2(32, 6)), iron, trace)
			if lit:
				var f := sin(_t * 9.0) * 1.5
				draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -48), at + Vector2(5, -48), at + Vector2(f, -66)]), Color(1.0, 0.75, 0.35))
				SoftGlow.paint(self, at + Vector2(0, -56), 70.0, Color(1.0, 0.7, 0.35, 0.4))
			elif not trace:
				draw_line(at + Vector2(0, -48), at + Vector2(3, -58 - sin(_t * 2.0) * 3.0), Color(0.6, 0.6, 0.6, 0.35), 1.0)
		"key":
			# yesterday on its hook, today fallen to the floor
			var c := at + (Vector2(0, -70) if whole else Vector2(0, -6))
			if not trace:
				# the board on the wall its hook is fixed to, with the hook empty today
				draw_rect(Rect2(at + Vector2(-16, -112), Vector2(32, 26)), WOOD.darkened(0.2))
				draw_rect(Rect2(at + Vector2(-16, -112), Vector2(32, 26)), WOOD.darkened(0.5), false, 1.5)
				draw_line(at + Vector2(0, -98), at + Vector2(0, -88), IRON.lightened(0.2), 2.0)
				draw_arc(at + Vector2(2, -88), 2.5, 0, PI, 6, IRON.lightened(0.2), 1.5)
			if whole:
				draw_line(at + Vector2(0, -96), at + Vector2(0, -84), iron, lw)
			draw_circle(c + Vector2(0, -8), 7.0, Color(0.78, 0.62, 0.32) if not trace else tc, false, lw)
			draw_line(c, c + Vector2(0, 16) if whole else c + Vector2(18, 4), Color(0.78, 0.62, 0.32) if not trace else tc, lw)
		"quill":
			# yesterday standing in its ink, today lying dry beside it
			_box_draw(Rect2(at + Vector2(-8, -14), Vector2(16, 14)), Color(0.12, 0.12, 0.16) if not trace else tc, trace)
			var tip := at + Vector2(0, -12)
			var top := at + (Vector2(10, -58) if whole else Vector2(40, -4))
			var base := at + Vector2(0, -12) if whole else at + Vector2(12, -2)
			draw_line(base if not whole else tip, top, Color(0.9, 0.88, 0.82) if not trace else tc, lw)
			draw_colored_polygon(PackedVector2Array([top, top + (Vector2(-10, 22) if whole else Vector2(-20, -6)), top + (Vector2(4, 24) if whole else Vector2(-22, 4))]), Color(0.9, 0.88, 0.82, 0.9) if not trace else tc)

func _poly(pts: PackedVector2Array, col: Color, outline: bool) -> void:
	if outline:
		var p := pts.duplicate()
		p.append(pts[0])
		draw_polyline(p, col, 1.5)
	else:
		draw_colored_polygon(pts, col)
		var p2 := pts.duplicate()
		p2.append(pts[0])
		draw_polyline(p2, col.darkened(0.35), 1.5)

func _box_draw(r: Rect2, col: Color, outline: bool) -> void:
	if outline:
		draw_rect(r, col, false, 1.5)
	else:
		draw_rect(r, col)
