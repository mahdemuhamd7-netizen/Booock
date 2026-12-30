extends SideRoom
## Book 3, beside the dawn clock. Five weights on a shelf that slopes, and carts that shake it all night. By
## tomorrow they have shifted: going down the slope, whatever is heavier than its neighbour slides past it, and
## goes on until it meets a heavier one. The shapes painted over the shelf say how they must stand tomorrow. He
## has to learn the night's habit from what it does, and undo it: 2 orders of 120 come out right.

const WANT := [4, 2, 1, 3, 5]
const X0 := 420.0
const STEP := 130.0
const DAWN := Tomorrow.DAWN
var row := [4, 2, 1, 3, 5]             # as he set them today; 0 where he took one
var hand := 0
var _spots: Array[Interactable] = []

func _build() -> void:
	guide("shelf", 130.0)
	var a := DawnArch.new()
	a.position = Vector2(230, 0)
	add_child(a)
	for i in 5:
		_spots.append(spot(Vector2(X0 + i * STEP, 0), "خذه", func(): _swap(i), 50.0))

func _swap(i: int) -> void:
	var there: int = row[i]
	row[i] = hand
	hand = there
	Sound.play(&"tap" if row[i] > 0 else &"pickup", _spots[i].global_position, 0.05)

## one night's shaking
static func night(r: Array) -> Array:
	var o := r.duplicate()
	for i in o.size() - 1:
		if o[i] > o[i + 1]:
			var x: int = o[i]
			o[i] = o[i + 1]
			o[i + 1] = x
	return o

func _tick(_delta: float) -> void:
	var ahead: bool = (world as Tomorrow).ahead
	for i in 5:
		_spots[i].enabled = not ahead and not is_solved() and (hand > 0 or row[i] > 0)
		_spots[i].prompt = "خذه" if hand == 0 else ("ضعه هنا" if row[i] == 0 else "بدّلهما")
	if ahead and _inside and hand == 0 and night(row) == WANT:
		solve()

func _shelf_y(i: float) -> float:
	return -78.0 + i * 9.0

func _weight(n: int, p: Vector2, col: Color, filled := true) -> void:
	var w := 9.0 + n * 4.0
	var h := 12.0 + n * 7.0
	var pts := PackedVector2Array([p + Vector2(-w, 0), p + Vector2(w, 0), p + Vector2(w * 0.7, -h), p + Vector2(-w * 0.7, -h), p + Vector2(-w, 0)])
	if filled:
		Painted.cut(self, pts.slice(0, 4), col)
		draw_line(p + Vector2(-w * 0.7, -h), p + Vector2(w * 0.7, -h), col.lightened(0.3), 2.0)
	else:
		draw_polyline(pts, col, 2.0)
	draw_arc(p + Vector2(0, -h - 5), 5.0, 0, TAU, 12, col, 2.5)

func _paint() -> void:
	var ahead: bool = (world as Tomorrow).ahead
	var now: Array = WANT if is_solved() else (night(row) if ahead else row)
	var shake := sin(_t * 30.0) * 0.6 if fmod(_t, 5.0) < 0.5 else 0.0      # a cart goes by outside
	var l := Vector2(X0 - 70, _shelf_y(-0.54))
	var r := Vector2(X0 + 4 * STEP + 70, _shelf_y(4.54))
	for i in 5:
		var c := Vector2(X0 + i * STEP, -190)
		Painted.slab(self, Rect2(c + Vector2(-42, -62), Vector2(84, 74)), Color(0, 0, 0, 0.25))
		var ok: bool = ahead and now[i] == WANT[i]
		if ok:
			SoftGlow.paint(self, c + Vector2(0, -24), 50.0, Color(DAWN, 0.25))
		_weight(WANT[i], c, DAWN if ok else Color(DAWN, 0.45), false)
	for i in 5:
		var p := Vector2(X0 + i * STEP, _shelf_y(i) + shake)
		if _spots[i].highlighted:
			SoftGlow.paint(self, p + Vector2(0, -24), 54.0, Color(DAWN, 0.25))
		if now[i] > 0:
			_weight(now[i], p, Color(0.62, 0.5, 0.34))
	draw_line(l + Vector2(0, shake), r + Vector2(0, shake), WOOD.lightened(0.08), 10.0)
	for k: float in [0.2, 0.8]:
		var f := l.lerp(r, k)
		draw_line(f, Vector2(f.x, 0), WOOD.darkened(0.2), 7.0)
	if hand > 0:
		_weight(hand, at() + Vector2(-20.0 * world.wanderer.facing, -40), Color(0.62, 0.5, 0.34))
