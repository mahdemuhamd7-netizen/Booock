extends SceneTree
## The live Wanderer never jumps: through every change of movement no joint and no point of his cloak leaps between
## two shown frames, and the cloak drags behind, lifts and comes to rest.
## godot --headless --path . --fixed-fps 60 -s tests/test_rig.gd

const LEAP := {"head": 6.0, "foot0": 6.5, "foot1": 6.5, "cloak": 7.5}
var w: Wanderer
var rig: WandererRig
var fails := 0
var passes := 0
var worst := {}
var _last := {}

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
		print("PASS ", what)
	else:
		fails += 1
		printerr("FAIL ", what)

func points() -> Dictionary:
	var out := {"head": rig._mu * rig._body(Vector2(0, -44)), "foot0": rig._m * rig.pose.foot0, "foot1": rig._m * rig.pose.foot1}
	for k in rig._p.size():
		out["cloak%d" % k] = rig._p[k][-1] - rig._at
	return out

func frames(n: int) -> void:
	for i in n:
		await process_frame
		var now := points()
		for key in now:
			var kind: String = "cloak" if key.begins_with("cloak") else key
			if _last.has(key):
				worst[kind] = maxf(worst.get(kind, 0.0), (now[key] - _last[key]).length())
			if not now[key].is_finite():
				worst[kind] = INF
		_last = now

func part(what: String) -> void:
	for kind in LEAP:
		check(worst[kind] <= LEAP[kind], "%s: %s moves %.1f px a frame at most" % [what, kind, worst[kind]])
	worst.clear()

## how far behind him the hem hangs
func behind() -> float:
	var x := 0.0
	for line in rig._p:
		x += (line[-1].x - rig._at.x) / rig._p.size()
	return -x * w.facing

func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)

func _run() -> void:
	var room: Node = load("res://scenes/tests/wanderer_test.tscn").instantiate()
	root.add_child(room)
	w = room.get_node("Wanderer")
	rig = w.get_node("Rig")
	for i in 60:
		await process_frame
	check(not w.get_node("Sprite").visible and rig.visible, "the live puppet is shown, not the old frames")
	await frames(60)
	var rest := behind()
	part("standing")
	Input.action_press("move_right")
	await frames(70)
	var run := behind()
	Input.action_release("move_right")
	var on := run
	for i in 100:
		await frames(1)
		on = minf(on, behind())
	part("run and stop")
	check(run > rest + 5.0, "running, the cloak drags behind (%.1f, %.1f at rest)" % [run, rest])
	check(on < rest - 0.5, "as he stops, it swings on past him (%.1f)" % on)
	check(absf(behind() - rest) < 2.0, "then hangs still again (%.1f)" % behind())
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	Input.action_press("move_left")
	await frames(40)
	Input.action_release("move_left")
	await frames(40)
	part("turning at speed")
	Input.action_press("jump")
	var high := 0.0
	var hung: float = rig._p[3][-1].y - rig._at.y
	for i in 70:
		await frames(1)
		high = maxf(high, hung - (rig._p[3][-1].y - rig._at.y))
	Input.action_release("jump")
	await frames(40)
	part("jump, fall, land")
	check(high > 6.0, "falling, the cloak lifts (%.1f)" % high)
	for i in 3:
		await tap("attack")
		await frames(26)
	part("slashes")
	await tap("dash")
	await frames(50)
	part("dash")
	w.global_position.x += 700.0
	w.reset_physics_interpolation()
	await frames(4)
	worst.clear()
	await frames(4)
	part("carried far away")
	print("\n%d passed, %d failed" % [passes, fails])
	quit(1 if fails else 0)
