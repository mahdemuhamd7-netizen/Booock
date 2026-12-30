extends SideRoom
## Book 5's secret room: this light shows the stones and takes them away. Each of two lamps shows only half of
## them, and lighting one puts the other out. They can be walked only when both are out: he has to put the two
## halves together in his head, then cross in the dark.

const CELL := 70.0
const FROM := 330.0
const COLS := 13
const LEDGE := Rect2(1240, -210, 240, 210)
## column, how many steps up, and which lamp shows it
const STONES := [[1, 0, 0], [3, 1, 1], [2, 2, 1], [4, 3, 0], [6, 2, 1], [8, 1, 0], [10, 0, 0], [11, 1, 1], [9, 2, 1], [11, 3, 0]]
const LAMPS := [205.0, 285.0]
const TINT := [Color(1.0, 0.68, 0.34), Color(0.5, 0.86, 0.86)]
var lit := 0                       ## which lamp burns; -1 none
var _shapes: Array[CollisionShape2D] = []
var _glow := [0.0, 0.0]
var _felt := {}                    # a stone gives a little light under his feet

func _build() -> void:
	guide("dark", 125.0)
	for k in 2:
		spot(Vector2(LAMPS[k], 0), "الفانوس", func(): toggle(k), 34.0)
	var b := StaticBody2D.new()
	add_child(b)
	for s: Array in STONES:
		_shapes.append(box(b, stone(s), true))
	box(b, LEDGE)
	if is_solved():
		lit = -1
	_settle()

func stone(s: Array) -> Rect2:
	return Rect2(FROM + s[0] * CELL, -CELL * s[1], CELL, 14)

func toggle(k: int) -> void:
	lit = -1 if lit == k else k
	Sound.play(&"lantern" if lit == k else &"tap", global_position + Vector2(LAMPS[k], -60), 0.05)
	_settle()

func _settle() -> void:
	for s in _shapes:
		s.set_deferred("disabled", lit >= 0 and not is_solved())

func _tick(delta: float) -> void:
	for k in 2:
		_glow[k] = move_toward(_glow[k], 1.0 if lit == k or is_solved() else 0.0, delta * 5.0)
	var p := at()
	for i in STONES.size():
		var r := stone(STONES[i])
		var on: bool = _inside and world.wanderer.is_on_floor() and absf(p.y - r.position.y) < 6.0 and p.x > r.position.x - 10.0 and p.x < r.end.x + 10.0
		_felt[i] = move_toward(_felt.get(i, 0.0), 1.0 if on else 0.0, delta * 3.0)
	if not _inside:
		return
	if p.y > 60.0:
		world.call("back", global_position + Vector2(290, 0))
	elif not is_solved() and p.x > LEDGE.position.x + 30.0 and p.y < LEDGE.position.y + 6.0:
		solve()
		_settle()

func _paint() -> void:
	draw_rect(Rect2(0, -640, length, 640), Color(0.0, 0.01, 0.015, 0.62 * (1.0 - maxf(_glow[0], _glow[1]))))
	var pit := Rect2(FROM, 0, COLS * CELL, 640)
	draw_rect(pit, Color(0.008, 0.02, 0.03))
	for c in COLS + 1:                       # pegs on the wall, seen in the dark too: something to count by
		for y in 5:
			draw_circle(Vector2(FROM + c * CELL, -CELL * y), 2.2 if y else 3.0, Color(LastLight.FOAM, 0.3))
	for k in 2:
		var x: float = LAMPS[k]
		draw_line(Vector2(x, -640), Vector2(x, -136), Color(0.2, 0.15, 0.1), 3.0)
		Painted.stand(self, Painted.of(LastLight.ART, "lantern"), Vector2(x, -46), 92.0)
		if lit == k:
			SoftGlow.paint(self, Vector2(x, -92), 190.0, Color(TINT[k], 0.55))
			draw_circle(Vector2(x, -92), 8.0, TINT[k].lightened(0.4), true, -1.0, true)
	for i in STONES.size():
		var s: Array = STONES[i]
		var r := stone(s)
		var a: float = _glow[s[2]]
		if is_solved():
			Painted.tile(self, Painted.of(LastLight.ART, "slab"), r, Color(1.3, 1.15, 1.0))
			Painted.edge(self, r.position, r.size.x)
			continue
		if a > 0.0:                          # a picture of a stone, not one to stand on
			var ghost := Color(TINT[s[2]], 0.95 * a)
			draw_rect(r, Color(ghost, 0.28 * a))
			draw_dashed_line(r.position, Vector2(r.end.x, r.position.y), ghost, 3.0, 9.0)
			draw_dashed_line(Vector2(r.position.x, r.end.y), r.end, ghost, 2.0, 9.0)
		if _felt.get(i, 0.0) > 0.0:
			draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(Painted.GOLD, _felt[i]))
	Strata.lay(self, LEDGE, Strata.Kind.TOWER)
	sheet(Vector2(1380, -330))
