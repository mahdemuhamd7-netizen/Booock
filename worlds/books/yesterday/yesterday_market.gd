class_name YesterdayMarket
extends Node2D
## The market of yesterday. Its gate opens only while two plates are pressed at once, with a pit between
## them, and three ways of playing come together here:
## - ink: in this market a stroke of the brush sets in the air for a moment and can be stood on; while time
##   is held the strokes stay wet, so a way can be drawn over the pit.
## - the trace of his own steps: walking out from the soft dust, his footprints keep; touched, they send his
##   own trace from yesterday to walk that way again and stay where he stopped.
## - rewind: the crate that slid off the heavy plate and fell into the pit can be sent back along its way.
## A low shutter stands in the crate's way home, and sinks only while a third plate, before the pit, is held.
## So his trace has two errands in one walk: stand there while the crate goes by, then go back and hold the
## gate's plate. It stands wherever he stood, for as long as he stood; the last place he stood is where it
## stays. Two walks will not do it: each walk sent back begins yesterday anew, and the crate falls again.
## The gate wants yesterday's weight on both its plates: his trace on the light one, on the heavy one the crate that
## stood there. The plate of the shutter takes a person too. (Were he enough for the gate, he could hold it himself,
## stop time and run through while it hangs open, and his trace would have nothing to do.)

signal solved

const KEY := "market"
const PATCH := Rect2(90, -30, 160, 40)        # the soft dust where footprints keep (local)
const PLATE_A := Vector2(365, 0)              # the light plate, and its half width
const PLATE_C := Vector2(455, 0)              # the light plate that sinks the shutter
const SHUTTER_X := 950.0
const SHUTTER := Vector2(16, 70)
const PLATE_B := Vector2(1000, 0)             # the heavy plate
const PLATE_W := 36.0
const PIT_X := Vector2(520, 900)              # the pit, from its near edge to its far one
const PIT_DEPTH := 160.0
const GATE_X := 1140.0
const CRATE := Vector2(56, 50)
const CRATE_REST := Vector2(856, 160)         # where it lies today, at the foot of the pit
const BACK_AT := Vector2(30, 0)               # where the market takes him back to if he falls in
const INK_LIFE := 0.5                         # seconds a stroke holds while time runs
const INK_STROKES := 3                        # strokes the brush holds before it needs the ground
const INK_SIZE := Vector2(90, 12)
const STAND_STILL := 0.8                      # standing this long ends the walk his footprints keep
const ECHO_MAX := 25.0
const REWIND_TIME := 1.3
const TRACE := Yesterday.TRACE
const DUSK := Yesterday.DUSK
const WOOD := Color(0.36, 0.25, 0.17)
const STONE := Color(0.42, 0.38, 0.34)
const BRASS := Color(0.78, 0.6, 0.32)
const INK := Color(0.08, 0.07, 0.09)

@onready var world: Yesterday = get_parent()

# ink
var strokes: Array = []          # [body, rect (local), life]
var ink_left := INK_STROKES
var _was_hitting := false
# the walk his footprints keep, and his trace walking it again
var _take_len := 0               # how much of it: up to the last place he stood
var take: Array = []             # [pos, animation, frame, flip] per physics frame, local
var prints: PackedVector2Array = PackedVector2Array()
var _rec: Array = []
var _recording := false
var _rec_still := 0.0
var _rec_far := 0.0
var _was_in_patch := true
var echo_t := -1.0               # how far his trace has walked; -1 when it is not out
var echo_take: Array = []        # the walk his trace is walking (a newer walk can be kept meanwhile)
var _ghost := AnimatedSprite2D.new()
var _patch := Interactable.new()
# the crate
var crate_u := 0.0               # 0 lying in the pit, 1 on the heavy plate where it stood yesterday
var _rewinding := false
var _crate_body := StaticBody2D.new()
var _crate_touch := Interactable.new()
var _crate_path := PackedVector2Array()
# the gate
var lift := 0.0
var _gate: CollisionShape2D
var bars := 0.0                  # the shutter, 1 sunk
var _sliding := false            # the crate, turned back, sliding into the pit again
var _shutter: CollisionShape2D
var _press_a := 0.0              # how far the gate's plates give under him (they do not go down for a person)
var _press_b := 0.0
var _t := 0.0

func _ready() -> void:
	# the soft dust: touched, it sends back the walk that left the footprints
	_patch.prompt = "رجّع آثارك لأمس"
	_patch.reach = 80.0
	_patch.position = PATCH.get_center() + Vector2(0, -PATCH.position.y - PATCH.size.y * 0.5)
	_patch.enabled = false
	add_child(_patch)
	_patch.used.connect(func(_by): _send_echo())
	_ghost.modulate = Color(TRACE.r, TRACE.g, TRACE.b, 0.0)
	_ghost.z_index = 1
	_ghost.visible = false
	# a trace of him, not him: his outline filled with yesterday's pale light
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform vec4 tint : source_color = vec4(0.72, 0.8, 0.94, 1.0);\nvoid fragment() { float a = texture(TEXTURE, UV).a; float rim = 1.0 - smoothstep(0.2, 0.9, a); COLOR = vec4(mix(tint.rgb, vec3(1.0), rim * 0.4), a * COLOR.a); }"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_ghost.material = mat
	add_child(_ghost)
	# the crate and its path: yesterday it stood on the heavy plate, slid off toward the pit and fell in
	for i in 13:
		var u := i / 12.0
		_crate_path.append(Vector2(lerpf(PLATE_B.x, PIT_X.y + 6.0, u), 0.0))
	for i in 13:
		var u := (i + 1) / 13.0
		_crate_path.append(Vector2(lerpf(PIT_X.y + 6.0, CRATE_REST.x, u), PIT_DEPTH * u * u))
	var cs := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = CRATE
	cs.shape = box
	cs.position = Vector2(0, -CRATE.y * 0.5)
	_crate_body.add_child(cs)
	add_child(_crate_body)
	_crate_touch.prompt = "رجّع حركته"
	_crate_touch.reach = 74.0
	_crate_touch.reach_up = 200.0
	add_child(_crate_touch)
	_crate_touch.used.connect(func(_by): _rewind())
	# the gate
	var gate_body := StaticBody2D.new()
	add_child(gate_body)
	_gate = CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(40, 200)
	_gate.shape = s
	_gate.position = Vector2(GATE_X, -100)
	gate_body.add_child(_gate)
	_shutter = CollisionShape2D.new()
	var gs := RectangleShape2D.new()
	gs.size = SHUTTER
	_shutter.shape = gs
	_shutter.position = Vector2(SHUTTER_X, -SHUTTER.y * 0.5)
	gate_body.add_child(_shutter)
	# how to play, where each is first needed
	for n in [["echo", Vector2(46, 0)], ["ink", Vector2(285, 0)], ["rewind", Vector2(1080, 0)]]:
		var g := GuideNote.new()
		g.topic = n[0]
		g.position = n[1]
		add_child(g)
	if is_solved():
		lift = 1.0
		bars = 1.0
		_shutter.disabled = true
		crate_u = 1.0
		_gate.disabled = true
	_place_crate()

func is_solved() -> bool:
	return ProgressManager.has(WorldManager.current_id(), "puzzles", KEY)

func _say(lines: Array) -> void:
	world.say(lines)

## where the crate stands now along its path, `crate_u` 0 in the pit, 1 home on the plate
func crate_at() -> Vector2:
	var n := _crate_path.size() - 1
	var f := (1.0 - crate_u) * n
	var i := mini(int(f), n - 1)
	return _crate_path[i].lerp(_crate_path[i + 1], f - i)

func _place_crate() -> void:
	_crate_body.position = crate_at()
	# it passes through him while it goes back: yesterday it was not in his way
	(_crate_body.get_child(0) as CollisionShape2D).set_deferred("disabled", _rewinding or _sliding)
	_crate_touch.position = crate_at()
	_crate_touch.enabled = crate_u <= 0.0 and not _rewinding and not _sliding

func _rewind() -> void:
	_rewinding = true
	_crate_touch.enabled = false
	Sound.play(&"shuffle", global_position + crate_at(), 0.05, -2.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.ring(global_position + crate_at() + Vector2(0, -26), 70.0, TRACE)

## it slides off toward the pit and falls in, as it did yesterday
func _drop() -> void:
	_rewinding = false
	_sliding = crate_u > 0.0
	Sound.play(&"skid", global_position + crate_at(), 0.05, -8.0)
	_place_crate()

func plate_a_pressed() -> bool:
	return _trace_on(PLATE_A)

func plate_c_pressed() -> bool:
	return _held(PLATE_C)

## a light plate, held by him or by his trace
func _held(p: Vector2) -> bool:
	var w := world.wanderer
	var l := w.global_position - global_position
	if absf(l.x - p.x) < PLATE_W and absf(l.y) < 6.0 and w.is_on_floor():
		return true
	return _trace_on(p)

func _trace_on(p: Vector2) -> bool:
	return echo_t >= 0.0 and absf(echo_at().x - p.x) < PLATE_W and absf(echo_at().y) < 6.0

## only the crate is heavy enough for this one
func plate_b_pressed() -> bool:
	return crate_u >= 1.0

func echo_at() -> Vector2:
	if echo_take.is_empty():
		return Vector2.INF
	return echo_take[mini(int(echo_t * Engine.physics_ticks_per_second), echo_take.size() - 1)][0]

func _in_patch(l: Vector2) -> bool:
	return l.x > PATCH.position.x and l.x < PATCH.end.x and absf(l.y) < 30.0

func _physics_process(delta: float) -> void:
	_t += delta
	var w := world.wanderer
	var l := w.global_position - global_position
	var runs := AbilityManager.time_runs()
	var inside := l.x > -20.0 and l.x < GATE_X and l.y > -500.0 and l.y < 200.0
	_ink(w, l, delta, runs, inside)
	_keep_steps(w, l, delta)
	# his trace from yesterday walks the way he walked, at his pace, and waits where he stopped
	if echo_t >= 0.0:
		if runs:
			echo_t += delta
		var i := mini(int(echo_t * Engine.physics_ticks_per_second), echo_take.size() - 1)
		var s: Array = echo_take[i]
		_ghost.position = s[0]
		if _ghost.animation != s[1]:
			_ghost.animation = s[1]
		_ghost.frame = s[2]
		_ghost.flip_h = s[3]
		_ghost.modulate.a = move_toward(_ghost.modulate.a, 0.62, delta * 2.0)
	# down into the pit: the market sends him back to its gate, as it stood yesterday
	if not is_solved() and l.x > PIT_X.x and l.x < PIT_X.y and l.y > 50.0:
		w.global_position = global_position + BACK_AT
		w.velocity = Vector2.ZERO
		_clear_ink()
		Sound.play(&"reveal", global_position + BACK_AT, 0.05, -6.0)
	# the crate going back up the way it fell, and along the floor onto its plate
	if _rewinding and runs:
		crate_u = minf(crate_u + delta / REWIND_TIME, 1.0)
		if bars < 0.6 and crate_at().x > SHUTTER_X - 36.0 and crate_at().x < SHUTTER_X:
			_drop()        # the shutter stands in its way
		elif crate_u >= 1.0:
			_rewinding = false
			Sound.play(&"gate", global_position + PLATE_B, 0.05, -4.0)
			var fx := get_tree().get_first_node_in_group("fx") as Fx
			if fx:
				fx.motes(global_position + PLATE_B + Vector2(0, -20), 16, DUSK, 40.0)
		_place_crate()
	elif _sliding and runs:
		crate_u = maxf(crate_u - delta / REWIND_TIME * 1.5, 0.0)
		_sliding = crate_u > 0.0
		_place_crate()
	var on_b := absf(l.x - PLATE_B.x) < PLATE_W and absf(l.y) < 6.0 and w.is_on_floor()
	_press_b = move_toward(_press_b, 1.0 if plate_b_pressed() else (0.35 if on_b else 0.0), delta * 4.0)
	var on_a := absf(l.x - PLATE_A.x) < PLATE_W and absf(l.y) < 6.0 and w.is_on_floor()
	_press_a = move_toward(_press_a, 1.0 if plate_a_pressed() else (0.35 if on_a else 0.0), delta * 4.0)
	# the gate rises while both plates are down, and stays risen once he is through
	var open := is_solved() or (plate_a_pressed() and plate_b_pressed())
	if runs:
		lift = move_toward(lift, 1.0 if open else 0.0, delta * 1.4)
	_gate.disabled = lift > 0.6
	if runs:
		bars = move_toward(bars, 1.0 if is_solved() or plate_c_pressed() else 0.0, delta * 3.0)
	_shutter.disabled = bars > 0.6
	if not is_solved() and l.x > GATE_X + 30.0 and l.x < 1200.0:
		ProgressManager.mark(WorldManager.current_id(), "puzzles", KEY)
		Sound.play(&"reveal", global_position + Vector2(GATE_X, -80))
		solved.emit()
	if OnScreen.near(self, 900.0, Vector2(600, -150)):
		queue_redraw()

## A stroke of the brush in this market sets in the air for a moment, as a ledge: a sideways stroke in front
## at the chest, a downward one under the feet. The brush holds three strokes until he stands on the ground
## again. While time is held the strokes stay wet; when it runs they dry and fall away.
func _ink(w: Wanderer, l: Vector2, delta: float, runs: bool, inside: bool) -> void:
	var hitting := w.attack_hitting()
	if hitting and not _was_hitting and inside and w.attack_aim != Wanderer.Aim.UP and ink_left > 0 and not is_solved():
		var at := w.hit_shape.global_position - global_position
		var c := Vector2(at.x + w.facing * 18.0, at.y - 8.0) if w.attack_aim == Wanderer.Aim.SIDE else Vector2(at.x, l.y + 6.0)
		var r := Rect2(c - INK_SIZE * 0.5, INK_SIZE)
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = INK_SIZE
		cs.shape = sh
		cs.one_way_collision = true
		cs.position = r.get_center()
		body.add_child(cs)
		add_child(body)
		strokes.append([body, r, INK_LIFE])
		ink_left -= 1
		Sound.play(&"tap", global_position + c, 0.1, -10.0)
	_was_hitting = hitting
	if w.is_on_floor() and not _on_stroke(w):
		ink_left = INK_STROKES
	for j in range(strokes.size() - 1, -1, -1):
		if runs:
			strokes[j][2] -= delta
		if strokes[j][2] <= 0.0:
			strokes[j][0].queue_free()
			strokes.remove_at(j)

func _on_stroke(w: Wanderer) -> bool:
	for i in w.get_slide_collision_count():
		var c := w.get_slide_collision(i).get_collider()
		for s in strokes:
			if c == s[0]:
				return true
	return false

func _clear_ink() -> void:
	for s in strokes:
		s[0].queue_free()
	strokes.clear()
	ink_left = INK_STROKES

## Walking out from the soft dust, his footprints keep until he comes back to it: the walk, up to the last
## place he stood, is what a touch of the dust sends back. Coming back to the dust calls the trace home, and
## while it is out no new walk is kept, so waiting for it does not spoil the one that sent it.
func _keep_steps(w: Wanderer, l: Vector2, delta: float) -> void:
	var here := _in_patch(l)
	if here and not _was_in_patch:
		echo_t = -1.0
		_ghost.visible = false
	if _was_in_patch and not here and w.is_on_floor() and not _recording and echo_t < 0.0:
		_recording = true
		_rec = []
		_rec_still = 0.0
		_rec_far = 0.0
	_was_in_patch = here
	if not _recording:
		return
	var spr := w.get_node("Sprite") as AnimatedSprite2D
	_rec.append([l, spr.animation, spr.frame, spr.flip_h])
	_rec_far = maxf(_rec_far, absf(l.x - _rec[0][0].x))
	var still := w.is_on_floor() and absf(w.velocity.x) < 5.0
	_rec_still = _rec_still + delta if still else 0.0
	if l.y > 50.0 or here or _rec.size() > ECHO_MAX * Engine.physics_ticks_per_second:
		_recording = false
		return
	if _rec_still < STAND_STILL or _rec_far < 60.0:
		return
	var fresh := not is_same(take, _rec) or _rec_still - delta < STAND_STILL
	take = _rec
	_take_len = _rec.size()
	if fresh:          # he has just come to a stand: lay the prints up to here
		prints = PackedVector2Array()
		var last := Vector2.INF
		for s in take:
			var p: Vector2 = s[0]
			if absf(p.y) < 3.0 and (last == Vector2.INF or absf(p.x - last.x) > 26.0):
				prints.append(p)
				last = p
		_patch.enabled = true

func _send_echo() -> void:
	if take.is_empty():
		return
	# his trace is drawn with his own frames
	var frames := world.wanderer.get_node("Sprite") as AnimatedSprite2D
	_ghost.sprite_frames = frames.sprite_frames
	_ghost.scale = frames.scale
	_ghost.offset = frames.offset
	_ghost.visible = true
	echo_take = take.slice(0, _take_len)
	echo_t = 0.0
	if crate_u > 0.0:
		_drop()        # yesterday begins again
	_ghost.modulate.a = 0.0
	Sound.play(&"reveal", global_position + PATCH.get_center(), 0.05, -4.0)
	var fx := get_tree().get_first_node_in_group("fx") as Fx
	if fx:
		fx.motes(global_position + take[0][0] + Vector2(0, -40), 16, TRACE, 30.0)

func _draw() -> void:
	# stalls standing back from the street, under striped awnings
	for x in [170.0, 1060.0]:
		_stall(x)
	# the soft dust, where footprints keep
	var dust := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		dust.append(Vector2(lerpf(PATCH.position.x, PATCH.end.x, u), -2.0 - sin(u * PI) * 5.0))
	dust.append(Vector2(PATCH.end.x, 2))
	dust.append(Vector2(PATCH.position.x, 2))
	Painted.cut(self, dust, Color(0.78, 0.66, 0.5, 0.55))
	if _patch.enabled:
		SoftGlow.paint(self, PATCH.get_center() + Vector2(0, -6), 70.0, Color(TRACE, 0.12 + 0.06 * sin(_t * 2.2) + (0.15 if _patch.highlighted else 0.0)))
	# his footprints, kept in the dust of the street
	var lit := 0.55 if echo_t < 0.0 else 0.85
	for k in prints.size():
		var p := prints[k]
		var side := 3.0 if k % 2 == 0 else -3.0
		draw_set_transform(p + Vector2(0, side * 0.3 - 1.0), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 5.5, Color(TRACE, lit * 0.8))
		draw_set_transform(Vector2.ZERO)
	# the pit: a dark drop under a worn wooden rim
	Painted.slab(self, Rect2(PIT_X.x, 0, PIT_X.y - PIT_X.x, PIT_DEPTH), Color(0.06, 0.045, 0.04))
	for k in 6:
		Painted.slab(self, Rect2(PIT_X.x, k * 10.0, PIT_X.y - PIT_X.x, 10), Color(0, 0, 0, 0.12))
	for x in [PIT_X.x, PIT_X.y]:
		Painted.beam(self, Rect2(x - 4, -2, 8, PIT_DEPTH + 2), WOOD.darkened(0.35))
	# the two plates: the light one, and the heavy one with the trace of the crate that stood on it
	_plate(PLATE_A, _press_a, false)
	for s: float in [-9.0, 9.0]:          # two feet of dust over it: it waits for a trace
		draw_set_transform(PLATE_A + Vector2(s, -13.0 - s * 0.15 - 2.0 * sin(_t * 1.8)), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 6.5, Color(TRACE, 0.75))
	draw_set_transform(Vector2.ZERO)
	_plate(PLATE_C, 1.0 if plate_c_pressed() else 0.0, false)
	# the shutter in the crate's way, sunk while its plate is held, and the chain between the two
	var up := SHUTTER.y * (1.0 - bars)
	if up > 1.0:
		Painted.slab(self, Rect2(SHUTTER_X - SHUTTER.x * 0.5, -up, SHUTTER.x, up), Color(0.3, 0.27, 0.28))
		Painted.slab(self, Rect2(SHUTTER_X - SHUTTER.x * 0.5 - 3, -up, SHUTTER.x + 6, 5), BRASS.darkened(0.2))
		for y in range(14, int(up), 14):
			draw_line(Vector2(SHUTTER_X - 7, -up + y), Vector2(SHUTTER_X + 7, -up + y), Color(0.16, 0.14, 0.15), 2.0)
	draw_line(Vector2(SHUTTER_X, -250), Vector2(SHUTTER_X, -up), Color(BRASS.darkened(0.4), 0.5), 1.5)
	draw_line(PLATE_C, Vector2(PLATE_C.x, -250), Color(BRASS.darkened(0.4), 0.5), 1.5)
	draw_line(Vector2(PLATE_C.x, -250), Vector2(SHUTTER_X, -250), Color(BRASS.darkened(0.4), 0.5), 1.5)
	_plate(PLATE_B, _press_b, true)
	if crate_u < 1.0:
		var ghost := Rect2(PLATE_B + Vector2(-CRATE.x * 0.5, -CRATE.y), CRATE)
		Painted.slab(self, ghost, Color(TRACE, 0.16))
		draw_rect(ghost, Color(TRACE, 0.4), false, 1.5)
		# the scrape it left sliding off toward the pit
		for k in 8:
			var x := lerpf(PLATE_B.x - 30.0, PIT_X.y + 8.0, k / 7.0)
			draw_line(Vector2(x, -1), Vector2(x - 9, -1), Color(TRACE, 0.3), 1.5)
	# the crate, with its path back drawn in dust while it goes
	_crate(crate_at())
	if _rewinding:
		for k in 10:
			var u := fposmod(_t * 1.5 + k * 0.1, 1.0)
			draw_circle(_crate_path[int(u * (_crate_path.size() - 1))] + Vector2(0, -26), 2.0, Color(TRACE, 0.5))
	if _crate_touch.highlighted:
		SoftGlow.paint(self, crate_at() + Vector2(0, -26), 60.0, Color(TRACE, 0.25))
	# the ink, set in the air: a dark brush stroke with a gold edge, drying as it goes
	for s in strokes:
		var r: Rect2 = s[1]
		var a := clampf(s[2] / INK_LIFE, 0.0, 1.0)
		var wet := 1.0 if not AbilityManager.time_runs() else a
		var pts := PackedVector2Array()
		for i in 9:
			var u := i / 8.0
			pts.append(Vector2(lerpf(r.position.x, r.end.x, u), r.position.y - sin(u * PI) * 4.0 + (1.0 - u) * 1.5))
		for i in 9:
			var u := 1.0 - i / 8.0
			pts.append(Vector2(lerpf(r.position.x, r.end.x, u), r.end.y + 2.0 - sin(u * PI) * 3.0 * u))
		Painted.cut(self, pts, Color(INK, 0.35 + 0.6 * wet))
		draw_polyline(pts.slice(0, 9), Color(Ink.GOLD, 0.3 + 0.6 * wet), 2.2, true)
		SoftGlow.paint(self, r.get_center(), 50.0, Color(Ink.GOLD, 0.12 * wet))
		# split bristles at the tail of the stroke
		for k in 3:
			var y := r.position.y + 3.0 + k * 3.0
			draw_line(Vector2(r.position.x - 10.0 - k * 3.0, y), Vector2(r.position.x + 6.0, y), Color(INK, 0.3 + 0.4 * wet), 1.4)
	# the gate, which rises while both plates are down
	var h := 200.0 * (1.0 - lift)
	if h > 1.0:
		Painted.slab(self, Rect2(GATE_X - 20, -200, 40, h), Color(0.26, 0.2, 0.15))
		for k in 4:
			draw_line(Vector2(GATE_X - 14 + k * 9, -200), Vector2(GATE_X - 14 + k * 9, -200 + h), Color(0.18, 0.13, 0.1), 2.0)
	# the chains from each plate up to the gate's beam, so the two read as one lock
	for p in [PLATE_A, PLATE_B]:
		draw_line(p + Vector2(0, -2), Vector2(p.x, -214), Color(BRASS.darkened(0.4), 0.5), 1.5)
	draw_line(Vector2(PLATE_A.x, -214), Vector2(GATE_X, -214), Color(BRASS.darkened(0.4), 0.5), 1.5)

func _plate(at: Vector2, down: float, heavy: bool) -> void:
	var y := -5.0 + down * 4.0
	Painted.slab(self, Rect2(at.x - PLATE_W - 4, -2, PLATE_W * 2 + 8, 4), STONE.darkened(0.4))
	Painted.slab(self, Rect2(at.x - PLATE_W, y, PLATE_W * 2, 4.0 - down * 2.0 + 3.0), STONE.lightened(0.1 if heavy else 0.2))
	draw_line(Vector2(at.x - PLATE_W, y), Vector2(at.x + PLATE_W, y), BRASS, 2.5)
	SoftGlow.paint(self, at + Vector2(0, -6), 46.0, Color(DUSK, 0.1 + 0.3 * float(down >= 1.0)))
	if heavy:
		# a weight-mark cut in the stone: this plate wants more than a person
		for k in 3:
			draw_line(Vector2(at.x - 8 + k * 8, y + 1), Vector2(at.x - 8 + k * 8, y + 4), STONE.darkened(0.5), 1.5)

func _crate(at: Vector2) -> void:
	var r := Rect2(at + Vector2(-CRATE.x * 0.5, -CRATE.y), CRATE)
	Painted.beam(self, r, WOOD)
	for k in 3:
		draw_line(Vector2(r.position.x, r.position.y + 14 + k * 14), Vector2(r.end.x, r.position.y + 14 + k * 14), WOOD.darkened(0.3), 1.5)
	draw_line(r.position, r.end, WOOD.darkened(0.25), 3.0)
	draw_rect(r, WOOD.darkened(0.45), false, 2.0)
	for c in [r.position + Vector2(4, 4), Vector2(r.end.x - 4, r.position.y + 4), r.end - Vector2(4, 4), Vector2(r.position.x + 4, r.end.y - 4)]:
		draw_circle(c, 2.0, Color(0.6, 0.55, 0.5))

func _stall(x: float) -> void:
	Painted.slab(self, Rect2(x - 70, -70, 52, 70), Color(0.2, 0.14, 0.1))
	Painted.slab(self, Rect2(x - 74, -74, 60, 6), Color(0.3, 0.21, 0.15))
	for f in 3:
		draw_circle(Vector2(x - 58 + f * 9, -80), 4.5, [Color(0.75, 0.45, 0.2), Color(0.55, 0.6, 0.3), Color(0.7, 0.3, 0.25)][f])
	for px in [x - 72.0, x + 68.0]:
		Painted.slab(self, Rect2(px, -230, 4, 160), Color(0.18, 0.13, 0.1))
	for k in 7:
		var sx := x - 80.0 + k * 23.0
		var col := Color(0.62, 0.3, 0.24) if k % 2 == 0 else Color(0.85, 0.75, 0.6)
		var fl := sin(_t * 2.4 + k * 0.8 + x) * 2.0
		Painted.cut(self, PackedVector2Array([Vector2(sx, -236), Vector2(sx + 23, -236), Vector2(sx + 23, -206 + fl), Vector2(sx + 11.5, -198 + fl * 1.4), Vector2(sx, -206 + fl)]), col.darkened(0.25))
