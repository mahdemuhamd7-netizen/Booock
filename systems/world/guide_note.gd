class_name GuideNote
extends Interactable
## A page pinned up where a way of playing is first needed, that says how to play: how to move, how the
## puzzles work, what the slash is for. Read with the interact button; it glows softly until it is read.
## The words are in DialogueLines.GUIDE under `topic`.

@export var topic := "gate"
@export var on_board := false     # pinned on a board already standing there, so it needs no post
var _t := 0.0

func _ready() -> void:
	prompt = "اقرأ"
	reach = 50.0
	reach_up = 160.0

func is_read() -> bool:
	return ProgressManager.book(WorldManager.current_id()).events.get("guide_" + topic, false)

func use(by: Node) -> void:
	ProgressManager.set_event(WorldManager.current_id(), "guide_" + topic, true)
	var teller := get_parent()                  # the place it is pinned in, or else the book, says it
	while not teller.has_method("_say") and not teller.has_method("say"):
		teller = teller.get_parent()
	teller.call("_say" if teller.has_method("_say") else "say", _lines())
	used.emit(by)

## One who plays with the keys is first told which key is which.
func _lines() -> Array:
	return (DialogueLines.GUIDE_KEYS if TouchControls.by_keys and topic in ["library", "gate"] else []) + DialogueLines.GUIDE[topic]

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self, 700.0):
		queue_redraw()

func _draw() -> void:
	var top := Vector2(0, -118)
	if not on_board:
		Painted.post(self, Vector2(-5, top.y + 6), -top.y - 6, 10.0)
	var page := Rect2(top + Vector2(-14, -4), Vector2(28, 36))
	if not is_read():
		SoftGlow.paint(self, page.get_center(), 46.0, Color(1.0, 0.85, 0.55, 0.16 + 0.08 * sin(_t * 2.4)))
	if highlighted:
		SoftGlow.paint(self, page.get_center(), 56.0, Color(1.0, 0.85, 0.55, 0.25))
	Painted.mid(self, Painted.city("note"), page.get_center(), 48.0, Color(0.9, 0.87, 0.82))
	for k in 4:
		var y := page.position.y + 9.0 + k * 6.0
		draw_line(Vector2(page.position.x + 3, y), Vector2(page.end.x - (4.0 if k % 2 == 0 else 9.0), y), Color(Painted.INK, 0.7), 1.4)
