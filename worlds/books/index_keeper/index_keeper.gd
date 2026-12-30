class_name KeeperHall
extends InkSeed
## The heart of the library after the last book: the Keeper of the Index, and past him the three places where the seed of ink
## can be planted. Its narrator's lines are the story file's own sentences.

const HEART := "res://worlds/library_heart/art/%s.png"
const ENDING := "res://worlds/books/index_keeper/ending.tscn"
var health: Health

func _enter_tree() -> void:
	health = Health.new($Wanderer)          # before his room is made, which listens to it

func _ready() -> void:
	super()
	$UI.add_child(health)
	health.visible = not ProgressManager.has(book_id, "puzzles", "index_keeper")

func _backdrop() -> void:
	_behind(-30, 0.3, _shelves)
	Sound.ambience("hall" if ProgressManager.has(book_id, "puzzles", "index_keeper") else "keeper")

## the shelves of the heart, storey over storey, and its windows
func _shelves(n: Node2D) -> void:
	n.draw_rect(Rect2(-400, -700, width + 800, 1700), Color(0.09, 0.065, 0.07))
	for r in 9:
		var y := 540.0 - r * 118.0
		for k in int(width / 440.0) + 2:
			var t := 0.34 + 0.08 * ((r * 7 + k * 3) % 3)
			Painted.mid(n, Painted.of(HEART, "spines"), Vector2(-60 + k * 440.0 + (r % 2) * 60.0, y), 78.0, Color(t * 1.1, t * 0.86, t * 0.72))
		Painted.slab(n, Rect2(-400, y + 38, width + 800, 12), Color(0.24, 0.16, 0.12))
	for k in int(width / 760.0) + 1:
		var x := 260.0 + k * 760.0
		SoftGlow.paint(n, Vector2(x, 200), 420.0, Color(1.0, 0.7, 0.36, 0.2))
		Painted.stand(n, Painted.of(HEART, "window"), Vector2(x, 480), 560.0, Color(0.72, 0.68, 0.7))
		Painted.stand(n, Painted.of(HEART, "banner"), Vector2(x + 380, 260), 330.0, Color(0.6, 0.56, 0.6))

func give(_n: int) -> void:
	pass

func seeds() -> int:
	return SeedRoom.LAWS.size()          # none comes here without them all

func calmed() -> void:
	health.visible = false
	Sound.ambience("hall")
	Sound.play(&"mended")
	await get_tree().create_timer(2.0, false).timeout      # he lowers his hands before the truth is told
	say(DialogueLines.HEART_TRUTH)

func plant(which: int) -> void:
	var st := ProgressManager.book(book_id)
	var seen: Array = st.events.get("endings", [])
	if not which in seen.map(func(n): return int(n)):
		seen.append(which)
	st.events["endings"] = seen
	st.completed = true
	ProgressManager.set_event(book_id, "ending", which)
	SceneManager.goto(ENDING)

func _process(_delta: float) -> void:
	if wanderer.is_on_floor() and not event("heart_arrive"):
		ProgressManager.set_event(book_id, "heart_arrive", true)
		say(DialogueLines.HEART_ARRIVE)
