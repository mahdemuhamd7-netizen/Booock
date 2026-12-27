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
	get_parent().call("_say", DialogueLines.GUIDE[topic])
	used.emit(by)

func _process(delta: float) -> void:
	_t += delta
	if OnScreen.near(self, 700.0):
		queue_redraw()

func _draw() -> void:
	var top := Vector2(0, -118)
	if not on_board:
		draw_rect(Rect2(-3, top.y + 10, 6, -top.y - 10), Color(0.13, 0.1, 0.085))
		draw_rect(Rect2(-8, -6, 16, 6), Color(0.16, 0.12, 0.1))
	var page := Rect2(top + Vector2(-14, -4), Vector2(28, 36))
	if not is_read():
		SoftGlow.paint(self, page.get_center(), 46.0, Color(1.0, 0.85, 0.55, 0.16 + 0.08 * sin(_t * 2.4)))
	if highlighted:
		SoftGlow.paint(self, page.get_center(), 56.0, Color(1.0, 0.85, 0.55, 0.25))
	var paper := Color(0.88, 0.82, 0.7)
	draw_colored_polygon(PackedVector2Array([page.position, Vector2(page.end.x, page.position.y + 2), page.end + Vector2(-2, 0), Vector2(page.position.x + 1, page.end.y)]), paper)
	draw_colored_polygon(PackedVector2Array([page.end + Vector2(-9, 0), page.end + Vector2(-2, 0), page.end + Vector2(-2, -7)]), paper.darkened(0.25))
	var ink := Color(0.22, 0.17, 0.14)
	for k in 5:
		var y := page.position.y + 9.0 + k * 5.0
		draw_line(Vector2(page.position.x + 5, y), Vector2(page.end.x - (6.0 if k % 2 == 0 else 10.0), y), Color(ink, 0.7), 1.2)
	draw_circle(top + Vector2(0, -2), 2.6, Color(0.6, 0.18, 0.14))
