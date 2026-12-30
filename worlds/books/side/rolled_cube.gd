extends SideRoom
## A toy cube with six pictures, rolled over a tray a square at a time. Onto a square that bears a picture it rolls only if
## that picture comes to lie on top. It is to come to the framed square with its picture on top (tools/find_rolled_cube.py).

const INK := Sleepers.INK
const WAYS := {"l": Vector2i.LEFT, "u": Vector2i.UP, "d": Vector2i.DOWN, "r": Vector2i.RIGHT}
@export var tray: PackedStringArray = []       ## "." free, "#" a block, else the picture it bears
@export var start := Vector2i.ZERO
@export var goal := Vector2i.ZERO
var cell := Vector2i.ZERO
var faces: Array = []                          ## which picture is on: the top, the bottom, the up, down, left and right sides
var _was := Vector2.ZERO
var _go := 1.0
var _no := 0.0
var _spots: Array[Interactable] = []

func _build() -> void:
	gaze = 90.0
	guide("rolled_cube", 120.0)
	spot(Vector2(230, 0), "ابدأ من جديد", again, 36.0)
	for i in 4:
		_spots.append(spot(Vector2(470 + i * 130, 0), "دحرج المكعب", func(): roll(WAYS.keys()[i]), 44.0))
	cell = goal if is_solved() else start
	faces = range(6)
	if is_solved():                            # lying as it was left matters no more: its picture on top
		faces[0] = int(tray[goal.y][goal.x])
		faces[faces.rfind(faces[0])] = 0
	_was = Vector2(cell)

func again() -> void:
	if not is_solved():
		Sound.play(&"shuffle", global_position + Vector2(640, -200))
		cell = start
		faces = range(6)
		_was = Vector2(cell)

func turned(m: String) -> Array:
	var f := faces
	match m:
		"r": return [f[4], f[5], f[2], f[3], f[1], f[0]]
		"l": return [f[5], f[4], f[2], f[3], f[0], f[1]]
		"u": return [f[3], f[2], f[0], f[1], f[4], f[5]]
	return [f[2], f[3], f[1], f[0], f[4], f[5]]

func roll(m: String) -> void:
	if is_solved():
		return
	var to: Vector2i = cell + WAYS[m]
	var on := "#" if to.x < 0 or to.y < 0 or to.y >= tray.size() or to.x >= tray[0].length() else tray[to.y][to.x]
	var next := turned(m)
	if on == "#" or (on != "." and int(on) != next[0]):
		_no = 1.0
		Sound.play(&"tap", global_position + Vector2(640, -200))
		return
	Sound.play(&"skid", global_position + Vector2(640, -200), 0.1)
	_was = Vector2(cell)
	_go = 0.0
	cell = to
	faces = next
	if cell == goal:
		solve()

func _tick(delta: float) -> void:
	_go = minf(1.0, _go + delta * 5.0)
	_no = maxf(0.0, _no - delta * 3.0)
	for s in _spots:
		s.enabled = not is_solved()

func _paint() -> void:
	var n := tray.size()
	var u := 340.0 / n
	var o := Vector2(560, -320) - Vector2(n, n) * u * 0.5
	SoftGlow.paint(self, Vector2(560, -320), 280.0, Color(1.0, 0.8, 0.5, 0.16 + 0.3 * joined))
	draw_rect(Rect2(o, Vector2(n, n) * u).grow(16), INK)
	draw_rect(Rect2(o, Vector2(n, n) * u).grow(13), Color(0.72, 0.5, 0.4))
	for x in n:
		for y in n:
			var r := Rect2(o + Vector2(x, y) * u, Vector2.ONE * u).grow(-1.5)
			var k := tray[y][x]
			if k == "#":
				Painted.slab(self, r, Color(0.5, 0.36, 0.42))
				continue
			draw_rect(r, Color(0.2, 0.17, 0.3))
			if k != ".":
				draw_rect(r.grow(-4), Color(ToldRoom.TINTS[int(k)], 0.3))
				_face(int(k), r.get_center(), u * 0.6, 0.62)
	var g := Rect2(o + Vector2(goal) * u, Vector2.ONE * u).grow(-3)
	draw_rect(g, Color(1.0, 0.86, 0.5, 0.75 + 0.25 * sin(_t * 3.0)), false, 5.0)
	var p := o + (_was.lerp(Vector2(cell), smoothstep(0.0, 1.0, _go)) + Vector2.ONE * 0.5) * u + Vector2(5.0 * sin(_t * 50.0) * _no, -7.0 * sin(PI * _go))
	_side(faces[0], p, u * 0.8)
	var c := Vector2(960, -320)                    # the cube opened out: what is on top in the middle, each side where it is
	var q := 74.0
	draw_rect(Rect2(c - Vector2(q * 1.5 + 14, q * 1.5 + 14), Vector2(q * 3 + 28, q * 4 + 34)), Color(0.08, 0.07, 0.13, 0.9))
	for k: Array in [[0, Vector2.ZERO], [2, Vector2.UP], [3, Vector2.DOWN], [4, Vector2.LEFT], [5, Vector2.RIGHT], [1, Vector2.DOWN * 2.08]]:
		_side(faces[k[0]], c + k[1] * q, q * (0.94 if k[0] == 0 else 0.82))
	draw_rect(Rect2(c - Vector2.ONE * q * 0.5, Vector2.ONE * q), Color(1.0, 0.86, 0.5), false, 4.0)
	for i in 4:
		var h := _spots[i].position
		SoftGlow.paint(self, h + Vector2(0, -34), 58.0, Color(1.0, 0.86, 0.6, 0.6 if _spots[i].highlighted else 0.0))
		Painted.stand(self, Painted.of(SleeplessChild.ART, "crank"), h + Vector2(0, 2), 56.0)
		draw_rect(Rect2(h + Vector2(-20, -104), Vector2(40, 38)), Color(Sleepers.PALE, 0.95))
		draw_rect(Rect2(h + Vector2(-20, -104), Vector2(40, 38)), INK, false, 1.5)
		var to := Vector2(WAYS.values()[i]) * 12.0
		var side := to.orthogonal()
		draw_colored_polygon(PackedVector2Array([h + Vector2(0, -85) + to, h + Vector2(0, -85) - to * 0.7 + side * 0.9, h + Vector2(0, -85) - to * 0.7 - side * 0.9]), INK)
	Painted.slab(self, Rect2(226, -46, 8, 46), Color(0.6, 0.45, 0.5))
	draw_arc(Vector2(230, -56), 9.0, 0.6, TAU, 16, Sleepers.PALE, 3.5, true)
	if pages > 0:
		sheet(Vector2(length - 110.0, -110))

func _side(k: int, at_: Vector2, wide: float) -> void:
	var r := Rect2(at_ - Vector2.ONE * wide * 0.5, Vector2.ONE * wide)
	draw_rect(r.grow(2.5), INK)
	draw_rect(r, ToldRoom.TINTS[k].lerp(Color(1.0, 0.95, 0.84), 0.62))
	draw_rect(r.grow(-3), Color(ToldRoom.TINTS[k], 0.9), false, 3.0)
	_face(k, at_, wide * 0.66, 1.0)

func _face(k: int, at_: Vector2, tall: float, a: float) -> void:
	Painted.mid(self, Painted.of(SleeplessChild.ART, ToldRoom.TOYS[k]), at_, tall, Color(1, 1, 1, a))
