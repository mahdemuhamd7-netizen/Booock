class_name ThreePlaces
extends SideRoom
## Where the seed of ink can be planted: three places, three endings, all open. The first touch tells the price, the second plants.

const AT := [230.0, 640.0, 1050.0]
const NAMES := ["الكاتب الجديد", "المكتبة الأبدية", "الصفحة الأخيرة"]
const SIGNS := [["res://worlds/books/unknown_writer/art/%s.png", "inkpot"], ["res://worlds/library_heart/art/%s.png", "door"], [InkSeed.ART, "page_bare"]]
var asked := -1                  ## the place whose price he has just heard
var _done := false
var _spots: Array[Interactable] = []

func _build() -> void:
	for k in 3:
		_spots.append(spot(Vector2(AT[k], 0), "اسمع الثمن", func(): touch(k), 80.0))

func touch(k: int) -> void:
	if _done or world.call("talking"):
		return
	if asked != k:
		asked = k
		_say(DialogueLines.PRICES[k])
		return
	_done = true
	Sound.play(&"reveal", _spots[k].global_position)
	world.call("plant", k + 1)

func _tick(_delta: float) -> void:
	if asked >= 0 and absf(at().x - AT[asked]) > 130.0:
		asked = -1
	for k in 3:
		_spots[k].prompt = "ازرع بذرة الحبر هنا" if asked == k else "اسمع الثمن"

func _draw() -> void:
	var seen: Array = ProgressManager.book(world.book_id).events.get("endings", [])
	var font: Font = load("res://resources/fonts/text_bold.tres")
	for k in 3:
		var x: float = AT[k]
		var near := _spots[k].highlighted
		SoftGlow.paint(self, Vector2(x, -170), 260.0, Color(1.0, 0.8, 0.45, 0.6 if near else 0.25))
		Painted.stand(self, Painted.of(SIGNS[k][0], SIGNS[k][1]), Vector2(x, -84), 190.0, Color(1, 1, 1, 0.95))
		Painted.stand(self, Painted.of(InkSeed.ART, "bed"), Vector2(x, 4), 70.0)
		if (k + 1) in seen.map(func(n): return int(n)):
			Painted.stand(self, Painted.of(InkSeed.ART, "bud_open"), Vector2(x, -46), 78.0)
		elif asked == k:
			Painted.mid(self, Painted.of(InkSeed.ART, "seed_ink"), Vector2(x, -84 + 4.0 * sin(_t * 3.0)), 56.0)
		var s := tr(NAMES[k])
		draw_string_outline(font, Vector2(x - 180, -306), s, HORIZONTAL_ALIGNMENT_CENTER, 360, 30, 8, Color(0.05, 0.04, 0.06), TextServer.JUSTIFICATION_NONE, Lang.direction())
		draw_string(font, Vector2(x - 180, -306), s, HORIZONTAL_ALIGNMENT_CENTER, 360, 30, SeedRoom.GOLD_INK if near else Color(0.93, 0.89, 0.8), TextServer.JUSTIFICATION_NONE, Lang.direction())
