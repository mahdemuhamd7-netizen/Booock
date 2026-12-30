class_name GreatMirror
extends Interactable
## The one picture the shards make. Put together, it turns, and behind it is a name somebody wiped away.

const TALL := 330.0
@export var hall: NodePath
var whole := 0.0
var turned := 0.0
var _t := 0.0
var _put := false        ## not saved before the book is done: left while it turned, the picture could never be put together again

func _ready() -> void:
	prompt = "ركّب الصورة"
	reach = 60.0
	if ProgressManager.book(_world().book_id).completed:
		whole = 1.0
		turned = 1.0
		_put = true

func _world() -> BlackMirrors:
	return get_parent() as BlackMirrors

func use(by: Node) -> void:
	_put = true
	enabled = false
	Sound.play(&"secret", global_position + Vector2(0, -160))
	create_tween().tween_callback(func(): _world().end()).set_delay(3.2)
	used.emit(by)

func _process(delta: float) -> void:
	_t += delta
	enabled = _world().solved(BlackMirrors.LAST) and not _put
	if _put:
		whole = move_toward(whole, 1.0, delta * 0.7)
		if whole >= 1.0:
			turned = move_toward(turned, 1.0, delta * 0.8)
	if OnScreen.near(self, 500.0):
		queue_redraw()

func _draw() -> void:
	var c := Vector2(0, -180)
	SoftGlow.paint(self, c, 300.0, Color(BlackMirrors.ROSE, 0.16 + 0.3 * whole + (0.14 if highlighted else 0.0)))
	var back := turned > 0.5
	var wide := absf(cos(turned * PI))
	var t := Painted.of(BlackMirrors.ART, "back_name" if back else "picture")
	var s := t.get_size() * TALL / t.get_height()
	Painted.stand(self, Painted.of(BlackMirrors.ART, "frame"), Vector2(0, 2), TALL + 40.0)
	if whole >= 1.0:
		draw_texture_rect(t, Rect2(c - Vector2(s.x * 0.5 * maxf(wide, 0.03), s.y * 0.5), Vector2(s.x * maxf(wide, 0.03), s.y)), false)
		return
	# four pieces of it, coming in from around the frame
	var given := _world().solved(BlackMirrors.LAST)
	for i in 4:
		var way := Vector2(-1.0 if i % 2 == 0 else 1.0, -1.0 if i < 2 else 1.0)
		var u := smoothstep(0.0, 1.0, whole)
		var at := c + way * Vector2(s.x, s.y) * 0.25
		var off := way * Vector2(120, 26) + Vector2(0, sin(_t * 1.4 + i * 1.7) * 7.0)
		if given:
			draw_set_transform(at + off * (1.0 - u), way.x * way.y * 0.35 * (1.0 - u))
			draw_texture_rect_region(t, Rect2(-s * 0.25, s * 0.5), Rect2(Vector2(0.0 if i % 2 == 0 else 0.5, 0.0 if i < 2 else 0.5) * t.get_size(), t.get_size() * 0.5))
	draw_set_transform(Vector2.ZERO)
